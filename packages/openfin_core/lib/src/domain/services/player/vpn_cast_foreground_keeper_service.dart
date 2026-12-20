import '../../requests/player/start_vpn_cast_foreground_request.dart';
import '../../requests/player/stop_vpn_cast_foreground_request.dart';
import '../../results/action_result.dart';

/// Pure-Dart service contract managing OS background keep-alive for active VPN
/// Cast relaying (Android `mediaPlayback` Foreground Service with `WifiLock` +
/// partial `WakeLock` and localized persistent notification with a quick
/// **Disconnect** action; zero-overhead no-op on iOS/Desktop/Web).
abstract interface class VpnCastForegroundKeeperService {
  /// Broadcast stream emitting an event whenever the user taps the
  /// **Disconnect** action directly on the Android persistent VPN Cast
  /// notification.
  Stream<void> get notificationDisconnectRequests;

  /// Promotes the foreground keep-alive service and acquires `WifiLock` and
  /// partial `WakeLock` strictly for an active VPN Cast session.
  Future<ActionResult> startForegroundRelay(
    StartVpnCastForegroundRequest request,
  );

  /// Stops the foreground keep-alive service, dismisses its ongoing
  /// notification, and releases `WifiLock` and partial `WakeLock` immediately.
  Future<ActionResult> stopForegroundRelay(
    StopVpnCastForegroundRequest request,
  );

  /// Stops any active foreground keep-alive service and releases platform
  /// channel subscriptions when the composition root disposes.
  Future<ActionResult> disposeService(StopVpnCastForegroundRequest request);
}
