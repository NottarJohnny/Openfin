import 'dart:async';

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
/// UAPI configuration, [WireguardNativeEngine] `Noise_IKpsk2` handshake
/// verification, and [LoopbackCapabilityBridgeServer] lifecycle.
///
/// ### Behavioral & Security Invariants (`ADR-0013`)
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
  int _operationGeneration = 0;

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
  Future<ActionResult> disconnectTunnel(
    DisconnectWireguardTunnelRequest request,
  ) async {
    _operationGeneration++;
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

    if (_bridgeServer.isRunning &&
        _currentTelemetry.status == WireguardConnectionStatus.connected) {
      _bridgeServer.updateAllowedOrigins(validatedTargets);
      _emitTelemetry(
        _currentTelemetry.copyWith(
          registeredOriginsBySlot:
              _bridgeServer.registeredCanonicalOriginsBySlot,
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
        !_bridgeServer.isRunning) {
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
    // `netip.ParseAddrPort` and rejects domain names. Resolve hostnames using
    // the platform's native DNS resolver in Dart while keeping the original
    // hostname stored in `normalizedProfile` for DynDNS re-resolution.
    final ObjectResult<String> resolvedEndpointResult = await _endpointResolver
        .resolveNumericEndpoint(
          normalizedProfile.peerConfig.endpoint,
          actionType: actionType,
        );
    if (generation != _operationGeneration) {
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
    final String? resolvedNumericEndpoint = resolvedEndpointResult.data;
    if (resolvedEndpointResult.isFailure || resolvedNumericEndpoint == null) {
      final OpenfinError dnsError =
          resolvedEndpointResult.error ??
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
        status: resolvedEndpointResult.status,
        error: dnsError,
      );
    }

    final ObjectResult<String> uapiResult = _uapiBuilder.buildUapiConfig(
      normalizedProfile,
      resolvedNumericEndpoint: resolvedNumericEndpoint,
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

    final ObjectResult<WireguardEngineStatsSnapshot> startResult =
        await _nativeEngine.startTunnel(
          profile: normalizedProfile,
          uapiConfiguration: uapiConfiguration,
          handshakeTimeout: handshakeTimeout,
        );

    // If a newer connect/disconnect operation superseded this call, abort
    // quietly without overwriting the newer state.
    if (generation != _operationGeneration) {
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

    final Map<VpnOriginSlot, LoopbackOriginTarget> validatedTargets =
        _parseOriginTargets(
          rawOriginsBySlot: allowedOriginsBySlot,
          allowedIpBlocks: normalizedProfile.parsedAllowedIpBlocks,
        );

    final String bridgeBaseUrl;
    try {
      bridgeBaseUrl = await _bridgeServer.start(
        allowedOriginsBySlot: validatedTargets,
      );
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
          registeredOriginsBySlot:
              _bridgeServer.registeredCanonicalOriginsBySlot,
        );
    _emitTelemetry(connectedTelemetry);

    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: actionType,
      data: connectedTelemetry,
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

  void _emitTelemetry(WireguardTunnelTelemetry nextTelemetry) {
    _currentTelemetry = nextTelemetry;
    if (!_telemetryController.isClosed) {
      _telemetryController.add(nextTelemetry);
    }
  }
}
