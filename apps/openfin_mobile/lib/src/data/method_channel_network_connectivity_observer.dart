import 'dart:async';

import 'package:flutter/services.dart';
import 'package:openfin_core/openfin_core.dart';

/// Platform-channel implementation of [NetworkConnectivityObserver] receiving
/// host OS default-network path transitions from Android's
/// `OpenfinNetworkMonitorBridge` (`ConnectivityManager`) and iOS's
/// `OpenfinNetworkMonitorBridge` (`Network.NWPathMonitor`).
///
/// Lazily attaches to `EventChannel('com.openfin.openfin_mobile/network_events')`
/// only when a Dart subscriber listens to [connectivityChanges], and swallows
/// [MissingPluginException] cleanly so headless widget tests and non-mobile
/// hosts continue running without errors.
final class MethodChannelNetworkConnectivityObserver
    implements NetworkConnectivityObserver {
  /// Creates a [MethodChannelNetworkConnectivityObserver] with an optional
  /// injectable [eventChannel] for deterministic unit testing.
  MethodChannelNetworkConnectivityObserver({EventChannel? eventChannel})
    : _eventChannel =
          eventChannel ?? const EventChannel(networkEventsChannelName) {
    _controller = StreamController<NetworkConnectivityEvent>.broadcast(
      onListen: _ensureEventChannelAttached,
    );
  }

  /// Canonical Flutter EventChannel name publishing OS network path events.
  static const String networkEventsChannelName =
      'com.openfin.openfin_mobile/network_events';

  final EventChannel _eventChannel;
  late final StreamController<NetworkConnectivityEvent> _controller;
  StreamSubscription<Object?>? _eventSubscription;
  bool _isDisposed = false;

  @override
  Stream<NetworkConnectivityEvent> get connectivityChanges =>
      _controller.stream;

  @override
  Future<ActionResult> disposeObserver() async {
    if (_isDisposed) {
      return const ActionResult.success(actionType: ResultActionType.command);
    }
    _isDisposed = true;
    await _eventSubscription?.cancel();
    _eventSubscription = null;
    await _controller.close();
    return const ActionResult.success(actionType: ResultActionType.command);
  }

  void _ensureEventChannelAttached() {
    if (_isDisposed || _eventSubscription != null) {
      return;
    }
    try {
      _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
        _handleRawEvent,
        onError: (Object error, StackTrace stackTrace) {
          // WHY: Headless widget tests and unsupported hosts do not register
          // the native mobile network EventChannel; keep the observer alive
          // without surfacing unhandled async stream errors.
          if (_isDisposed) {
            return;
          }
          if (error is MissingPluginException) {
            return;
          }
        },
      );
    } on MissingPluginException {
      // Expected on headless test runners without a native platform bridge.
    }
  }

  void _handleRawEvent(Object? rawEvent) {
    if (_isDisposed || rawEvent is! String) {
      return;
    }
    final NetworkConnectivityEvent? mappedEvent = switch (rawEvent) {
      'networkChanged' => NetworkConnectivityEvent.networkChanged,
      'connectivityLost' => NetworkConnectivityEvent.connectivityLost,
      'connectivityRestored' => NetworkConnectivityEvent.connectivityRestored,
      _ => null,
    };
    if (mappedEvent != null && !_controller.isClosed) {
      _controller.add(mappedEvent);
    }
  }
}
