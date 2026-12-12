import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Concrete mobile implementation of [PlayerDeviceControlService] wiring
/// `wakelock_plus`, `screen_brightness` (session-local brightness with clean
/// system restoration on exit), and Openfin's native Android
/// `AudioManager.STREAM_MUSIC` and Picture-in-Picture `MethodChannel` bridges.
final class MobilePlayerDeviceControlService
    implements PlayerDeviceControlService {
  /// Creates a [MobilePlayerDeviceControlService] and attaches the PiP
  /// platform-channel callback listener.
  MobilePlayerDeviceControlService() {
    _pipChannel.setMethodCallHandler(_handlePipMethodCall);
  }

  /// Method channel matching `MainActivity.kt`'s Android PiP bridge.
  static const MethodChannel _pipChannel = MethodChannel(
    'com.openfin.openfin_mobile/pip',
  );

  /// Method channel matching `MainActivity.kt`'s Android media-volume bridge.
  static const MethodChannel _volumeChannel = MethodChannel(
    'com.openfin.openfin_mobile/volume',
  );

  final StreamController<bool> _pipModeController =
      StreamController<bool>.broadcast();

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Stream<bool> get isInPipModeStream => _pipModeController.stream;

  @override
  Future<ObjectResult<bool>> isPipSupported() async {
    if (!_isAndroid) {
      return const ObjectResult<bool>.success(
        actionType: ResultActionType.fetch,
        data: false,
      );
    }
    try {
      final bool? supported = await _pipChannel.invokeMethod<bool>(
        'isPipSupported',
      );
      return ObjectResult<bool>.success(
        actionType: ResultActionType.fetch,
        data: supported ?? false,
      );
    } on Object {
      return const ObjectResult<bool>.success(
        actionType: ResultActionType.fetch,
        data: false,
      );
    }
  }

  @override
  Future<ActionResult> setWakelock(SetPlayerWakelockRequest request) async {
    try {
      await WakelockPlus.toggle(enable: request.isEnabled);
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerDeviceControlFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerDeviceControlFailed,
          technicalMessage: 'Failed to update screen wakelock state.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ObjectResult<double>> getCurrentBrightness() async {
    try {
      final double brightness = await ScreenBrightness.instance.application;
      return ObjectResult<double>.success(
        actionType: ResultActionType.fetch,
        data: brightness.clamp(0.0, 1.0),
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<double>.failure(
        actionType: ResultActionType.fetch,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerDeviceControlFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerDeviceControlFailed,
          technicalMessage: 'Failed to read current screen brightness.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ActionResult> setSessionBrightness(
    SetPlayerBrightnessRequest request,
  ) async {
    try {
      await ScreenBrightness.instance.setApplicationScreenBrightness(
        request.brightness.clamp(0.0, 1.0),
      );
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerDeviceControlFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerDeviceControlFailed,
          technicalMessage: 'Failed to update session-local screen brightness.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ActionResult> restoreSystemBrightness(
    RestorePlayerBrightnessRequest request,
  ) async {
    try {
      await ScreenBrightness.instance.resetApplicationScreenBrightness();
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerDeviceControlFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerDeviceControlFailed,
          technicalMessage: 'Failed to restore system screen brightness.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ObjectResult<double>> getCurrentVolume() async {
    if (!_isAndroid) {
      return const ObjectResult<double>.success(
        actionType: ResultActionType.fetch,
        data: 0.5,
      );
    }
    try {
      final double? volume = await _volumeChannel.invokeMethod<double>(
        'getVolume',
      );
      return ObjectResult<double>.success(
        actionType: ResultActionType.fetch,
        data: (volume ?? 0.5).clamp(0.0, 1.0),
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<double>.failure(
        actionType: ResultActionType.fetch,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerDeviceControlFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerDeviceControlFailed,
          technicalMessage: 'Failed to read device media volume.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ActionResult> setDeviceVolume(SetPlayerVolumeRequest request) async {
    if (!_isAndroid) {
      return ActionResult.success(actionType: request.actionType);
    }
    try {
      await _volumeChannel.invokeMethod<bool>('setVolume', <String, Object>{
        'volume': request.volume.clamp(0.0, 1.0),
      });
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerDeviceControlFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerDeviceControlFailed,
          technicalMessage: 'Failed to update device media volume.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ActionResult> enterPictureInPicture(
    EnterPlayerPipRequest request,
  ) async {
    if (!_isAndroid) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerDeviceControlUnsupported,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerDeviceControlUnsupported,
          technicalMessage:
              'Picture-in-Picture is only supported on Android API 26+.',
        ),
      );
    }
    try {
      final bool? entered = await _pipChannel
          .invokeMethod<bool>('enterPip', <String, Object>{
            'numerator': request.aspectRatioNumerator,
            'denominator': request.aspectRatioDenominator,
          });
      if (entered == true) {
        return ActionResult.success(actionType: request.actionType);
      }
      return ActionResult.failure(
        actionType: request.actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerDeviceControlUnsupported,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerDeviceControlUnsupported,
          technicalMessage:
              'Host Android device declined Picture-in-Picture mode.',
        ),
      );
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerDeviceControlFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerDeviceControlFailed,
          technicalMessage: 'Failed to enter Picture-in-Picture mode.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ActionResult> configureAutoPictureInPicture(
    ConfigurePlayerAutoPipRequest request,
  ) async {
    if (!_isAndroid) {
      return ActionResult.success(actionType: request.actionType);
    }
    try {
      await _pipChannel.invokeMethod<bool>('configureAutoPip', <String, Object>{
        'isEnabled': request.isEnabled,
        'numerator': request.aspectRatioNumerator,
        'denominator': request.aspectRatioDenominator,
      });
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerDeviceControlFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerDeviceControlFailed,
          technicalMessage: 'Failed to configure automatic Picture-in-Picture.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  Future<void> _handlePipMethodCall(MethodCall call) async {
    if (call.method == 'onPipModeChanged' && call.arguments is bool) {
      if (!_pipModeController.isClosed) {
        _pipModeController.add(call.arguments as bool);
      }
    }
  }
}
