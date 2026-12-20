import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_mobile/src/data/method_channel_player_cast_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MethodChannelPlayerCastServiceTest', () {
    const MethodChannel testMethodChannel = MethodChannel(
      'com.openfin.openfin_mobile/test_cast',
    );
    const EventChannel testEventChannel = EventChannel(
      'com.openfin.openfin_mobile/test_cast_events',
    );

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testMethodChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(testEventChannel, null);
    });

    // Context: startDiscovery is called and the native EventChannel emits a devices event containing Chromecast and AirPlay receivers.
    // Expected result: Invokes startDiscovery on the MethodChannel and maps the emitted platform payload onto discoveredDevicesStream and currentDiscoveredDevices.
    test('startDiscovery_invokesNativeChannelAndMapsDeviceEvents', () async {
      final List<MethodCall> recordedCalls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testMethodChannel, (MethodCall call) async {
            recordedCalls.add(call);
            return null;
          });

      MockStreamHandlerEventSink? capturedSink;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            testEventChannel,
            MockStreamHandler.inline(
              onListen: (Object? arguments, MockStreamHandlerEventSink events) {
                capturedSink = events;
              },
              onCancel: (Object? arguments) {
                capturedSink = null;
              },
            ),
          );

      final MethodChannelPlayerCastService service =
          MethodChannelPlayerCastService(
            methodChannel: testMethodChannel,
            eventChannel: testEventChannel,
          );
      addTearDown(
        () => service.disposeService(const CastPlaybackCommandRequest()),
      );

      final Future<List<CastDeviceDescriptor>> devicesFuture =
          service.discoveredDevicesStream.first;

      final ActionResult discoveryResult = await service.startDiscovery(
        const StartCastDiscoveryRequest(),
      );

      expect(discoveryResult.isSuccess, isTrue);
      expect(
        recordedCalls.any((MethodCall call) => call.method == 'startDiscovery'),
        isTrue,
      );

      capturedSink?.success(<String, Object?>{
        'type': 'devices',
        'devices': <Object?>[
          <String, Object?>{
            'id': 'cast-living-room',
            'name': 'Living Room TV',
            'protocol': 'googleCast',
            'modelName': 'Chromecast',
          },
          <String, Object?>{
            'id': 'airplay-bedroom',
            'name': 'Bedroom Apple TV',
            'protocol': 'airPlay',
            'modelName': 'Apple TV 4K',
          },
        ],
      });

      final List<CastDeviceDescriptor> emittedDevices = await devicesFuture;
      expect(emittedDevices, hasLength(2));
      expect(emittedDevices[0].id, 'cast-living-room');
      expect(emittedDevices[0].name, 'Living Room TV');
      expect(emittedDevices[0].protocol, CastProtocolType.googleCast);
      expect(emittedDevices[1].id, 'airplay-bedroom');
      expect(emittedDevices[1].protocol, CastProtocolType.airPlay);
      expect(service.currentDiscoveredDevices, equals(emittedDevices));
    });

    // Context: Native connectDevice throws a PlatformException with code PERMISSION_DENIED.
    // Expected result: Returns a failed ActionResult mapped to OpenfinErrorCodes.playerCastPermissionDenied.
    test(
      'connectDevice_permissionDeniedPlatformException_returnsPermissionDeniedError',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(testMethodChannel, (
              MethodCall call,
            ) async {
              if (call.method == 'connectDevice') {
                throw PlatformException(
                  code: 'PERMISSION_DENIED',
                  message: 'Local Network permission denied.',
                );
              }
              return null;
            });

        final MethodChannelPlayerCastService service =
            MethodChannelPlayerCastService(
              methodChannel: testMethodChannel,
              eventChannel: testEventChannel,
            );
        addTearDown(
          () => service.disposeService(const CastPlaybackCommandRequest()),
        );

        final ActionResult result = await service.connectDevice(
          const ConnectCastDeviceRequest(deviceId: 'cast-1'),
        );

        expect(result.isFailure, isTrue);
        expect(
          result.error?.code,
          OpenfinErrorCodes.playerCastPermissionDenied,
        );
        expect(
          result.error?.localizationKey,
          OpenfinErrorLocalizationKeys.playerCastPermissionDenied,
        );
      },
    );

    // Context: loadMedia is invoked with a cleartext http:// stream URL.
    // Expected result: Rejects the request locally with ResultStatus.validationError and OpenfinErrorCodes.insecureHttpUrlRejected without calling the native channel.
    test('loadMedia_nonHttpsUrl_returnsValidationError', () async {
      bool nativeCalled = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testMethodChannel, (MethodCall call) async {
            if (call.method == 'loadMedia') {
              nativeCalled = true;
            }
            return null;
          });

      final MethodChannelPlayerCastService service =
          MethodChannelPlayerCastService(
            methodChannel: testMethodChannel,
            eventChannel: testEventChannel,
          );
      addTearDown(
        () => service.disposeService(const CastPlaybackCommandRequest()),
      );

      final ActionResult result = await service.loadMedia(
        const LoadCastMediaRequest(
          mediaUrl: 'http://insecure.example.com/videos/movie-1/stream.mp4',
          contentType: 'video/mp4',
          title: 'Dune',
        ),
      );

      expect(nativeCalled, isFalse);
      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.validationError);
      expect(result.error?.code, OpenfinErrorCodes.insecureHttpUrlRejected);
    });

    // Context: MethodChannelPlayerCastService is instantiated without subscribing to any Cast stream or calling any Cast method.
    // Expected result: Defers attaching EventChannel.receiveBroadcastStream() (0 onListen calls at construction) until a listener subscribes or startDiscovery is invoked.
    test(
      'constructor_beforeFirstCastInteraction_defersEventChannelAttachmentLazily',
      () async {
        int onListenCount = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              testMethodChannel,
              (MethodCall call) async => null,
            );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockStreamHandler(
              testEventChannel,
              MockStreamHandler.inline(
                onListen: (_, _) {
                  onListenCount += 1;
                },
                onCancel: (_) {},
              ),
            );

        final MethodChannelPlayerCastService service =
            MethodChannelPlayerCastService(
              methodChannel: testMethodChannel,
              eventChannel: testEventChannel,
            );
        addTearDown(
          () => service.disposeService(const CastPlaybackCommandRequest()),
        );

        expect(onListenCount, 0);

        final subscription = service.sessionStateStream.listen((_) {});
        addTearDown(subscription.cancel);
        expect(onListenCount, 1);
      },
    );
  });
}
