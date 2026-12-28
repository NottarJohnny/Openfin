import 'dart:async';

import 'package:flutter/services.dart';
import 'package:openfin_core/openfin_core.dart';

/// Platform-channel implementation of [NetworkConnectivityObserver] receiving
/// Android TV / Fire TV default-network path transitions from
/// `OpenfinNetworkMonitorBridge` (`ConnectivityManager`) over
/// `EventChannel('com.openfin.openfin_tv/network_events')`.
///
/// Lazily attaches when a Dart subscriber listens to [connectivityChanges] and
/// ignores [MissingPluginException] cleanly in headless tests.
final class TvMethodChannelNetworkConnectivityObserver
    implements NetworkConnectivityObserver {
  /// Creates a [TvMethodChannelNetworkConnectivityObserver].
  TvMethodChannelNetworkConnectivityObserver({EventChannel? eventChannel})
    : _eventChannel =
          eventChannel ?? const EventChannel(networkEventsChannelName) {
    _controller = StreamController<NetworkConnectivityEvent>.broadcast(
      onListen: _ensureEventChannelAttached,
    );
  }

  /// Canonical Flutter EventChannel name publishing TV OS network path events.
  static const String networkEventsChannelName =
      'com.openfin.openfin_tv/network_events';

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
          if (_isDisposed || error is MissingPluginException) {
            return;
          }
        },
      );
    } on MissingPluginException {
      // Expected in headless widget tests without a native Android TV bridge.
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
