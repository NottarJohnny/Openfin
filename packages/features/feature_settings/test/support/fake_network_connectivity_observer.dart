import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

/// Deterministic [NetworkConnectivityObserver] test double allowing tests to
/// emit network change events on demand.
final class FakeNetworkConnectivityObserver
    implements NetworkConnectivityObserver {
  final StreamController<NetworkConnectivityEvent> _controller =
      StreamController<NetworkConnectivityEvent>.broadcast();

  /// Emits [event] to all active connectivity subscribers.
  void emit(NetworkConnectivityEvent event) {
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  @override
  Stream<NetworkConnectivityEvent> get connectivityChanges =>
      _controller.stream;

  @override
  Future<ActionResult> disposeObserver() async {
    if (!_controller.isClosed) {
      await _controller.close();
    }
    return const ActionResult.success(actionType: ResultActionType.command);
  }
}
