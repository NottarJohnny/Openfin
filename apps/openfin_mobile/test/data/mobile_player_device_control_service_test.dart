import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_mobile/src/data/mobile_player_device_control_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MobilePlayerDeviceControlServiceTest', () {
    const MethodChannel pipChannel = MethodChannel(
      'com.openfin.openfin_mobile/pip',
    );
    const MethodChannel volumeChannel = MethodChannel(
      'com.openfin.openfin_mobile/volume',
    );

    final List<MethodCall> recordedPipCalls = <MethodCall>[];
    final List<MethodCall> recordedVolumeCalls = <MethodCall>[];

    setUp(() {
      recordedPipCalls.clear();
      recordedVolumeCalls.clear();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pipChannel, (MethodCall call) async {
            recordedPipCalls.add(call);
            return switch (call.method) {
              'isPipSupported' => true,
              'enterPip' => true,
              'configureAutoPip' => true,
              _ => null,
            };
          });

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(volumeChannel, (MethodCall call) async {
            recordedVolumeCalls.add(call);
            return switch (call.method) {
              'getVolume' => 0.75,
              'setVolume' => true,
              _ => null,
            };
          });
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pipChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(volumeChannel, null);
    });

    // Context: Service runs on Android with native PiP MethodChannel bridged.
    // Expected result: isPipSupported, enterPictureInPicture, and
    // configureAutoPictureInPicture invoke the expected channel methods and
    // forward incoming onPipModeChanged callbacks to isInPipModeStream.
    test(
      'pipOperations_onAndroid_invokesMethodChannelAndStreamsModeChanges',
      () async {
        final MobilePlayerDeviceControlService service =
            MobilePlayerDeviceControlService();
        final List<bool> pipEvents = <bool>[];
        final StreamSubscription<bool> subscription = service.isInPipModeStream
            .listen(pipEvents.add);
        addTearDown(subscription.cancel);

        final ObjectResult<bool> supportedResult = await service
            .isPipSupported();
        expect(supportedResult.isSuccess, isTrue);
        expect(supportedResult.data, isTrue);

        final ActionResult autoResult = await service
            .configureAutoPictureInPicture(
              const ConfigurePlayerAutoPipRequest(isEnabled: true),
            );
        expect(autoResult.isSuccess, isTrue);

        final ActionResult enterResult = await service.enterPictureInPicture(
          const EnterPlayerPipRequest(),
        );
        expect(enterResult.isSuccess, isTrue);

        expect(
          recordedPipCalls.map((MethodCall call) => call.method).toList(),
          <String>['isPipSupported', 'configureAutoPip', 'enterPip'],
        );

        final ByteData encodedCall = const StandardMethodCodec()
            .encodeMethodCall(const MethodCall('onPipModeChanged', true));
        await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(pipChannel.name, encodedCall, (_) {});

        expect(pipEvents, <bool>[true]);
      },
    );

    // Context: Service reads and updates device media volume on Android.
    // Expected result: Invokes getVolume/setVolume on the native volume
    // MethodChannel and clamps out-of-range volume requests into 0.0..1.0.
    test(
      'volumeOperations_onAndroid_invokesVolumeChannelAndClampsValue',
      () async {
        final MobilePlayerDeviceControlService service =
            MobilePlayerDeviceControlService();

        final ObjectResult<double> readResult = await service
            .getCurrentVolume();
        expect(readResult.isSuccess, isTrue);
        expect(readResult.data, 0.75);

        final ActionResult writeResult = await service.setDeviceVolume(
          const SetPlayerVolumeRequest(volume: 1.5),
        );
        expect(writeResult.isSuccess, isTrue);
        expect(recordedVolumeCalls.last.method, 'setVolume');
        expect(recordedVolumeCalls.last.arguments, <String, Object>{
          'volume': 1.0,
        });
      },
    );
  });
}
