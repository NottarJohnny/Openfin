import '../../requests/player/configure_player_auto_pip_request.dart';
import '../../requests/player/enter_player_pip_request.dart';
import '../../requests/player/restore_player_brightness_request.dart';
import '../../requests/player/set_player_brightness_request.dart';
import '../../requests/player/set_player_volume_request.dart';
import '../../requests/player/set_player_wakelock_request.dart';
import '../../results/action_result.dart';
import '../../results/object_result.dart';

/// Pure-Dart platform device control contract isolating OS-specific player
/// integrations (screen wakelock, session brightness, device media volume, and
/// Picture-in-Picture) from `feature_player`.
///
/// Implemented inside platform app shells (for example
/// `MobilePlayerDeviceControlService` in `apps/openfin_mobile`).
abstract interface class PlayerDeviceControlService {
  /// Broadcast stream emitting `true` when the host window enters OS
  /// Picture-in-Picture mode and `false` when returning to fullscreen.
  Stream<bool> get isInPipModeStream;

  /// Checks whether Picture-in-Picture is supported by the current host OS and
  /// device configuration.
  Future<ObjectResult<bool>> isPipSupported();

  /// Enables or releases the device screen wakelock.
  Future<ActionResult> setWakelock(SetPlayerWakelockRequest request);

  /// Reads the current normalized screen brightness (`0.0`–`1.0`).
  Future<ObjectResult<double>> getCurrentBrightness();

  /// Updates session-local screen brightness (`0.0`–`1.0`) without permanently
  /// altering system brightness.
  Future<ActionResult> setSessionBrightness(SetPlayerBrightnessRequest request);

  /// Restores the host device's system brightness upon exiting the player.
  Future<ActionResult> restoreSystemBrightness(
    RestorePlayerBrightnessRequest request,
  );

  /// Reads the current normalized device media volume (`0.0`–`1.0`).
  Future<ObjectResult<double>> getCurrentVolume();

  /// Updates the host device media volume (`0.0`–`1.0`).
  Future<ActionResult> setDeviceVolume(SetPlayerVolumeRequest request);

  /// Requests OS Picture-in-Picture mode manually (Android API 26+).
  Future<ActionResult> enterPictureInPicture(EnterPlayerPipRequest request);

  /// Configures automatic Picture-in-Picture when leaving the app during active
  /// playback (Android 12+ / API 31+).
  Future<ActionResult> configureAutoPictureInPicture(
    ConfigurePlayerAutoPipRequest request,
  );
}
