import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [WireguardTunnelService] test double for
/// `feature_settings` unit and widget tests without importing
/// `openfin_tunnel_wireguard`.
final class FakeWireguardTunnelService implements WireguardTunnelService {
  /// Creates a [FakeWireguardTunnelService].
  FakeWireguardTunnelService({
    this.shouldFailHandshake = false,
    this.nextConnectFailure,
  });

  /// Canonical 64-character hex capability token used in fake loopback URLs.
  static const String sampleCapabilityToken =
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

  /// Base loopback capability-bridge URL emitted when connected.
  static const String sampleLoopbackBridgeBaseUrl =
      'http://127.0.0.1:54321/t/$sampleCapabilityToken';

  final StreamController<WireguardTunnelTelemetry> _telemetryController =
      StreamController<WireguardTunnelTelemetry>.broadcast();

  WireguardTunnelTelemetry _currentTelemetry =
      WireguardTunnelTelemetry.unconfigured;

  /// Simulates a `Noise_IKpsk2` handshake timeout when `true`.
  bool shouldFailHandshake;

  /// Optional custom [OpenfinError] returned on [connectTunnel] /
  /// [reconnectTunnel] (for example `wireguardNativeEngineUnavailable`).
  OpenfinError? nextConnectFailure;

  /// Number of [connectTunnel] calls recorded.
  int connectCallCount = 0;

  /// Number of [reconnectTunnel] calls recorded.
  int reconnectCallCount = 0;

  /// Number of [notifyNetworkChanged] calls recorded.
  int notifyNetworkChangedCallCount = 0;

  /// Simulates a failed non-destructive liveness probe on
  /// [notifyNetworkChanged] when `true`.
  bool shouldFailNetworkChangedProbe = false;

  /// Number of [disconnectTunnel] calls recorded.
  int disconnectCallCount = 0;

  /// Number of [updateAllowedOrigins] calls recorded.
  int updateAllowedOriginsCallCount = 0;

  @override
  Stream<WireguardTunnelTelemetry> get telemetryStream =>
      _telemetryController.stream;

  @override
  WireguardTunnelTelemetry get currentTelemetry => _currentTelemetry;

  @override
  Future<ObjectResult<WireguardTunnelProfile>> parseConfig(
    ParseWireguardConfigRequest parseRequest,
  ) async {
    final Map<String, String> interfaceValues = <String, String>{};
    final Map<String, String> peerValues = <String, String>{};
    String? currentSection;

    for (final String rawLine in parseRequest.rawConfigText.split('\n')) {
      final String trimmed = rawLine.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) {
        continue;
      }
      if (trimmed.toLowerCase() == '[interface]') {
        currentSection = 'interface';
        continue;
      }
      if (trimmed.toLowerCase() == '[peer]') {
        currentSection = 'peer';
        continue;
      }
      final int separatorIndex = trimmed.indexOf('=');
      if (separatorIndex <= 0 || currentSection == null) {
        continue;
      }
      final String key = trimmed
          .substring(0, separatorIndex)
          .trim()
          .toLowerCase();
      final String value = trimmed.substring(separatorIndex + 1).trim();
      if (currentSection == 'interface') {
        interfaceValues[key] = value;
      } else {
        peerValues[key] = value;
      }
    }

    final WireguardTunnelProfile candidate = WireguardTunnelProfile(
      profileName:
          parseRequest.suggestedProfileName ??
          WireguardTunnelProfile.defaultProfileName,
      interfaceConfig: WireguardInterfaceConfig(
        privateKey: interfaceValues['privatekey'] ?? '',
        addresses: IpCidrValidator.splitCommaSeparatedTokens(
          interfaceValues['address'] ?? '',
        ),
        dnsServers: IpCidrValidator.splitCommaSeparatedTokens(
          interfaceValues['dns'] ?? '',
        ),
        mtu:
            int.tryParse(interfaceValues['mtu'] ?? '') ??
            WireguardInterfaceConfig.defaultMtu,
      ),
      peerConfig: WireguardPeerConfig(
        publicKey: peerValues['publickey'] ?? '',
        presharedKey: peerValues['presharedkey'],
        endpoint: peerValues['endpoint'] ?? '',
        allowedIps: IpCidrValidator.splitCommaSeparatedTokens(
          peerValues['allowedips'] ?? '',
        ),
        persistentKeepaliveSeconds: int.tryParse(
          peerValues['persistentkeepalive'] ?? '',
        ),
      ),
    );

    return WireguardProfileValidator.validateAndNormalize(
      candidate,
      actionType: parseRequest.actionType,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> connectTunnel(
    ConnectWireguardTunnelRequest connectRequest,
  ) async {
    connectCallCount++;
    return _completeConnectOrReconnect(
      profile: connectRequest.profile,
      allowedOriginsBySlot: connectRequest.allowedOriginsBySlot,
      actionType: connectRequest.actionType,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> reconnectTunnel(
    ReconnectWireguardTunnelRequest reconnectRequest,
  ) async {
    reconnectCallCount++;
    return _completeConnectOrReconnect(
      profile: reconnectRequest.profile,
      allowedOriginsBySlot: reconnectRequest.allowedOriginsBySlot,
      actionType: reconnectRequest.actionType,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> notifyNetworkChanged(
    NotifyWireguardNetworkChangedRequest networkChangedRequest,
  ) async {
    notifyNetworkChangedCallCount++;
    if (shouldFailNetworkChangedProbe ||
        _currentTelemetry.status != WireguardConnectionStatus.connected) {
      const OpenfinError offlineError = OpenfinError(
        code: OpenfinErrorCodes.wireguardHandshakeTimeout,
        localizationKey: OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout,
        technicalMessage:
            'Simulated WireGuard peer liveness probe timeout after network '
            'change.',
      );
      return ObjectResult<WireguardTunnelTelemetry>.failure(
        actionType: networkChangedRequest.actionType,
        status: ResultStatus.offline,
        error: offlineError,
      );
    }
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: networkChangedRequest.actionType,
      data: _currentTelemetry,
    );
  }

  @override
  Future<ActionResult> disconnectTunnel(
    DisconnectWireguardTunnelRequest disconnectRequest,
  ) async {
    disconnectCallCount++;
    emitTelemetry(
      WireguardTunnelTelemetry(
        status: _currentTelemetry.profileName != null
            ? WireguardConnectionStatus.disconnected
            : WireguardConnectionStatus.unconfigured,
        profileName: _currentTelemetry.profileName,
        peerEndpoint: _currentTelemetry.peerEndpoint,
        clientTunnelAddresses: _currentTelemetry.clientTunnelAddresses,
      ),
    );
    return ActionResult.success(actionType: disconnectRequest.actionType);
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> updateAllowedOrigins(
    UpdateWireguardAllowedOriginsRequest updateRequest,
  ) async {
    updateAllowedOriginsCallCount++;
    if (_currentTelemetry.status == WireguardConnectionStatus.connected) {
      emitTelemetry(
        _currentTelemetry.copyWith(
          registeredOriginsBySlot: _normalizeOrigins(
            updateRequest.allowedOriginsBySlot,
          ),
        ),
      );
    }
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: updateRequest.actionType,
      data: _currentTelemetry,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> getTelemetry(
    GetWireguardTunnelTelemetryRequest telemetryRequest,
  ) async {
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: telemetryRequest.actionType,
      data: _currentTelemetry,
    );
  }

  /// Pushes [telemetry] to both [currentTelemetry] and [telemetryStream].
  void emitTelemetry(WireguardTunnelTelemetry telemetry) {
    _currentTelemetry = telemetry;
    if (!_telemetryController.isClosed) {
      _telemetryController.add(telemetry);
    }
  }

  /// Closes the internal telemetry broadcast stream.
  Future<void> dispose() async {
    await _telemetryController.close();
  }

  ObjectResult<WireguardTunnelTelemetry> _completeConnectOrReconnect({
    required WireguardTunnelProfile profile,
    required Map<VpnOriginSlot, String> allowedOriginsBySlot,
    required ResultActionType actionType,
  }) {
    final OpenfinError? injectedFailure = nextConnectFailure;
    if (injectedFailure != null) {
      final bool isHandshakeTimeout =
          injectedFailure.code == OpenfinErrorCodes.wireguardHandshakeTimeout;
      final WireguardTunnelTelemetry failedTelemetry = WireguardTunnelTelemetry(
        status: isHandshakeTimeout
            ? WireguardConnectionStatus.handshakeFailed
            : WireguardConnectionStatus.disconnected,
        profileName: profile.profileName,
        peerEndpoint: profile.peerConfig.endpoint,
        clientTunnelAddresses: profile.interfaceConfig.addresses,
        lastError: injectedFailure,
      );
      emitTelemetry(failedTelemetry);
      return ObjectResult<WireguardTunnelTelemetry>.failure(
        actionType: actionType,
        status: isHandshakeTimeout
            ? ResultStatus.offline
            : ResultStatus.failure,
        error: injectedFailure,
      );
    }

    if (shouldFailHandshake) {
      const OpenfinError timeoutError = OpenfinError(
        code: OpenfinErrorCodes.wireguardHandshakeTimeout,
        localizationKey: OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout,
        technicalMessage: 'Simulated WireGuard peer handshake timeout.',
      );
      final WireguardTunnelTelemetry failedTelemetry = WireguardTunnelTelemetry(
        status: WireguardConnectionStatus.handshakeFailed,
        profileName: profile.profileName,
        peerEndpoint: profile.peerConfig.endpoint,
        clientTunnelAddresses: profile.interfaceConfig.addresses,
        lastError: timeoutError,
      );
      emitTelemetry(failedTelemetry);
      return ObjectResult<WireguardTunnelTelemetry>.failure(
        actionType: actionType,
        status: ResultStatus.offline,
        error: timeoutError,
      );
    }

    final WireguardTunnelTelemetry connectedTelemetry =
        WireguardTunnelTelemetry(
          status: WireguardConnectionStatus.connected,
          profileName: profile.profileName,
          peerEndpoint: profile.peerConfig.endpoint,
          clientTunnelAddresses: profile.interfaceConfig.addresses,
          lastHandshakeAtUtc: DateTime.utc(2026, 12, 16, 18, 30),
          rxBytes: 65536,
          txBytes: 32768,
          loopbackBridgeBaseUrl: sampleLoopbackBridgeBaseUrl,
          registeredOriginsBySlot: _normalizeOrigins(allowedOriginsBySlot),
        );
    emitTelemetry(connectedTelemetry);
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: actionType,
      data: connectedTelemetry,
    );
  }

  static Map<VpnOriginSlot, String> _normalizeOrigins(
    Map<VpnOriginSlot, String> rawOriginsBySlot,
  ) {
    final Map<VpnOriginSlot, String> normalized = <VpnOriginSlot, String>{};
    for (final MapEntry<VpnOriginSlot, String> entry
        in rawOriginsBySlot.entries) {
      final String? origin = OpenfinServerUrlValidator.extractCanonicalOrigin(
        entry.value,
      );
      if (origin != null) {
        normalized[entry.key] = origin;
      }
    }
    return normalized;
  }
}
