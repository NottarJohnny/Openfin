import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [WireguardTunnelService] test double exposing
/// mutable telemetry snapshots and an injectable [telemetryStream] for testing
/// `UserspaceVpnCastRelayService` lifecycle and drop handling.
final class FakeWireguardTunnelService implements WireguardTunnelService {
  /// Creates a [FakeWireguardTunnelService] with an initial [telemetry] state.
  FakeWireguardTunnelService({WireguardTunnelTelemetry? telemetry})
    : _currentTelemetry = telemetry ?? WireguardTunnelTelemetry.unconfigured;

  final StreamController<WireguardTunnelTelemetry> _telemetryController =
      StreamController<WireguardTunnelTelemetry>.broadcast();

  WireguardTunnelTelemetry _currentTelemetry;

  @override
  WireguardTunnelTelemetry get currentTelemetry => _currentTelemetry;

  @override
  Stream<WireguardTunnelTelemetry> get telemetryStream =>
      _telemetryController.stream;

  /// Updates [currentTelemetry] and broadcasts [telemetry] to subscribers.
  void emitTelemetry(WireguardTunnelTelemetry telemetry) {
    _currentTelemetry = telemetry;
    if (!_telemetryController.isClosed) {
      _telemetryController.add(telemetry);
    }
  }

  /// Closes the underlying telemetry stream controller.
  Future<void> dispose() async {
    await _telemetryController.close();
  }

  @override
  Future<ObjectResult<WireguardTunnelProfile>> parseConfig(
    ParseWireguardConfigRequest request,
  ) async {
    return ObjectResult<WireguardTunnelProfile>.failure(
      actionType: request.actionType,
      error: const OpenfinError(
        code: OpenfinErrorCodes.wireguardUnsupportedOnWeb,
        localizationKey: OpenfinErrorLocalizationKeys.wireguardUnsupportedOnWeb,
        technicalMessage: 'Not implemented in FakeWireguardTunnelService.',
      ),
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> connectTunnel(
    ConnectWireguardTunnelRequest request,
  ) async {
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _currentTelemetry,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> reconnectTunnel(
    ReconnectWireguardTunnelRequest request,
  ) async {
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _currentTelemetry,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> notifyNetworkChanged(
    NotifyWireguardNetworkChangedRequest request,
  ) async {
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _currentTelemetry,
    );
  }

  @override
  Future<ActionResult> disconnectTunnel(
    DisconnectWireguardTunnelRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> updateAllowedOrigins(
    UpdateWireguardAllowedOriginsRequest request,
  ) async {
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _currentTelemetry,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> getTelemetry(
    GetWireguardTunnelTelemetryRequest request,
  ) async {
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _currentTelemetry,
    );
  }
}
