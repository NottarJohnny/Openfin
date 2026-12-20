import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/network/wireguard_tunnel_profile.dart';
import '../../../domain/models/network/wireguard_tunnel_telemetry.dart';
import '../../../domain/requests/network/connect_wireguard_tunnel_request.dart';
import '../../../domain/requests/network/disconnect_wireguard_tunnel_request.dart';
import '../../../domain/requests/network/get_wireguard_tunnel_telemetry_request.dart';
import '../../../domain/requests/network/notify_wireguard_network_changed_request.dart';
import '../../../domain/requests/network/parse_wireguard_config_request.dart';
import '../../../domain/requests/network/reconnect_wireguard_tunnel_request.dart';
import '../../../domain/requests/network/update_wireguard_allowed_origins_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_action_type.dart';
import '../../../domain/services/network/wireguard_tunnel_service.dart';

/// Default fail-closed [WireguardTunnelService] fallback used in browser-only
/// `openfin_web` builds or standalone widget test scopes without a wired tunnel
/// engine.
final class UnsupportedWireguardTunnelService
    implements WireguardTunnelService {
  /// Creates a stateless [UnsupportedWireguardTunnelService].
  const UnsupportedWireguardTunnelService();

  static const OpenfinError _unsupportedError = OpenfinError(
    code: OpenfinErrorCodes.wireguardUnsupportedOnWeb,
    localizationKey: OpenfinErrorLocalizationKeys.wireguardUnsupportedOnWeb,
    technicalMessage:
        'Userspace UDP WireGuard tunneling is not configured or supported in '
        'this runtime.',
  );

  @override
  Stream<WireguardTunnelTelemetry> get telemetryStream =>
      const Stream<WireguardTunnelTelemetry>.empty();

  @override
  WireguardTunnelTelemetry get currentTelemetry =>
      WireguardTunnelTelemetry.unconfigured;

  @override
  Future<ObjectResult<WireguardTunnelProfile>> parseConfig(
    ParseWireguardConfigRequest request,
  ) async {
    return ObjectResult<WireguardTunnelProfile>.failure(
      actionType: request.actionType,
      error: _unsupportedError,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> connectTunnel(
    ConnectWireguardTunnelRequest request,
  ) async {
    return _unsupportedTelemetryFailure(request.actionType);
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> reconnectTunnel(
    ReconnectWireguardTunnelRequest request,
  ) async {
    return _unsupportedTelemetryFailure(request.actionType);
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> notifyNetworkChanged(
    NotifyWireguardNetworkChangedRequest request,
  ) async {
    return _unsupportedTelemetryFailure(request.actionType);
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
    return _unsupportedTelemetryFailure(request.actionType);
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> getTelemetry(
    GetWireguardTunnelTelemetryRequest request,
  ) async {
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: WireguardTunnelTelemetry.unconfigured,
    );
  }

  static ObjectResult<WireguardTunnelTelemetry> _unsupportedTelemetryFailure(
    ResultActionType actionType,
  ) {
    return ObjectResult<WireguardTunnelTelemetry>.failure(
      actionType: actionType,
      error: _unsupportedError,
    );
  }
}
