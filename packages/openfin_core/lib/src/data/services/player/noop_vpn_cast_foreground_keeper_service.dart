import '../../../domain/requests/player/start_vpn_cast_foreground_request.dart';
import '../../../domain/requests/player/stop_vpn_cast_foreground_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/services/player/vpn_cast_foreground_keeper_service.dart';

/// Zero-overhead no-op implementation of [VpnCastForegroundKeeperService] used
/// on iOS, Desktop, Web, and unit/widget test scopes where no Android
/// Foreground Service exists.
final class NoopVpnCastForegroundKeeperService
    implements VpnCastForegroundKeeperService {
  /// Creates a stateless [NoopVpnCastForegroundKeeperService].
  const NoopVpnCastForegroundKeeperService();

  @override
  Stream<void> get notificationDisconnectRequests => const Stream<void>.empty();

  @override
  Future<ActionResult> startForegroundRelay(
    StartVpnCastForegroundRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> stopForegroundRelay(
    StopVpnCastForegroundRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> disposeService(
    StopVpnCastForegroundRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }
}
