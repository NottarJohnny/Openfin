import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_mobile/src/data/method_channel_vpn_cast_foreground_keeper_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MethodChannelVpnCastForegroundKeeperServiceTest', () {
    const MethodChannel testMethodChannel = MethodChannel(
      'com.openfin.openfin_mobile/test_vpn_cast_foreground',
    );
    const EventChannel testEventChannel = EventChannel(
      'com.openfin.openfin_mobile/test_vpn_cast_foreground_events',
    );

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(testMethodChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(testEventChannel, null);
    });

    // Context: startForegroundRelay is invoked for an active VPN Cast session, and Android later emits a "disconnectRequested" event from the persistent notification action.
    // Expected result: Invokes startForegroundRelay on the MethodChannel with deviceName/mediaTitle, attaches the EventChannel, emits on notificationDisconnectRequests, and detaches on stopForegroundRelay.
    test(
      'startForegroundRelay_invokesNativeChannelAndStreamsNotificationDisconnect',
      () async {
        final List<MethodCall> recordedCalls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(testMethodChannel, (
              MethodCall call,
            ) async {
              recordedCalls.add(call);
              return null;
            });

        MockStreamHandlerEventSink? capturedSink;
        int onListenCount = 0;
        int onCancelCount = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockStreamHandler(
              testEventChannel,
              MockStreamHandler.inline(
                onListen:
                    (Object? arguments, MockStreamHandlerEventSink events) {
                      onListenCount += 1;
                      capturedSink = events;
                    },
                onCancel: (Object? arguments) {
                  onCancelCount += 1;
                  capturedSink = null;
                },
              ),
            );

        final MethodChannelVpnCastForegroundKeeperService service =
            MethodChannelVpnCastForegroundKeeperService(
              methodChannel: testMethodChannel,
              eventChannel: testEventChannel,
            );
        addTearDown(
          () => service.disposeService(const StopVpnCastForegroundRequest()),
        );

        final Completer<void> disconnectCompleter = Completer<void>();
        final StreamSubscription<void> sub = service
            .notificationDisconnectRequests
            .listen((_) {
              if (!disconnectCompleter.isCompleted) {
                disconnectCompleter.complete();
              }
            });
        addTearDown(sub.cancel);

        final ActionResult startResult = await service.startForegroundRelay(
          const StartVpnCastForegroundRequest(
            deviceName: 'Living Room TV',
            mediaTitle: 'Dune',
          ),
        );

        expect(startResult.isSuccess, isTrue);
        expect(onListenCount, 1);
        expect(recordedCalls, hasLength(1));
        expect(recordedCalls.first.method, 'startForegroundRelay');
        final Map<Object?, Object?> args =
            recordedCalls.first.arguments as Map<Object?, Object?>;
        expect(args['deviceName'], 'Living Room TV');
        expect(args['mediaTitle'], 'Dune');

        capturedSink?.success('disconnectRequested');
        await disconnectCompleter.future.timeout(const Duration(seconds: 2));

        final ActionResult stopResult = await service.stopForegroundRelay(
          const StopVpnCastForegroundRequest(reason: 'cast_disconnected'),
        );
        expect(stopResult.isSuccess, isTrue);
        expect(onCancelCount, 1);
        expect(recordedCalls.last.method, 'stopForegroundRelay');
      },
    );

    // Context: MethodChannelVpnCastForegroundKeeperService is instantiated during cold startup without starting VPN Cast relaying.
    // Expected result: Keeps zero active EventChannel listeners (onListenCount == 0) until startForegroundRelay is called.
    test(
      'constructor_beforeStart_defersEventChannelAttachmentLazily',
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

        final MethodChannelVpnCastForegroundKeeperService service =
            MethodChannelVpnCastForegroundKeeperService(
              methodChannel: testMethodChannel,
              eventChannel: testEventChannel,
            );
        addTearDown(
          () => service.disposeService(const StopVpnCastForegroundRequest()),
        );

        final StreamSubscription<void> sub = service
            .notificationDisconnectRequests
            .listen((_) {});
        addTearDown(sub.cancel);

        expect(onListenCount, 0);

        await service.startForegroundRelay(
          const StartVpnCastForegroundRequest(deviceName: 'Living Room TV'),
        );
        expect(onListenCount, 1);
      },
    );
  });
}
