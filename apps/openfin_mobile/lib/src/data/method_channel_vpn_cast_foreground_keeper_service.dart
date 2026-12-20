import 'dart:async';

import 'package:flutter/services.dart';
import 'package:openfin_core/openfin_core.dart';

/// Platform-channel implementation of [VpnCastForegroundKeeperService] bridging
/// Flutter to Android's `OpenfinVpnCastForegroundBridge` /
/// `OpenfinVpnCastRelayService` (`foregroundServiceType="mediaPlayback"`,
/// `WifiLock`, partial `WakeLock`, and localized persistent notification with a
/// quick **Disconnect** action).
///
/// ### Zero Idle Footprint Invariant (`ADR-0014`)
/// - Defers attaching to [eventChannel] strictly until [startForegroundRelay]
///   succeeds, and detaches immediately in [stopForegroundRelay] and
///   [disposeService]. Cold startup, local VPN playback, and Web-mode casting
///   keep `0` active platform EventChannel listeners.
/// - On iOS, Desktop, and headless tests without the Android foreground bridge,
///   [MissingPluginException] degrades silently to a zero-overhead no-op.
final class MethodChannelVpnCastForegroundKeeperService
    implements VpnCastForegroundKeeperService {
  /// Creates a [MethodChannelVpnCastForegroundKeeperService] with optional
  /// injectable channels for deterministic unit testing.
  MethodChannelVpnCastForegroundKeeperService({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  }) : _methodChannel =
           methodChannel ?? const MethodChannel(foregroundMethodChannelName),
       _eventChannel =
           eventChannel ?? const EventChannel(foregroundEventChannelName);

  /// Canonical Flutter MethodChannel name for VPN Cast foreground commands.
  static const String foregroundMethodChannelName =
      'com.openfin.openfin_mobile/vpn_cast_foreground';

  /// Canonical Flutter EventChannel name delivering notification **Disconnect**
  /// actions from Android's `OpenfinVpnCastRelayService`.
  static const String foregroundEventChannelName =
      'com.openfin.openfin_mobile/vpn_cast_foreground_events';

  static const String _disconnectRequestedEvent = 'disconnectRequested';

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;
  final StreamController<void> _disconnectController =
      StreamController<void>.broadcast();

  StreamSubscription<Object?>? _eventSubscription;
  bool _isDisposed = false;

  @override
  Stream<void> get notificationDisconnectRequests =>
      _disconnectController.stream;

  @override
  Future<ActionResult> startForegroundRelay(
    StartVpnCastForegroundRequest request,
  ) async {
    if (_isDisposed) {
      return ActionResult.success(actionType: request.actionType);
    }

    try {
      await _methodChannel
          .invokeMethod<Object?>('startForegroundRelay', <String, Object?>{
            'deviceName': request.deviceName.trim(),
            'mediaTitle': request.mediaTitle?.trim(),
          });
      _ensureEventStreamAttached();
      return ActionResult.success(actionType: request.actionType);
    } on MissingPluginException {
      // iOS, Desktop, and headless widget tests have no Android FGS bridge.
      return ActionResult.success(actionType: request.actionType);
    } on PlatformException catch (platformError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayForegroundServiceFailed,
          localizationKey: OpenfinErrorLocalizationKeys
              .playerCastVpnRelayForegroundServiceFailed,
          technicalMessage: OpenfinServerUrlValidator.redactCapabilityTokens(
            platformError.message ??
                'Android VPN Cast foreground service failed to start '
                    '(${platformError.code}).',
          ),
          cause: platformError,
          stackTrace: stackTrace,
        ),
      );
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayForegroundServiceFailed,
          localizationKey: OpenfinErrorLocalizationKeys
              .playerCastVpnRelayForegroundServiceFailed,
          technicalMessage: OpenfinServerUrlValidator.redactCapabilityTokens(
            'Unexpected error starting VPN Cast foreground service: '
            '$caughtError',
          ),
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ActionResult> stopForegroundRelay(
    StopVpnCastForegroundRequest request,
  ) async {
    await _detachEventStream();
    if (_isDisposed) {
      return ActionResult.success(actionType: request.actionType);
    }
    try {
      await _methodChannel.invokeMethod<Object?>(
        'stopForegroundRelay',
        <String, Object?>{'reason': request.reason},
      );
      return ActionResult.success(actionType: request.actionType);
    } on MissingPluginException {
      return ActionResult.success(actionType: request.actionType);
    } on Object {
      // Best-effort foreground service teardown must never block Cast cleanup.
      return ActionResult.success(actionType: request.actionType);
    }
  }

  @override
  Future<ActionResult> disposeService(
    StopVpnCastForegroundRequest request,
  ) async {
    if (_isDisposed) {
      return ActionResult.success(actionType: request.actionType);
    }
    _isDisposed = true;
    await _detachEventStream();
    try {
      await _methodChannel.invokeMethod<void>('disposeService');
    } on Object {
      // Best-effort native cleanup during app disposal.
    }
    await _disconnectController.close();
    return ActionResult.success(actionType: request.actionType);
  }

  void _ensureEventStreamAttached() {
    if (_isDisposed || _eventSubscription != null) {
      return;
    }
    try {
      _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
        (Object? rawEvent) {
          if (_isDisposed) {
            return;
          }
          if (rawEvent == _disconnectRequestedEvent) {
            _disconnectController.add(null);
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          // Keep stream resilient if platform channel disconnects during teardown.
        },
      );
    } on MissingPluginException {
      // Headless or non-Android runtime without EventChannel handler.
    }
  }

  Future<void> _detachEventStream() async {
    await _eventSubscription?.cancel();
    _eventSubscription = null;
  }
}
