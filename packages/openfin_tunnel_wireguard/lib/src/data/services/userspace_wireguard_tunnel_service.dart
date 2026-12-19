import 'dart:async';
import 'dart:math' as math;

import 'package:openfin_core/openfin_core.dart';

import '../../domain/loopback_origin_target.dart';
import '../../domain/wireguard_engine_stats_snapshot.dart';
import '../../domain/wireguard_native_engine.dart';
import '../bridge/loopback_capability_bridge_server.dart';
import '../config/wireguard_endpoint_resolver.dart';
import '../config/wireguard_quick_config_parser.dart';
import '../config/wireguard_uapi_config_builder.dart';
import '../ffi/ffi_wireguard_native_engine.dart';

/// Concrete [WireguardTunnelService] coordinating `.conf` parsing, in-memory
/// UAPI configuration, multi-candidate DDNS endpoint failover,
/// [WireguardNativeEngine] `Noise_IKpsk2` handshake verification,
/// non-destructive Wi-Fi/5G roaming (`notifyNetworkChanged`), and loopback
/// capability-bridge lifecycle (Go-native when available, Dart fallback
/// otherwise).
///
/// ### Behavioral & Security Invariants (`ADR-0013` / Issue #54)
/// 1. **True Handshake Verification**: Never transitions to
///    [WireguardConnectionStatus.connected] unless [WireguardNativeEngine]
///    confirms `lastHandshakeEpochSeconds > 0` within the request's bounded
///    `handshakeTimeout`. Zero handshake transitions fail-closed to
///    [WireguardConnectionStatus.handshakeFailed] (`wireguardHandshakeTimeout`)
///    with the loopback capability bridge stopped.
/// 2. **Per-Session 256-Bit Token Rotation**: Every `connectTunnel` or
///    `reconnectTunnel` invocation spins up a fresh `127.0.0.1:<ephemeral_port>`
///    loopback listener with a newly generated 256-bit CSPRNG capability token,
///    and `disconnectTunnel` immediately invalidates the active token.
/// 3. **Go-Native Data-Plane Delegation**: When
///    [WireguardNativeEngine.supportsNativeLoopbackBridge] is `true`, streaming
///    HTTP/video traffic stays natively inside Go with zero per-chunk Dart FFI
///    roundtrips while preserving identical `ADR-0013` security checks.
final class UserspaceWireguardTunnelService implements WireguardTunnelService {
  /// Creates a [UserspaceWireguardTunnelService] using [nativeEngine] (defaults
  /// to [FfiWireguardNativeEngine]).
  UserspaceWireguardTunnelService({
    WireguardNativeEngine? nativeEngine,
    WireguardQuickConfigParser configParser =
        const WireguardQuickConfigParser(),
    WireguardUapiConfigBuilder uapiBuilder = const WireguardUapiConfigBuilder(),
    WireguardEndpointResolver endpointResolver =
        const WireguardEndpointResolver(),
  }) : _configParser = configParser,
       _uapiBuilder = uapiBuilder,
       _endpointResolver = endpointResolver,
       _nativeEngine = nativeEngine ?? FfiWireguardNativeEngine() {
    _bridgeServer = LoopbackCapabilityBridgeServer(nativeEngine: _nativeEngine);
  }

  final WireguardQuickConfigParser _configParser;
  final WireguardUapiConfigBuilder _uapiBuilder;
  final WireguardEndpointResolver _endpointResolver;
  final WireguardNativeEngine _nativeEngine;
  late final LoopbackCapabilityBridgeServer _bridgeServer;

  final StreamController<WireguardTunnelTelemetry> _telemetryController =
      StreamController<WireguardTunnelTelemetry>.broadcast();

  WireguardTunnelTelemetry _currentTelemetry =
      WireguardTunnelTelemetry.unconfigured;
  WireguardTunnelProfile? _activeProfile;
  bool _usesNativeLoopbackBridge = false;
  Map<VpnOriginSlot, String> _registeredOriginsBySlot =
      const <VpnOriginSlot, String>{};
  int _operationGeneration = 0;

  bool get _isBridgeActive =>
      _usesNativeLoopbackBridge || _bridgeServer.isRunning;

  @override
  Stream<WireguardTunnelTelemetry> get telemetryStream =>
      _telemetryController.stream;

  @override
  WireguardTunnelTelemetry get currentTelemetry => _currentTelemetry;

  @override
  Future<ObjectResult<WireguardTunnelProfile>> parseConfig(
    ParseWireguardConfigRequest request,
  ) async {
    return _configParser.parse(
      request.rawConfigText,
      suggestedProfileName: request.suggestedProfileName,
      actionType: request.actionType,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> connectTunnel(
    ConnectWireguardTunnelRequest request,
  ) {
    return _establishTunnelSession(
      profile: request.profile,
      allowedOriginsBySlot: request.allowedOriginsBySlot,
      handshakeTimeout: request.handshakeTimeout,
      inFlightStatus: WireguardConnectionStatus.connecting,
      actionType: request.actionType,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> reconnectTunnel(
    ReconnectWireguardTunnelRequest request,
  ) {
    return _establishTunnelSession(
      profile: request.profile,
      allowedOriginsBySlot: request.allowedOriginsBySlot,
      handshakeTimeout: request.handshakeTimeout,
      inFlightStatus: WireguardConnectionStatus.reconnecting,
      actionType: request.actionType,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> notifyNetworkChanged(
    NotifyWireguardNetworkChangedRequest request,
  ) async {
    if (_currentTelemetry.status != WireguardConnectionStatus.connected ||
        !_isBridgeActive) {
      return ObjectResult<WireguardTunnelTelemetry>.failure(
        actionType: request.actionType,
        status: ResultStatus.offline,
        error: const OpenfinError(
          code: OpenfinErrorCodes.wireguardNotConnected,
          localizationKey: OpenfinErrorLocalizationKeys.wireguardNotConnected,
          technicalMessage:
              'Cannot rebind WireGuard UDP sockets because no active tunnel '
              'session is connected.',
        ),
      );
    }

    final ObjectResult<WireguardEngineStatsSnapshot> probeResult =
        await _nativeEngine.notifyNetworkChanged(
          probeTimeout: request.probeTimeout,
        );
    final WireguardEngineStatsSnapshot? stats = probeResult.data;
    if (probeResult.isFailure || stats == null || !stats.hasVerifiedHandshake) {
      return ObjectResult<WireguardTunnelTelemetry>.failure(
        actionType: request.actionType,
        status: ResultStatus.offline,
        error:
            probeResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.wireguardHandshakeTimeout,
              localizationKey:
                  OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout,
              technicalMessage:
                  'WireGuard peer did not confirm liveness after network '
                  'change rebind.',
            ),
      );
    }

    final WireguardTunnelTelemetry refreshedTelemetry = _currentTelemetry
        .copyWith(
          lastHandshakeAtUtc:
              stats.lastHandshakeAtUtc ?? _currentTelemetry.lastHandshakeAtUtc,
          rxBytes: stats.rxBytes,
          txBytes: stats.txBytes,
        );
    _emitTelemetry(refreshedTelemetry);

    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: refreshedTelemetry,
    );
  }

  @override
  Future<ActionResult> disconnectTunnel(
    DisconnectWireguardTunnelRequest request,
  ) async {
    _operationGeneration++;
    _usesNativeLoopbackBridge = false;
    _registeredOriginsBySlot = const <VpnOriginSlot, String>{};
    await _bridgeServer.stop();
    final ActionResult engineStopResult = await _nativeEngine.stopTunnel();

    final WireguardTunnelProfile? lastProfile = _activeProfile;
    _emitTelemetry(
      WireguardTunnelTelemetry(
        status: lastProfile != null
            ? WireguardConnectionStatus.disconnected
            : WireguardConnectionStatus.unconfigured,
        profileName: lastProfile?.profileName,
        peerEndpoint: lastProfile?.peerConfig.endpoint,
        clientTunnelAddresses:
            lastProfile?.interfaceConfig.addresses ?? const <String>[],
      ),
    );

    if (engineStopResult.isFailure && engineStopResult.error != null) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: engineStopResult.error!,
      );
    }
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> updateAllowedOrigins(
    UpdateWireguardAllowedOriginsRequest request,
  ) async {
    final List<IpCidrBlock> allowedIpBlocks =
        _activeProfile?.parsedAllowedIpBlocks ?? const <IpCidrBlock>[];
    final Map<VpnOriginSlot, LoopbackOriginTarget> validatedTargets =
        _parseOriginTargets(
          rawOriginsBySlot: request.allowedOriginsBySlot,
          allowedIpBlocks: allowedIpBlocks,
        );
    final Map<VpnOriginSlot, String> canonicalOrigins = _extractCanonicalMap(
      validatedTargets,
    );

    if (_currentTelemetry.status == WireguardConnectionStatus.connected &&
        _isBridgeActive) {
      if (_usesNativeLoopbackBridge) {
        final ActionResult updateResult = await _nativeEngine
            .updateAllowedOrigins(canonicalOrigins);
        if (updateResult.isFailure && updateResult.error != null) {
          return ObjectResult<WireguardTunnelTelemetry>.failure(
            actionType: request.actionType,
            status: updateResult.status,
            error: updateResult.error!,
          );
        }
        _registeredOriginsBySlot = canonicalOrigins;
      } else {
        _bridgeServer.updateAllowedOrigins(validatedTargets);
        _registeredOriginsBySlot =
            _bridgeServer.registeredCanonicalOriginsBySlot;
      }
      _emitTelemetry(
        _currentTelemetry.copyWith(
          registeredOriginsBySlot: _registeredOriginsBySlot,
        ),
      );
    }

    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _currentTelemetry,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> getTelemetry(
    GetWireguardTunnelTelemetryRequest request,
  ) async {
    if (_currentTelemetry.status != WireguardConnectionStatus.connected ||
        !_isBridgeActive) {
      return ObjectResult<WireguardTunnelTelemetry>.success(
        actionType: request.actionType,
        data: _currentTelemetry,
      );
    }

    final ObjectResult<WireguardEngineStatsSnapshot> statsResult =
        await _nativeEngine.readStats();
    final WireguardEngineStatsSnapshot? stats = statsResult.data;
    if (statsResult.isSuccess && stats != null) {
      _emitTelemetry(
        _currentTelemetry.copyWith(
          lastHandshakeAtUtc:
              stats.lastHandshakeAtUtc ?? _currentTelemetry.lastHandshakeAtUtc,
          rxBytes: stats.rxBytes,
          txBytes: stats.txBytes,
        ),
      );
    }

    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _currentTelemetry,
    );
  }

  /// Disposes the broadcast telemetry stream controller and stops any active
  /// loopback or native tunnel resources.
  Future<void> dispose() async {
    _operationGeneration++;
    _usesNativeLoopbackBridge = false;
    _registeredOriginsBySlot = const <VpnOriginSlot, String>{};
    await _bridgeServer.stop();
    await _nativeEngine.stopTunnel();
    await _telemetryController.close();
  }

  Future<ObjectResult<WireguardTunnelTelemetry>> _establishTunnelSession({
    required WireguardTunnelProfile profile,
    required Map<VpnOriginSlot, String> allowedOriginsBySlot,
    required Duration handshakeTimeout,
    required WireguardConnectionStatus inFlightStatus,
    required ResultActionType actionType,
  }) async {
    final ObjectResult<WireguardTunnelProfile> profileValidation =
        WireguardProfileValidator.validateAndNormalize(
          profile,
          actionType: actionType,
        );
    final WireguardTunnelProfile? normalizedProfile = profileValidation.data;
    if (profileValidation.isFailure || normalizedProfile == null) {
      return ObjectResult<WireguardTunnelTelemetry>.failure(
        actionType: actionType,
        status: profileValidation.status,
        error:
            profileValidation.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.wireguardInvalidConfigFormat,
              localizationKey:
                  OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat,
              technicalMessage: 'WireGuard profile failed pre-connect check.',
            ),
      );
    }

    final int generation = ++_operationGeneration;
    _activeProfile = normalizedProfile;
    _usesNativeLoopbackBridge = false;
    _registeredOriginsBySlot = const <VpnOriginSlot, String>{};

    // Immediately stop any prior loopback capability bridge so stale tokens are
    // unusable while the new handshake is being verified.
    await _bridgeServer.stop();

    _emitTelemetry(
      WireguardTunnelTelemetry(
        status: inFlightStatus,
        profileName: normalizedProfile.profileName,
        peerEndpoint: normalizedProfile.peerConfig.endpoint,
        clientTunnelAddresses: normalizedProfile.interfaceConfig.addresses,
      ),
    );

    // Fail fast before performing DNS lookup when the native engine binary is
    // absent on the current host ABI.
    if (!_nativeEngine.isNativeLibraryAvailable) {
      final ObjectResult<WireguardEngineStatsSnapshot> unavailableResult =
          await _nativeEngine.startTunnel(
            profile: normalizedProfile,
            uapiConfiguration: '',
            handshakeTimeout: handshakeTimeout,
          );
      final OpenfinError unavailableError =
          unavailableResult.error ??
          const OpenfinError(
            code: OpenfinErrorCodes.wireguardNativeEngineUnavailable,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardNativeEngineUnavailable,
            technicalMessage:
                'Userspace WireGuard native library is not available on this host.',
          );
      _emitTelemetry(
        WireguardTunnelTelemetry(
          status: WireguardConnectionStatus.disconnected,
          profileName: normalizedProfile.profileName,
          peerEndpoint: normalizedProfile.peerConfig.endpoint,
          clientTunnelAddresses: normalizedProfile.interfaceConfig.addresses,
          lastError: unavailableError,
        ),
      );
      return ObjectResult<WireguardTunnelTelemetry>.failure(
        actionType: actionType,
        status: unavailableResult.status,
        error: unavailableError,
      );
    }

    // WHY: `wireguard-go`'s UAPI `IpcSet` parses `endpoint=` strictly via
    // `netip.ParseAddrPort` and rejects domain names. Resolve all IPv4-first +
    // IPv6 candidate endpoints in Dart so dual-stack / multi-record DDNS peers
    // fail over cleanly if the primary IP times out on UDP handshake.
    final CollectionResult<String> candidateEndpointsResult =
        await _endpointResolver.resolveCandidateEndpoints(
          normalizedProfile.peerConfig.endpoint,
          actionType: actionType,
        );
    if (generation != _operationGeneration) {
      return _buildSupersededFailure(actionType);
    }
    final List<String> candidateEndpoints = candidateEndpointsResult.items;
    if (candidateEndpointsResult.isFailure || candidateEndpoints.isEmpty) {
      final OpenfinError dnsError =
          candidateEndpointsResult.error ??
          const OpenfinError(
            code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
            technicalMessage:
                'Unable to resolve WireGuard peer endpoint hostname.',
          );
      _emitTelemetry(
        WireguardTunnelTelemetry(
          status: WireguardConnectionStatus.disconnected,
          profileName: normalizedProfile.profileName,
          peerEndpoint: normalizedProfile.peerConfig.endpoint,
          clientTunnelAddresses: normalizedProfile.interfaceConfig.addresses,
          lastError: dnsError,
        ),
      );
      return ObjectResult<WireguardTunnelTelemetry>.failure(
        actionType: actionType,
        status: candidateEndpointsResult.status,
        error: dnsError,
      );
    }

    final Map<VpnOriginSlot, LoopbackOriginTarget> validatedTargets =
        _parseOriginTargets(
          rawOriginsBySlot: allowedOriginsBySlot,
          allowedIpBlocks: normalizedProfile.parsedAllowedIpBlocks,
        );
    final Map<VpnOriginSlot, String> canonicalOrigins = _extractCanonicalMap(
      validatedTargets,
    );

    final Duration perCandidateTimeout = candidateEndpoints.length == 1
        ? handshakeTimeout
        : Duration(
            milliseconds: math.max(
              1,
              handshakeTimeout.inMilliseconds ~/ candidateEndpoints.length,
            ),
          );

    ObjectResult<WireguardEngineStatsSnapshot>? finalStartResult;
    for (
      int candidateIndex = 0;
      candidateIndex < candidateEndpoints.length;
      candidateIndex++
    ) {
      final String candidateEndpoint = candidateEndpoints[candidateIndex];
      final ObjectResult<String> uapiResult = _uapiBuilder.buildUapiConfig(
        normalizedProfile,
        resolvedNumericEndpoint: candidateEndpoint,
        actionType: actionType,
      );
      final String? uapiConfiguration = uapiResult.data;
      if (uapiResult.isFailure || uapiConfiguration == null) {
        _emitTelemetry(
          WireguardTunnelTelemetry(
            status: WireguardConnectionStatus.disconnected,
            profileName: normalizedProfile.profileName,
            peerEndpoint: normalizedProfile.peerConfig.endpoint,
            clientTunnelAddresses: normalizedProfile.interfaceConfig.addresses,
            lastError: uapiResult.error,
          ),
        );
        return ObjectResult<WireguardTunnelTelemetry>.failure(
          actionType: actionType,
          status: uapiResult.status,
          error: uapiResult.error!,
        );
      }

      final ObjectResult<WireguardEngineStatsSnapshot> attemptResult =
          await _nativeEngine.startTunnel(
            profile: normalizedProfile,
            uapiConfiguration: uapiConfiguration,
            handshakeTimeout: perCandidateTimeout,
            allowedOriginsBySlot: canonicalOrigins,
          );

      // If a newer connect/disconnect operation superseded this call, abort
      // quietly without overwriting the newer state.
      if (generation != _operationGeneration) {
        return _buildSupersededFailure(actionType);
      }

      finalStartResult = attemptResult;
      final WireguardEngineStatsSnapshot? attemptStats = attemptResult.data;
      if (attemptResult.isSuccess &&
          attemptStats != null &&
          attemptStats.hasVerifiedHandshake) {
        break;
      }

      final bool isHandshakeTimeout =
          attemptResult.error?.code ==
              OpenfinErrorCodes.wireguardHandshakeTimeout ||
          (attemptResult.isSuccess &&
              !(attemptStats?.hasVerifiedHandshake ?? false));
      final bool hasMoreCandidates =
          candidateIndex + 1 < candidateEndpoints.length;
      if (!isHandshakeTimeout || !hasMoreCandidates) {
        break;
      }

      // Cleanly tear down the timed-out candidate attempt before dialing the
      // next DDNS IP candidate.
      await _nativeEngine.stopTunnel();
      if (generation != _operationGeneration) {
        return _buildSupersededFailure(actionType);
      }
    }

    final ObjectResult<WireguardEngineStatsSnapshot> startResult =
        finalStartResult!;
    final WireguardEngineStatsSnapshot? stats = startResult.data;
    if (startResult.isFailure || stats == null || !stats.hasVerifiedHandshake) {
      await _nativeEngine.stopTunnel();
      final OpenfinError failureError =
          startResult.error ??
          const OpenfinError(
            code: OpenfinErrorCodes.wireguardHandshakeTimeout,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout,
            technicalMessage:
                'WireGuard peer failed to complete a cryptographic '
                'Noise_IKpsk2 handshake (lastHandshakeTime == 0).',
          );

      final bool isHandshakeTimeoutFailure =
          failureError.code == OpenfinErrorCodes.wireguardHandshakeTimeout ||
          (startResult.isSuccess && !(stats?.hasVerifiedHandshake ?? false));
      final WireguardConnectionStatus failedStatus = isHandshakeTimeoutFailure
          ? WireguardConnectionStatus.handshakeFailed
          : WireguardConnectionStatus.disconnected;

      _emitTelemetry(
        WireguardTunnelTelemetry(
          status: failedStatus,
          profileName: normalizedProfile.profileName,
          peerEndpoint: normalizedProfile.peerConfig.endpoint,
          clientTunnelAddresses: normalizedProfile.interfaceConfig.addresses,
          lastError: failureError,
        ),
      );

      return ObjectResult<WireguardTunnelTelemetry>.failure(
        actionType: actionType,
        status: isHandshakeTimeoutFailure
            ? ResultStatus.offline
            : startResult.status,
        error: failureError,
      );
    }

    final String? nativeBridgeBaseUrl = stats.nativeLoopbackBridgeBaseUrl;
    final String bridgeBaseUrl;
    if (_nativeEngine.supportsNativeLoopbackBridge &&
        nativeBridgeBaseUrl != null &&
        nativeBridgeBaseUrl.isNotEmpty) {
      // WHY: The native Go library already bound `127.0.0.1:<port>` with a
      // fresh 256-bit CSPRNG token and atomic origin allowlist; skip Dart's
      // loopback HTTP proxy so all streaming runs directly inside Go.
      _usesNativeLoopbackBridge = true;
      _registeredOriginsBySlot = canonicalOrigins;
      bridgeBaseUrl = nativeBridgeBaseUrl;
    } else {
      try {
        bridgeBaseUrl = await _bridgeServer.start(
          allowedOriginsBySlot: validatedTargets,
        );
        _usesNativeLoopbackBridge = false;
        _registeredOriginsBySlot =
            _bridgeServer.registeredCanonicalOriginsBySlot;
      } on Object catch (caughtError, stackTrace) {
        await _nativeEngine.stopTunnel();
        final OpenfinError bridgeError = OpenfinError(
          code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
          technicalMessage:
              'Failed to bind 127.0.0.1 loopback capability bridge socket.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        );
        _emitTelemetry(
          WireguardTunnelTelemetry(
            status: WireguardConnectionStatus.disconnected,
            profileName: normalizedProfile.profileName,
            peerEndpoint: normalizedProfile.peerConfig.endpoint,
            clientTunnelAddresses: normalizedProfile.interfaceConfig.addresses,
            lastError: bridgeError,
          ),
        );
        return ObjectResult<WireguardTunnelTelemetry>.failure(
          actionType: actionType,
          error: bridgeError,
        );
      }
    }

    final WireguardTunnelTelemetry connectedTelemetry =
        WireguardTunnelTelemetry(
          status: WireguardConnectionStatus.connected,
          profileName: normalizedProfile.profileName,
          peerEndpoint: normalizedProfile.peerConfig.endpoint,
          clientTunnelAddresses: normalizedProfile.interfaceConfig.addresses,
          lastHandshakeAtUtc: stats.lastHandshakeAtUtc,
          rxBytes: stats.rxBytes,
          txBytes: stats.txBytes,
          loopbackBridgeBaseUrl: bridgeBaseUrl,
          registeredOriginsBySlot: _registeredOriginsBySlot,
        );
    _emitTelemetry(connectedTelemetry);

    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: actionType,
      data: connectedTelemetry,
    );
  }

  static ObjectResult<WireguardTunnelTelemetry> _buildSupersededFailure(
    ResultActionType actionType,
  ) {
    return ObjectResult<WireguardTunnelTelemetry>.failure(
      actionType: actionType,
      status: ResultStatus.cancelled,
      error: const OpenfinError(
        code: OpenfinErrorCodes.wireguardNotConnected,
        localizationKey: OpenfinErrorLocalizationKeys.wireguardNotConnected,
        technicalMessage:
            'WireGuard connection attempt was superseded by a newer command.',
      ),
    );
  }

  static Map<VpnOriginSlot, LoopbackOriginTarget> _parseOriginTargets({
    required Map<VpnOriginSlot, String> rawOriginsBySlot,
    required List<IpCidrBlock> allowedIpBlocks,
  }) {
    final Map<VpnOriginSlot, LoopbackOriginTarget> targets =
        <VpnOriginSlot, LoopbackOriginTarget>{};
    for (final MapEntry<VpnOriginSlot, String> entry
        in rawOriginsBySlot.entries) {
      final LoopbackOriginTarget? parsedTarget =
          LoopbackOriginTarget.tryFromServerUrl(
            slot: entry.key,
            serverOrOriginUrl: entry.value,
            allowedIpBlocks: allowedIpBlocks,
          );
      if (parsedTarget != null) {
        targets[entry.key] = parsedTarget;
      }
    }
    return targets;
  }

  static Map<VpnOriginSlot, String> _extractCanonicalMap(
    Map<VpnOriginSlot, LoopbackOriginTarget> validatedTargets,
  ) {
    return Map<VpnOriginSlot, String>.unmodifiable(<VpnOriginSlot, String>{
      for (final MapEntry<VpnOriginSlot, LoopbackOriginTarget> entry
          in validatedTargets.entries)
        entry.key: entry.value.canonicalOrigin,
    });
  }

  void _emitTelemetry(WireguardTunnelTelemetry nextTelemetry) {
    _currentTelemetry = nextTelemetry;
    if (!_telemetryController.isClosed) {
      _telemetryController.add(nextTelemetry);
    }
  }
}
