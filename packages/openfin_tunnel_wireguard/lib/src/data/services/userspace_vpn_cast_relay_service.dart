import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

import '../../domain/lan_ipv4_address_resolver.dart';
import '../../domain/wireguard_cast_relay_start_snapshot.dart';
import '../../domain/wireguard_native_engine.dart';
import '../config/platform_lan_ipv4_address_resolver.dart';

/// Concrete [VpnCastRelayService] coordinating host RFC 1918 LAN IPv4
/// resolution, embedded Go `openfin_wg_netstack` LAN Cast relay lifecycle,
/// automatic teardown on WireGuard tunnel drop or LAN IPv4 change, and strict
/// `ADR-0005` / `ADR-0015` active relay URL authorization.
///
/// ### Efficiency & Idle-Footprint Invariant (`ADR-0014`)
/// - Subscribes to `WireguardTunnelService.telemetryStream` and
///   `NetworkConnectivityObserver.connectivityChanges` **exclusively** while a
///   LAN Cast relay session is active (`0` idle listeners when not casting).
final class UserspaceVpnCastRelayService implements VpnCastRelayService {
  /// Creates a [UserspaceVpnCastRelayService].
  UserspaceVpnCastRelayService({
    required WireguardNativeEngine nativeEngine,
    required WireguardTunnelService tunnelService,
    LanIpv4AddressResolver? lanIpv4AddressResolver,
    NetworkConnectivityObserver? connectivityObserver,
  }) : _nativeEngine = nativeEngine,
       _tunnelService = tunnelService,
       _lanIpv4AddressResolver =
           lanIpv4AddressResolver ?? PlatformLanIpv4AddressResolver(),
       _connectivityObserver = connectivityObserver;

  final WireguardNativeEngine _nativeEngine;
  final WireguardTunnelService _tunnelService;
  final LanIpv4AddressResolver _lanIpv4AddressResolver;
  final NetworkConnectivityObserver? _connectivityObserver;

  final StreamController<VpnCastRelaySession?> _sessionController =
      StreamController<VpnCastRelaySession?>.broadcast();

  VpnCastRelaySession? _currentSession;
  StreamSubscription<WireguardTunnelTelemetry>? _tunnelTelemetrySubscription;
  StreamSubscription<NetworkConnectivityEvent>? _connectivitySubscription;
  bool _isDisposed = false;

  @override
  VpnCastRelaySession? get currentSession => _currentSession;

  @override
  Stream<VpnCastRelaySession?> get sessionStream => _sessionController.stream;

  @override
  bool isAuthorizedActiveRelayUrl(String candidateUrl) {
    final VpnCastRelaySession? activeSession = _currentSession;
    if (activeSession == null) {
      return false;
    }
    return OpenfinServerUrlValidator.isVerifiedLanCastRelayUrl(
      candidateUrl,
      expectedRelayBaseUrl: activeSession.relayBaseUrl,
    );
  }

  @override
  Future<ObjectResult<bool>> isRelaySupported(
    CheckVpnCastRelaySupportRequest request,
  ) async {
    return ObjectResult<bool>.success(
      actionType: request.actionType,
      data: _nativeEngine.supportsLanCastRelay,
    );
  }

  @override
  Future<ObjectResult<VpnCastRelaySession>> startRelay(
    StartVpnCastRelayRequest request,
  ) async {
    if (!_nativeEngine.supportsLanCastRelay) {
      return ObjectResult<VpnCastRelaySession>.failure(
        actionType: request.actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayUnavailable,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayUnavailable,
          technicalMessage:
              'Loaded openfin_wg_netstack native engine does not support '
              'embedded LAN Cast relaying.',
        ),
      );
    }

    if (!_tunnelService.currentTelemetry.hasVerifiedConnection) {
      return ObjectResult<VpnCastRelaySession>.failure(
        actionType: request.actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.wireguardNotConnected,
          localizationKey: OpenfinErrorLocalizationKeys.wireguardNotConnected,
          technicalMessage:
              'Cannot start VPN LAN Cast relay while WireGuard tunnel is not '
              'connected.',
        ),
      );
    }

    final String? canonicalUpstreamOrigin =
        OpenfinServerUrlValidator.extractCanonicalOrigin(
          request.upstreamOrigin,
        );
    if (canonicalUpstreamOrigin == null || request.allowlist.isEmpty) {
      return ObjectResult<VpnCastRelaySession>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
          technicalMessage:
              'Starting VPN LAN Cast relay requires a valid canonical upstream '
              'origin and a non-empty active-media allowlist.',
        ),
      );
    }

    final String? activeLanIpv4 = await _lanIpv4AddressResolver
        .resolveActiveLanIpv4();
    if (activeLanIpv4 == null ||
        !IpCidrValidator.isRfc1918Ipv4Address(activeLanIpv4)) {
      return ObjectResult<VpnCastRelaySession>.failure(
        actionType: request.actionType,
        status: ResultStatus.offline,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayNoLocalNetwork,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayNoLocalNetwork,
          technicalMessage:
              'No active RFC 1918 private Wi-Fi/LAN IPv4 address was found on '
              'this device; refusing to bind LAN Cast relay.',
        ),
      );
    }

    final String? normalizedBindIpv4 = IpCidrValidator.tryNormalizeIpAddress(
      activeLanIpv4,
    );
    if (normalizedBindIpv4 == null) {
      return ObjectResult<VpnCastRelaySession>.failure(
        actionType: request.actionType,
        status: ResultStatus.offline,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayNoLocalNetwork,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayNoLocalNetwork,
          technicalMessage: 'Failed to normalize host RFC 1918 LAN IPv4.',
        ),
      );
    }

    // Only forward receiver IPv4 pinning when it is a valid RFC 1918 IPv4
    // literal (e.g. Chromecast SDK). AirPlay routes omit IPv4 and fall back
    // cleanly to strict RFC 1918 + 256-bit token + active-media allowlist.
    final String? normalizedPinnedReceiverIpv4 =
        request.pinnedReceiverIpv4 != null &&
            IpCidrValidator.isRfc1918Ipv4Address(request.pinnedReceiverIpv4!)
        ? IpCidrValidator.tryNormalizeIpAddress(request.pinnedReceiverIpv4!)
        : null;

    final ObjectResult<WireguardCastRelayStartSnapshot> nativeStartResult =
        await _nativeEngine.startCastRelay(
          bindIpv4: normalizedBindIpv4,
          upstreamOrigin: canonicalUpstreamOrigin,
          allowlist: request.allowlist,
          pinnedReceiverIpv4: normalizedPinnedReceiverIpv4,
        );

    final WireguardCastRelayStartSnapshot? startSnapshot =
        nativeStartResult.data;
    if (nativeStartResult.isFailure || startSnapshot == null) {
      return ObjectResult<VpnCastRelaySession>.failure(
        actionType: request.actionType,
        status: nativeStartResult.status,
        error:
            nativeStartResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
              technicalMessage:
                  'Native engine failed to start LAN Cast relay without error '
                  'details.',
            ),
      );
    }

    final VpnCastRelaySession startedSession = VpnCastRelaySession(
      relayBaseUrl: startSnapshot.relayBaseUrl,
      bindIpv4: startSnapshot.bindIpv4,
      port: startSnapshot.port,
      upstreamOrigin: canonicalUpstreamOrigin,
      pinnedReceiverIpv4: normalizedPinnedReceiverIpv4,
      allowlist: request.allowlist,
    );

    _currentSession = startedSession;
    _attachActiveSessionObservers();
    _emitSession(startedSession);

    return ObjectResult<VpnCastRelaySession>.success(
      actionType: request.actionType,
      data: startedSession,
    );
  }

  @override
  Future<ObjectResult<VpnCastRelaySession>> updateAllowlist(
    UpdateVpnCastRelayAllowlistRequest request,
  ) async {
    final VpnCastRelaySession? activeSession = _currentSession;
    if (activeSession == null) {
      return ObjectResult<VpnCastRelaySession>.failure(
        actionType: request.actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
          technicalMessage:
              'Cannot update allowlist because no VPN LAN Cast relay session '
              'is currently active.',
        ),
      );
    }

    if (request.allowlist.isEmpty) {
      return ObjectResult<VpnCastRelaySession>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
          technicalMessage: 'LAN Cast relay allowlist cannot be empty.',
        ),
      );
    }

    final ActionResult updateResult = await _nativeEngine
        .updateCastRelayAllowlist(allowlist: request.allowlist);
    if (updateResult.isFailure) {
      return ObjectResult<VpnCastRelaySession>.failure(
        actionType: request.actionType,
        status: updateResult.status,
        error:
            updateResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
              technicalMessage: 'Failed to update LAN Cast relay allowlist.',
            ),
      );
    }

    final VpnCastRelaySession updatedSession = activeSession.copyWith(
      allowlist: request.allowlist,
    );
    _currentSession = updatedSession;
    _emitSession(updatedSession);

    return ObjectResult<VpnCastRelaySession>.success(
      actionType: request.actionType,
      data: updatedSession,
    );
  }

  @override
  Future<ActionResult> stopRelay(StopVpnCastRelayRequest request) async {
    final bool hadActiveSession = _currentSession != null;
    // WHY: Clear `_currentSession` synchronously BEFORE awaiting the native
    // FFI stop so `isAuthorizedActiveRelayUrl` immediately rejects any further
    // `loadMedia` calls with the revoked session token.
    _currentSession = null;
    await _detachActiveSessionObservers();

    final ActionResult stopResult = await _nativeEngine.stopCastRelay();
    if (hadActiveSession) {
      _emitSession(null);
    }

    return stopResult.isFailure
        ? stopResult
        : ActionResult.success(actionType: request.actionType);
  }

  /// Tears down any active relay, cancels active listeners, and closes the
  /// session broadcast stream when the composition root disposes.
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    await stopRelay(const StopVpnCastRelayRequest(reason: 'service_disposed'));
    await _sessionController.close();
  }

  void _attachActiveSessionObservers() {
    _tunnelTelemetrySubscription ??= _tunnelService.telemetryStream.listen(
      _handleTunnelTelemetryEvent,
    );
    final NetworkConnectivityObserver? connectivityObserver =
        _connectivityObserver;
    if (connectivityObserver != null && _connectivitySubscription == null) {
      _connectivitySubscription = connectivityObserver.connectivityChanges
          .listen(_handleConnectivityEvent);
    }
  }

  Future<void> _detachActiveSessionObservers() async {
    await _tunnelTelemetrySubscription?.cancel();
    _tunnelTelemetrySubscription = null;
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }

  void _handleTunnelTelemetryEvent(WireguardTunnelTelemetry telemetry) {
    if (_currentSession == null) {
      return;
    }
    // WHY: The LAN Cast relay strictly proxies into the active WireGuard
    // `gVisor netstack` client. If the WireGuard tunnel disconnects or enters
    // an unverified state, tear down the LAN relay immediately and emit `null`
    // so `PlayerSessionNotifier` cleanly disconnects Cast and resumes locally.
    if (!telemetry.hasVerifiedConnection) {
      unawaited(
        stopRelay(
          const StopVpnCastRelayRequest(reason: 'wireguard_tunnel_dropped'),
        ),
      );
    }
  }

  void _handleConnectivityEvent(NetworkConnectivityEvent event) {
    final VpnCastRelaySession? activeSession = _currentSession;
    if (activeSession == null) {
      return;
    }
    unawaited(_verifyBoundLanIpv4StillActive(activeSession));
  }

  Future<void> _verifyBoundLanIpv4StillActive(
    VpnCastRelaySession activeSession,
  ) async {
    final String? latestLanIpv4 = await _lanIpv4AddressResolver
        .resolveActiveLanIpv4();
    if (_currentSession != activeSession) {
      return;
    }
    // WHY: Non-destructive keepalive or roaming probes where the host's Wi-Fi
    // RFC 1918 IPv4 has NOT changed preserve the active Cast session without
    // interrupting playback. If Wi-Fi dropped, switched SSID, or DHCP assigned
    // a new IPv4, the existing bound listener is unreachable and must be torn
    // down immediately so its token is revoked.
    if (latestLanIpv4 == null || latestLanIpv4 != activeSession.bindIpv4) {
      await stopRelay(
        const StopVpnCastRelayRequest(reason: 'lan_ipv4_changed_or_lost'),
      );
    }
  }

  void _emitSession(VpnCastRelaySession? session) {
    if (!_isDisposed && !_sessionController.isClosed) {
      _sessionController.add(session);
    }
  }
}
