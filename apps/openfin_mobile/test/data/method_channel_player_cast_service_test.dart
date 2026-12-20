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

    // Context: loadMedia receives cleartext http:// media, subtitle, and artwork URLs matching Openfin's active session-scoped LAN Cast relay validator.
    // Expected result: Dispatches the loadMedia call to the native channel with all rewritten LAN relay URLs intact.
    test(
      'loadMedia_authorizedActiveLanRelayUrl_dispatchesToNativeChannel',
      () async {
        const String activeToken =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        const String activeRelayBaseUrl =
            'http://192.168.1.42:54321/c/$activeToken';
        final List<MethodCall> recordedCalls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(testMethodChannel, (
              MethodCall call,
            ) async {
              recordedCalls.add(call);
              return null;
            });

        final MethodChannelPlayerCastService service =
            MethodChannelPlayerCastService(
              methodChannel: testMethodChannel,
              eventChannel: testEventChannel,
              isAuthorizedLanRelayUrl: (String candidateUrl) =>
                  OpenfinServerUrlValidator.isVerifiedLanCastRelayUrl(
                    candidateUrl,
                    expectedRelayBaseUrl: activeRelayBaseUrl,
                  ),
            );
        addTearDown(
          () => service.disposeService(const CastPlaybackCommandRequest()),
        );

        final ActionResult result = await service.loadMedia(
          const LoadCastMediaRequest(
            mediaUrl: '$activeRelayBaseUrl/Videos/item1/stream.mp4?Static=true',
            contentType: 'video/mp4',
            title: 'Dune',
            artworkUrl: '$activeRelayBaseUrl/Items/item1/Images/Backdrop/0',
            subtitleTracks: <CastSubtitleTrackDescriptor>[
              CastSubtitleTrackDescriptor(
                trackId: 1,
                streamIndex: 3,
                url: '$activeRelayBaseUrl/Videos/item1/Subtitles/3/Stream.vtt',
                title: 'English',
                languageCode: 'eng',
              ),
            ],
            activeSubtitleTrackId: 1,
          ),
        );

        expect(result.isSuccess, isTrue);
        final MethodCall loadCall = recordedCalls.firstWhere(
          (MethodCall call) => call.method == 'loadMedia',
        );
        final Map<Object?, Object?> args =
            loadCall.arguments as Map<Object?, Object?>;
        expect(
          args['mediaUrl'],
          '$activeRelayBaseUrl/Videos/item1/stream.mp4?Static=true',
        );
        expect(
          args['artworkUrl'],
          '$activeRelayBaseUrl/Items/item1/Images/Backdrop/0',
        );
      },
    );

    // Context: loadMedia receives an arbitrary private LAN http:// URL (not matching the active LAN relay token/port).
    // Expected result: Rejects with OpenfinErrorCodes.insecureHttpUrlRejected without invoking the native channel.
    test(
      'loadMedia_unauthorizedPrivateLanHttpUrl_returnsInsecureHttpUrlRejected',
      () async {
        const String activeToken =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        const String activeRelayBaseUrl =
            'http://192.168.1.42:54321/c/$activeToken';
        bool nativeCalled = false;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(testMethodChannel, (
              MethodCall call,
            ) async {
              if (call.method == 'loadMedia') {
                nativeCalled = true;
              }
              return null;
            });

        final MethodChannelPlayerCastService service =
            MethodChannelPlayerCastService(
              methodChannel: testMethodChannel,
              eventChannel: testEventChannel,
              isAuthorizedLanRelayUrl: (String candidateUrl) =>
                  OpenfinServerUrlValidator.isVerifiedLanCastRelayUrl(
                    candidateUrl,
                    expectedRelayBaseUrl: activeRelayBaseUrl,
                  ),
            );
        addTearDown(
          () => service.disposeService(const CastPlaybackCommandRequest()),
        );

        final ActionResult result = await service.loadMedia(
          const LoadCastMediaRequest(
            mediaUrl: 'http://192.168.1.50:8096/Videos/item1/stream.mp4',
            contentType: 'video/mp4',
            title: 'Dune',
          ),
        );

        expect(nativeCalled, isFalse);
        expect(result.isFailure, isTrue);
        expect(result.status, ResultStatus.validationError);
        expect(result.error?.code, OpenfinErrorCodes.insecureHttpUrlRejected);
      },
    );

    // Context: loadMedia has a valid HTTPS mediaUrl, but carries an unauthorized cleartext http:// subtitle or artwork URL.
    // Expected result: Rejects both cases with OpenfinErrorCodes.insecureHttpUrlRejected without calling native loadMedia.
    test(
      'loadMedia_unauthorizedHttpSubtitleOrArtworkUrl_returnsInsecureHttpUrlRejected',
      () async {
        bool nativeCalled = false;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(testMethodChannel, (
              MethodCall call,
            ) async {
              if (call.method == 'loadMedia') {
                nativeCalled = true;
              }
              return null;
            });

        final MethodChannelPlayerCastService service =
            MethodChannelPlayerCastService(
              methodChannel: testMethodChannel,
              eventChannel: testEventChannel,
              isAuthorizedLanRelayUrl: (_) => false,
            );
        addTearDown(
          () => service.disposeService(const CastPlaybackCommandRequest()),
        );

        final ActionResult badSubtitleResult = await service.loadMedia(
          const LoadCastMediaRequest(
            mediaUrl: 'https://media.example.com/Videos/item1/stream.mp4',
            contentType: 'video/mp4',
            title: 'Dune',
            subtitleTracks: <CastSubtitleTrackDescriptor>[
              CastSubtitleTrackDescriptor(
                trackId: 1,
                streamIndex: 3,
                url:
                    'http://192.168.1.50:8096/Videos/item1/Subtitles/3/Stream.vtt',
                title: 'English',
                languageCode: 'eng',
              ),
            ],
          ),
        );
        expect(nativeCalled, isFalse);
        expect(badSubtitleResult.isFailure, isTrue);
        expect(
          badSubtitleResult.error?.code,
          OpenfinErrorCodes.insecureHttpUrlRejected,
        );

        final ActionResult badArtworkResult = await service.loadMedia(
          const LoadCastMediaRequest(
            mediaUrl: 'https://media.example.com/Videos/item1/stream.mp4',
            contentType: 'video/mp4',
            title: 'Dune',
            artworkUrl: 'http://192.168.1.50:8096/Items/item1/Images/Backdrop',
          ),
        );
        expect(nativeCalled, isFalse);
        expect(badArtworkResult.isFailure, isTrue);
        expect(
          badArtworkResult.error?.code,
          OpenfinErrorCodes.insecureHttpUrlRejected,
        );
      },
    );

    // Context: Native Cast EventChannel emits a sessionState payload containing connectedDevice.ipAddress for Hybrid IP Pinning.
    // Expected result: Populates CastDeviceDescriptor.ipAddress with the normalized IPv4 address on sessionStateStream.
    test(
      'sessionStateEvent_withIpAddress_populatesConnectedDeviceIpAddress',
      () async {
        MockStreamHandlerEventSink? capturedSink;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              testMethodChannel,
              (MethodCall call) async => null,
            );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockStreamHandler(
              testEventChannel,
              MockStreamHandler.inline(
                onListen:
                    (Object? arguments, MockStreamHandlerEventSink events) {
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

        final Future<CastSessionState> nextStateFuture =
            service.sessionStateStream.first;

        capturedSink?.success(<String, Object?>{
          'type': 'sessionState',
          'connectionState': 'connected',
          'playbackStatus': 'playing',
          'positionMs': 12000,
          'durationMs': 3600000,
          'volume': 0.8,
          'isMuted': false,
          'connectedDevice': <String, Object?>{
            'id': 'cast-living-room',
            'name': 'Living Room TV',
            'protocol': 'googleCast',
            'modelName': 'Chromecast Ultra',
            'ipAddress': '192.168.1.88',
          },
        });

        final CastSessionState emittedState = await nextStateFuture;
        expect(emittedState.isConnected, isTrue);
        expect(emittedState.connectedDevice?.ipAddress, '192.168.1.88');
        expect(
          service.currentSessionState.connectedDevice?.ipAddress,
          '192.168.1.88',
        );
      },
    );
  });
}
