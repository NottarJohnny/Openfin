import '../../models/network/network_connectivity_event.dart';
import '../../results/action_result.dart';

/// Pure-Dart domain contract publishing host OS network interface changes so
/// Openfin can trigger non-destructive WireGuard UDP socket rebinding during
/// Wi-Fi <-> 5G/LTE roaming.
abstract interface class NetworkConnectivityObserver {
  /// Broadcast stream emitting [NetworkConnectivityEvent] values whenever the
  /// host OS default network path changes, drops, or recovers.
  Stream<NetworkConnectivityEvent> get connectivityChanges;

  /// Releases any underlying native platform listener or stream controller.
  Future<ActionResult> disposeObserver();
}
