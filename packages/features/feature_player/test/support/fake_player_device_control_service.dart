import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [PlayerDeviceControlService] for unit and widget
/// tests simulating wakelock, brightness, volume, and Picture-in-Picture.
final class FakePlayerDeviceControlService
    implements PlayerDeviceControlService {
  /// Creates a [FakePlayerDeviceControlService].
  FakePlayerDeviceControlService({
    this.pipSupported = true,
    this.currentBrightness = 0.5,
    this.currentVolume = 0.5,
  });

  final StreamController<bool> _pipController =
      StreamController<bool>.broadcast();

  /// Whether [isPipSupported] returns `true`.
  bool pipSupported;

  /// Current simulated normalized brightness.
  double currentBrightness;

  /// Current simulated normalized volume.
  double currentVolume;

  /// Chronological log of wakelock toggle states.
  final List<bool> wakelockStates = <bool>[];

  /// Chronological log of auto-PiP toggle states.
  final List<bool> autoPipStates = <bool>[];

  /// Number of times [restoreSystemBrightness] was called.
  int restoreBrightnessCount = 0;

  /// Number of times [enterPictureInPicture] was called.
  int enterPipCount = 0;

  /// Emits a simulated OS PiP mode transition.
  void emitPipMode(bool isInPip) {
    if (!_pipController.isClosed) {
      _pipController.add(isInPip);
    }
  }

  /// Closes the internal stream controller.
  Future<void> dispose() async {
    if (!_pipController.isClosed) {
      await _pipController.close();
    }
  }

  @override
  Stream<bool> get isInPipModeStream => _pipController.stream;

  @override
  Future<ObjectResult<bool>> isPipSupported() async {
    return ObjectResult<bool>.success(
      actionType: ResultActionType.fetch,
      data: pipSupported,
    );
  }

  @override
  Future<ActionResult> setWakelock(SetPlayerWakelockRequest request) async {
    wakelockStates.add(request.isEnabled);
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ObjectResult<double>> getCurrentBrightness() async {
    return ObjectResult<double>.success(
      actionType: ResultActionType.fetch,
      data: currentBrightness,
    );
  }

  @override
  Future<ActionResult> setSessionBrightness(
    SetPlayerBrightnessRequest request,
  ) async {
    currentBrightness = request.brightness;
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> restoreSystemBrightness(
    RestorePlayerBrightnessRequest request,
  ) async {
    restoreBrightnessCount += 1;
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ObjectResult<double>> getCurrentVolume() async {
    return ObjectResult<double>.success(
      actionType: ResultActionType.fetch,
      data: currentVolume,
    );
  }

  @override
  Future<ActionResult> setDeviceVolume(SetPlayerVolumeRequest request) async {
    currentVolume = request.volume;
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> enterPictureInPicture(
    EnterPlayerPipRequest request,
  ) async {
    enterPipCount += 1;
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> configureAutoPictureInPicture(
    ConfigurePlayerAutoPipRequest request,
  ) async {
    autoPipStates.add(request.isEnabled);
    return ActionResult.success(actionType: request.actionType);
  }
}
