import 'package:feature_player/feature_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../support/fake_openfin_player_engine.dart';
import '../../support/fake_openfin_player_engine_factory.dart';
import '../../support/fake_player_device_control_service.dart';

final class _FakeTrailerStreamResolverService
    implements TrailerStreamResolverService {
  _FakeTrailerStreamResolverService(this._handler);

  final Future<ObjectResult<ResolvedTrailerStream>> Function(
    ResolveTrailerStreamRequest request,
  )
  _handler;
  int resolveCalls = 0;

  @override
  Future<ObjectResult<ResolvedTrailerStream>> resolveTrailerStream(
    ResolveTrailerStreamRequest request,
  ) {
    resolveCalls += 1;
    return _handler(request);
  }
}

final class _FakeExternalUrlLauncherService
    implements ExternalUrlLauncherService {
  final List<String> launchedUrls = <String>[];

  @override
  Future<ActionResult> launchExternalUrl(
    LaunchExternalUrlRequest request,
  ) async {
    launchedUrls.add(request.url);
    return ActionResult.success(actionType: request.actionType);
  }
}

final class _ToggleableTrailerCapabilityNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void setEnabled(bool enabled) {
    state = enabled;
  }
}

final _toggleableTrailerCapabilityProvider =
    NotifierProvider<_ToggleableTrailerCapabilityNotifier, bool>(
      _ToggleableTrailerCapabilityNotifier.new,
    );

void main() {
  group('TrailerPlayerPageTest', () {
    Widget buildTestApp({
      required TrailerPlaybackIntent intent,
      required FakeOpenfinPlayerEngine engine,
      required FakePlayerDeviceControlService deviceControl,
      required TrailerStreamResolverService resolver,
      required ExternalUrlLauncherService launcher,
      required VoidCallback onClose,
      bool useToggleableCapability = false,
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return ProviderScope(
        overrides: [
          playerEngineFactoryProvider.overrideWithValue(
            FakeOpenfinPlayerEngineFactory(engine),
          ),
          playerDeviceControlServiceProvider.overrideWithValue(deviceControl),
          trailerStreamResolverServiceProvider.overrideWithValue(resolver),
          externalUrlLauncherServiceProvider.overrideWithValue(launcher),
          if (useToggleableCapability)
            trailerCapabilityEnabledProvider.overrideWith(
              (Ref ref) => ref.watch(_toggleableTrailerCapabilityProvider),
            ),
          playerVideoSurfaceBuilderProvider.overrideWithValue(
            (_, _, _, _) => const ColoredBox(
              key: ValueKey<String>('fake_trailer_video_surface'),
              color: Colors.black,
            ),
          ),
        ],
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates:
              FeaturePlayerLocalizations.localizationsDelegates,
          supportedLocales: FeaturePlayerLocalizations.supportedLocales,
          home: TrailerPlayerPage(
            intent: intent,
            onClose: onClose,
            manageSystemOrientation: false,
          ),
        ),
      );
    }

    // Context: Remote YouTube trailer fails stream extraction with trailerStreamRestricted.
    // Expected result: Renders error recovery card with Retry, Open Externally, and Close actions; each invokes its expected handler.
    testWidgets('errorRecovery_youtubeError_showsRetryOpenExternallyAndClose', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakePlayerDeviceControlService deviceControl =
          FakePlayerDeviceControlService();
      addTearDown(deviceControl.dispose);
      final _FakeExternalUrlLauncherService launcher =
          _FakeExternalUrlLauncherService();
      final _FakeTrailerStreamResolverService resolver =
          _FakeTrailerStreamResolverService(
            (ResolveTrailerStreamRequest request) async =>
                ObjectResult<ResolvedTrailerStream>.failure(
                  actionType: request.actionType,
                  error: const OpenfinError(
                    code: OpenfinErrorCodes.trailerStreamRestricted,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.trailerStreamRestricted,
                    technicalMessage: 'Restricted',
                  ),
                ),
          );
      int closeCalls = 0;

      final TrailerPlaybackIntent intent = TrailerPlaybackIntent(
        mediaTitle: 'Dune: Part Two',
        trailer: MediaTrailerSource(
          id: 'yt-1',
          origin: MediaTrailerOrigin.youtube,
          kind: MediaTrailerKind.trailer,
          name: 'Official Trailer',
          youtubeVideoKey: 'yt-1',
          externalLaunchUrl: 'https://www.youtube.com/watch?v=yt-1',
        ),
      );

      await tester.pumpWidget(
        buildTestApp(
          intent: intent,
          engine: engine,
          deviceControl: deviceControl,
          resolver: resolver,
          launcher: launcher,
          onClose: () => closeCalls += 1,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey<String>('trailer_player_error_recovery_card'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('trailer_error_retry_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('trailer_error_open_externally_button'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('trailer_error_close_button')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(
          const ValueKey<String>('trailer_error_open_externally_button'),
        ),
      );
      await tester.pump();
      expect(
        launcher.launchedUrls,
        equals(<String>['https://www.youtube.com/watch?v=yt-1']),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('trailer_error_retry_button')),
      );
      await tester.pumpAndSettle();
      expect(resolver.resolveCalls, equals(2));

      await tester.tap(
        find.byKey(const ValueKey<String>('trailer_error_close_button')),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(engine.disposeCount, greaterThanOrEqualTo(1));
      expect(closeCalls, equals(1));
    });

    // Context: Server-hosted Jellyfin Local Trailer fails to resolve/play.
    // Expected result: Renders Retry and Close actions, and omits the Open Externally button.
    testWidgets('errorRecovery_jellyfinLocalError_omitsOpenExternallyButton', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakePlayerDeviceControlService deviceControl =
          FakePlayerDeviceControlService();
      addTearDown(deviceControl.dispose);
      final _FakeExternalUrlLauncherService launcher =
          _FakeExternalUrlLauncherService();
      final _FakeTrailerStreamResolverService resolver =
          _FakeTrailerStreamResolverService(
            (ResolveTrailerStreamRequest request) async =>
                ObjectResult<ResolvedTrailerStream>.failure(
                  actionType: request.actionType,
                  error: const OpenfinError(
                    code: OpenfinErrorCodes.trailerStreamResolutionFailed,
                    localizationKey: OpenfinErrorLocalizationKeys
                        .trailerStreamResolutionFailed,
                    technicalMessage: 'Local stream missing',
                  ),
                ),
          );

      final TrailerPlaybackIntent intent = TrailerPlaybackIntent(
        mediaTitle: 'Blade Runner 2049',
        trailer: MediaTrailerSource(
          id: 'local-1',
          origin: MediaTrailerOrigin.jellyfinLocal,
          kind: MediaTrailerKind.trailer,
          name: 'Local Trailer',
          directStreamUrl:
              'https://jellyfin.example.com/Videos/local-1/stream?Static=true',
        ),
      );

      await tester.pumpWidget(
        buildTestApp(
          intent: intent,
          engine: engine,
          deviceControl: deviceControl,
          resolver: resolver,
          launcher: launcher,
          onClose: () {},
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('trailer_error_retry_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('trailer_error_close_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('trailer_error_open_externally_button'),
        ),
        findsNothing,
      );
    });

    // Context: Fullscreen TrailerPlayerPage is playing and capability.detail.trailers is toggled OFF live.
    // Expected result: Automatically cleans up playback session and invokes onClose.
    testWidgets('capabilityFlag_toggledOffLive_autoClosesTrailerPlayer', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakePlayerDeviceControlService deviceControl =
          FakePlayerDeviceControlService();
      addTearDown(deviceControl.dispose);
      final _FakeExternalUrlLauncherService launcher =
          _FakeExternalUrlLauncherService();
      final _FakeTrailerStreamResolverService resolver =
          _FakeTrailerStreamResolverService(
            (ResolveTrailerStreamRequest request) async =>
                ObjectResult<ResolvedTrailerStream>.success(
                  actionType: request.actionType,
                  data: ResolvedTrailerStream(
                    videoStreamUrl: 'https://yt.example.com/720p.mp4',
                    origin: MediaTrailerOrigin.youtube,
                    externalLaunchUrl: 'https://www.youtube.com/watch?v=yt-2',
                  ),
                ),
          );
      int closeCalls = 0;

      final TrailerPlaybackIntent intent = TrailerPlaybackIntent(
        mediaTitle: 'Arrival',
        trailer: MediaTrailerSource(
          id: 'yt-2',
          origin: MediaTrailerOrigin.youtube,
          kind: MediaTrailerKind.trailer,
          name: 'Trailer',
          youtubeVideoKey: 'yt-2',
          externalLaunchUrl: 'https://www.youtube.com/watch?v=yt-2',
        ),
      );

      await tester.pumpWidget(
        buildTestApp(
          intent: intent,
          engine: engine,
          deviceControl: deviceControl,
          resolver: resolver,
          launcher: launcher,
          onClose: () => closeCalls += 1,
          useToggleableCapability: true,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(closeCalls, equals(0));

      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(TrailerPlayerPage)),
      );
      container
          .read(_toggleableTrailerCapabilityProvider.notifier)
          .setEnabled(false);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      expect(engine.disposeCount, greaterThanOrEqualTo(1));
      expect(closeCalls, equals(1));
    });
  });
}
