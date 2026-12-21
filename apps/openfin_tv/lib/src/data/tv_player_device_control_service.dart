import 'package:openfin_core/openfin_core.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Wakelock-only [PlayerDeviceControlService] tailored for 10-foot Android TV,
/// Google TV, and Amazon Fire TV hardware.
///
/// Television displays do not expose mobile screen-brightness sliders,
/// touch-drag system volume channels, or phone Picture-in-Picture windows;
/// accordingly this adapter delegates strictly [setWakelock] to [WakelockPlus]
/// while keeping brightness/volume/auto-PiP as safe no-ops and explicitly
/// reporting PiP as unsupported.
final class TvPlayerDeviceControlService implements PlayerDeviceControlService {
  /// Creates a [TvPlayerDeviceControlService].
  ///
  /// Supply [wakelockToggle] in unit tests to avoid invoking platform channels.
  TvPlayerDeviceControlService({
    Future<void> Function({required bool enable})? wakelockToggle,
  }) : _wakelockToggle = wakelockToggle ?? _defaultWakelockToggle;

  /// Safe neutral normalized level returned for non-applicable TV brightness
  /// and volume queries.
  static const double _neutralNormalizedLevel = 0.5;

  final Future<void> Function({required bool enable}) _wakelockToggle;

  static Future<void> _defaultWakelockToggle({required bool enable}) {
    return WakelockPlus.toggle(enable: enable);
  }

  @override
  Stream<bool> get isInPipModeStream => const Stream<bool>.empty();

  @override
  Future<ObjectResult<bool>> isPipSupported() async {
    return const ObjectResult<bool>.success(
      actionType: ResultActionType.fetch,
      data: false,
    );
  }

  @override
  Future<ActionResult> setWakelock(SetPlayerWakelockRequest request) async {
    try {
      await _wakelockToggle(enable: request.isEnabled);
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerDeviceControlFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerDeviceControlFailed,
          technicalMessage: 'Failed to update TV screen wakelock.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ObjectResult<double>> getCurrentBrightness() async {
    return const ObjectResult<double>.success(
      actionType: ResultActionType.fetch,
      data: _neutralNormalizedLevel,
    );
  }

  @override
  Future<ActionResult> setSessionBrightness(
    SetPlayerBrightnessRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> restoreSystemBrightness(
    RestorePlayerBrightnessRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ObjectResult<double>> getCurrentVolume() async {
    return const ObjectResult<double>.success(
      actionType: ResultActionType.fetch,
      data: _neutralNormalizedLevel,
    );
  }

  @override
  Future<ActionResult> setDeviceVolume(SetPlayerVolumeRequest request) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> enterPictureInPicture(
    EnterPlayerPipRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      status: ResultStatus.validationError,
      error: const OpenfinError(
        code: OpenfinErrorCodes.playerDeviceControlUnsupported,
        localizationKey:
            OpenfinErrorLocalizationKeys.playerDeviceControlUnsupported,
        technicalMessage:
            'Picture-in-Picture is not supported on the Openfin TV shell.',
      ),
    );
  }

  @override
  Future<ActionResult> configureAutoPictureInPicture(
    ConfigurePlayerAutoPipRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }
}
