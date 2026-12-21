import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [VpnCastForegroundKeeperService] test double
/// recording Android foreground keep-alive start/stop calls and allowing tests
/// to inject notification **Disconnect** action taps.
final class FakeVpnCastForegroundKeeperService
    implements VpnCastForegroundKeeperService {
  /// Creates a [FakeVpnCastForegroundKeeperService].
  FakeVpnCastForegroundKeeperService({this.startForegroundHandler});

  final StreamController<void> _disconnectController =
      StreamController<void>.broadcast();

  /// Optional custom handler for [startForegroundRelay].
  Future<ActionResult> Function(StartVpnCastForegroundRequest request)?
  startForegroundHandler;

  /// Recorded [StartVpnCastForegroundRequest] calls.
  final List<StartVpnCastForegroundRequest> startRequests =
      <StartVpnCastForegroundRequest>[];

  /// Recorded [StopVpnCastForegroundRequest] calls.
  final List<StopVpnCastForegroundRequest> stopRequests =
      <StopVpnCastForegroundRequest>[];

  /// Number of [disposeService] calls recorded.
  int disposeCount = 0;

  @override
  Stream<void> get notificationDisconnectRequests =>
      _disconnectController.stream;

  /// Simulates the user tapping **Disconnect** on the Android notification.
  void emitNotificationDisconnect() {
    if (!_disconnectController.isClosed) {
      _disconnectController.add(null);
    }
  }

  /// Closes internal stream resources.
  Future<void> dispose() async {
    if (!_disconnectController.isClosed) {
      await _disconnectController.close();
    }
  }

  @override
  Future<ActionResult> startForegroundRelay(
    StartVpnCastForegroundRequest request,
  ) async {
    startRequests.add(request);
    if (startForegroundHandler != null) {
      return startForegroundHandler!(request);
    }
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> stopForegroundRelay(
    StopVpnCastForegroundRequest request,
  ) async {
    stopRequests.add(request);
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> disposeService(
    StopVpnCastForegroundRequest request,
  ) async {
    disposeCount++;
    await dispose();
    return ActionResult.success(actionType: request.actionType);
  }
}
