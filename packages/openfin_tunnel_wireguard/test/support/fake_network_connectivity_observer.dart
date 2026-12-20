import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [NetworkConnectivityObserver] test double used to
/// inject host Wi-Fi / cellular roaming events during unit tests.
final class FakeNetworkConnectivityObserver
    implements NetworkConnectivityObserver {
  final StreamController<NetworkConnectivityEvent> _controller =
      StreamController<NetworkConnectivityEvent>.broadcast();

  @override
  Stream<NetworkConnectivityEvent> get connectivityChanges =>
      _controller.stream;

  /// Emits [event] to active connectivity subscribers.
  void emit(NetworkConnectivityEvent event) {
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  @override
  Future<ActionResult> disposeObserver() async {
    await _controller.close();
    return const ActionResult.success(actionType: ResultActionType.command);
  }
}
