import '../../../domain/models/network/network_connectivity_event.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/result_action_type.dart';
import '../../../domain/services/network/network_connectivity_observer.dart';

/// No-op [NetworkConnectivityObserver] fallback used on platforms without a
/// native roaming monitor (such as Web builds or headless unit tests).
final class UnsupportedNetworkConnectivityObserver
    implements NetworkConnectivityObserver {
  /// Creates a stateless [UnsupportedNetworkConnectivityObserver].
  const UnsupportedNetworkConnectivityObserver();

  @override
  Stream<NetworkConnectivityEvent> get connectivityChanges =>
      const Stream<NetworkConnectivityEvent>.empty();

  @override
  Future<ActionResult> disposeObserver() async {
    return const ActionResult.success(actionType: ResultActionType.command);
  }
}
