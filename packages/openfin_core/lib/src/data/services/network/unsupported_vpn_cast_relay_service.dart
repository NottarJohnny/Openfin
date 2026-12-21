import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/network/vpn_cast_relay_session.dart';
import '../../../domain/requests/network/check_vpn_cast_relay_support_request.dart';
import '../../../domain/requests/network/start_vpn_cast_relay_request.dart';
import '../../../domain/requests/network/stop_vpn_cast_relay_request.dart';
import '../../../domain/requests/network/update_vpn_cast_relay_allowlist_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/network/vpn_cast_relay_service.dart';

/// Fail-closed default [VpnCastRelayService] used on platforms without an
/// embedded WireGuard LAN Cast relay (Web, Desktop, or standalone widget
/// tests).
final class UnsupportedVpnCastRelayService implements VpnCastRelayService {
  /// Creates a stateless [UnsupportedVpnCastRelayService].
  const UnsupportedVpnCastRelayService();

  static const OpenfinError _unavailableError = OpenfinError(
    code: OpenfinErrorCodes.playerCastVpnRelayUnavailable,
    localizationKey: OpenfinErrorLocalizationKeys.playerCastVpnRelayUnavailable,
    technicalMessage:
        'Embedded VPN LAN Cast relay is not available in this runtime.',
  );

  @override
  VpnCastRelaySession? get currentSession => null;

  @override
  Stream<VpnCastRelaySession?> get sessionStream =>
      const Stream<VpnCastRelaySession?>.empty();

  @override
  bool isAuthorizedActiveRelayUrl(String candidateUrl) => false;

  @override
  Future<ObjectResult<bool>> isRelaySupported(
    CheckVpnCastRelaySupportRequest request,
  ) async {
    return ObjectResult<bool>.success(
      actionType: request.actionType,
      data: false,
    );
  }

  @override
  Future<ObjectResult<VpnCastRelaySession>> startRelay(
    StartVpnCastRelayRequest request,
  ) async {
    return ObjectResult<VpnCastRelaySession>.failure(
      actionType: request.actionType,
      error: _unavailableError,
    );
  }

  @override
  Future<ObjectResult<VpnCastRelaySession>> updateAllowlist(
    UpdateVpnCastRelayAllowlistRequest request,
  ) async {
    return ObjectResult<VpnCastRelaySession>.failure(
      actionType: request.actionType,
      error: _unavailableError,
    );
  }

  @override
  Future<ActionResult> stopRelay(StopVpnCastRelayRequest request) async {
    return ActionResult.success(actionType: request.actionType);
  }
}
