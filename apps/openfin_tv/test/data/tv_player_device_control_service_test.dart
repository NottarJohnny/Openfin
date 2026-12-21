import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_tv/src/data/tv_player_device_control_service.dart';

void main() {
  group('TvPlayerDeviceControlServiceTest', () {
    // Context: TV shell queries Picture-in-Picture support on TvPlayerDeviceControlService.
    // Expected result: Returns a successful ObjectResult<bool> containing false and an empty isInPipModeStream.
    test('isPipSupported_returnsFalseSuccess', () async {
      final TvPlayerDeviceControlService service = TvPlayerDeviceControlService(
        wakelockToggle: ({required bool enable}) async {},
      );

      final ObjectResult<bool> result = await service.isPipSupported();

      expect(result.isSuccess, isTrue);
      expect(result.data, isFalse);
      expect(await service.isInPipModeStream.isEmpty, isTrue);
    });

    // Context: Caller requests Picture-in-Picture entry on the TV shell.
    // Expected result: Returns a validationError ActionResult with playerDeviceControlUnsupported error code and localization key.
    test('enterPictureInPicture_returnsUnsupportedFailure', () async {
      final TvPlayerDeviceControlService service = TvPlayerDeviceControlService(
        wakelockToggle: ({required bool enable}) async {},
      );

      final ActionResult result = await service.enterPictureInPicture(
        const EnterPlayerPipRequest(),
      );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.validationError);
      expect(
        result.error?.code,
        OpenfinErrorCodes.playerDeviceControlUnsupported,
      );
      expect(
        result.error?.localizationKey,
        OpenfinErrorLocalizationKeys.playerDeviceControlUnsupported,
      );
    });

    // Context: Caller invokes mobile-only brightness, volume, and auto-PiP controls on TvPlayerDeviceControlService.
    // Expected result: Returns clean no-op ActionResult.success and neutral 0.5 normalized levels without invoking mobile platform channels.
    test('setSessionBrightness_returnsNoopSuccess', () async {
      final List<bool> wakelockTransitions = <bool>[];
      final TvPlayerDeviceControlService service = TvPlayerDeviceControlService(
        wakelockToggle: ({required bool enable}) async {
          wakelockTransitions.add(enable);
        },
      );

      final ActionResult brightnessResult = await service.setSessionBrightness(
        const SetPlayerBrightnessRequest(brightness: 0.8),
      );
      final ActionResult restoreResult = await service.restoreSystemBrightness(
        const RestorePlayerBrightnessRequest(),
      );
      final ObjectResult<double> currentBrightness = await service
          .getCurrentBrightness();
      final ActionResult volumeResult = await service.setDeviceVolume(
        const SetPlayerVolumeRequest(volume: 0.7),
      );
      final ObjectResult<double> currentVolume = await service
          .getCurrentVolume();
      final ActionResult autoPipResult = await service
          .configureAutoPictureInPicture(
            const ConfigurePlayerAutoPipRequest(isEnabled: true),
          );
      final ActionResult wakelockOnResult = await service.setWakelock(
        const SetPlayerWakelockRequest(isEnabled: true),
      );
      final ActionResult wakelockOffResult = await service.setWakelock(
        const SetPlayerWakelockRequest(isEnabled: false),
      );

      expect(brightnessResult.isSuccess, isTrue);
      expect(restoreResult.isSuccess, isTrue);
      expect(currentBrightness.isSuccess, isTrue);
      expect(currentBrightness.data, 0.5);
      expect(volumeResult.isSuccess, isTrue);
      expect(currentVolume.isSuccess, isTrue);
      expect(currentVolume.data, 0.5);
      expect(autoPipResult.isSuccess, isTrue);
      expect(wakelockOnResult.isSuccess, isTrue);
      expect(wakelockOffResult.isSuccess, isTrue);
      expect(wakelockTransitions, <bool>[true, false]);
    });
  });
}
