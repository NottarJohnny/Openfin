import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/requests/player/configure_player_auto_pip_request.dart';
import '../../../domain/requests/player/enter_player_pip_request.dart';
import '../../../domain/requests/player/restore_player_brightness_request.dart';
import '../../../domain/requests/player/set_player_brightness_request.dart';
import '../../../domain/requests/player/set_player_volume_request.dart';
import '../../../domain/requests/player/set_player_wakelock_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_action_type.dart';
import '../../../domain/services/player/player_device_control_service.dart';

/// Safe no-op implementation of [PlayerDeviceControlService] used as a default
/// in unit/widget tests and on host platforms without native device control
/// bindings.
///
/// Reports Picture-in-Picture as unsupported (`false`), keeps brightness and
/// volume at neutral `0.5` values, and succeeds cleanly on wakelock/restore
/// commands.
final class NoopPlayerDeviceControlService
    implements PlayerDeviceControlService {
  /// Creates a [NoopPlayerDeviceControlService].
  const NoopPlayerDeviceControlService();

  static const OpenfinError _pipUnsupportedError = OpenfinError(
    code: OpenfinErrorCodes.playerDeviceControlUnsupported,
    localizationKey:
        OpenfinErrorLocalizationKeys.playerDeviceControlUnsupported,
    technicalMessage:
        'Picture-in-Picture is not supported by NoopPlayerDeviceControlService.',
  );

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
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ObjectResult<double>> getCurrentBrightness() async {
    return const ObjectResult<double>.success(
      actionType: ResultActionType.fetch,
      data: 0.5,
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
      data: 0.5,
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
      error: _pipUnsupportedError,
    );
  }

  @override
  Future<ActionResult> configureAutoPictureInPicture(
    ConfigurePlayerAutoPipRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }
}
