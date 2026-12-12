import 'package:feature_player/feature_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../support/fake_jellyfin_playback_service.dart';
import '../../support/fake_openfin_player_engine.dart';
import '../../support/fake_openfin_player_engine_factory.dart';
import '../../support/fake_player_device_control_service.dart';

void main() {
  group('PlayerPageTest', () {
    const PlayerJellyfinSessionState validSession = PlayerJellyfinSessionState(
      isConfigured: true,
      serverUrl: 'https://media.example.com/jellyfin',
      userId: 'user-1',
      deviceId: 'device-1',
      accessToken: 'token-123',
    );

    const MediaPlaybackIntent defaultIntent = MediaPlaybackIntent(
      itemId: 'movie-1',
      title: 'Interstellar',
      isSeries: false,
    );

    Widget buildTestApp({
      required FakeOpenfinPlayerEngine engine,
      required FakeJellyfinPlaybackService playbackService,
      required FakePlayerDeviceControlService deviceControls,
      PlayerJellyfinSessionState session = validSession,
      Locale locale = const Locale('en'),
      Key? scopeKey,
      VoidCallback? onClose,
      VoidCallback? onOpenSettings,
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return ProviderScope(
        key: scopeKey,
        overrides: [
          playerEngineFactoryProvider.overrideWithValue(
            FakeOpenfinPlayerEngineFactory(engine),
          ),
          jellyfinPlaybackServiceProvider.overrideWithValue(playbackService),
          playerDeviceControlServiceProvider.overrideWithValue(deviceControls),
          playerJellyfinSessionProvider.overrideWithValue(session),
          playerVideoSurfaceBuilderProvider.overrideWithValue(
            (_, _, _, _) => const ColoredBox(
              key: Key('fake_video_surface'),
              color: Colors.black,
            ),
          ),
        ],
        child: MaterialApp(
          theme: darkTheme,
          locale: locale,
          localizationsDelegates:
              FeaturePlayerLocalizations.localizationsDelegates,
          supportedLocales: FeaturePlayerLocalizations.supportedLocales,
          home: SizedBox(
            width: 840,
            height: 390,
            child: PlayerPage(
              intent: defaultIntent,
              onClose: onClose ?? () {},
              onOpenSettingsIntegrations: onOpenSettings,
              manageSystemOrientation: false,
            ),
          ),
        ),
      );
    }

    // Context: PlayerPage is mounted while HUD is auto-hidden, and the user double-taps the right side twice.
    // Expected result: Accumulates +10s then +20s seek feedback without revealing the full HUD, and Control Lock blocks subsequent gestures.
    testWidgets(
      'gestures_doubleTapAccumulationAndControlLock_behaveAsExpected',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        addTearDown(deviceControls.dispose);

        await tester.pumpWidget(
          buildTestApp(
            engine: engine,
            playbackService: playbackService,
            deviceControls: deviceControls,
          ),
        );
        await tester.pump();
        await tester.pump();

        // Wait for HUD to auto-hide (5 seconds).
        await tester.pump(const Duration(seconds: 6));
        expect(find.text('Interstellar'), findsNothing);

        // Double-tap right side twice to accumulate +20s without revealing HUD.
        const Offset rightZone = Offset(680, 195);
        await tester.tapAt(rightZone);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(rightZone);
        await tester.pump();

        expect(find.text('+10s'), findsOneWidget);
        expect(find.text('Interstellar'), findsNothing);

        await tester.tapAt(rightZone);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(rightZone);
        await tester.pump();

        expect(find.text('+20s'), findsOneWidget);
        expect(find.text('Interstellar'), findsNothing);

        // Let seek feedback clear, reveal HUD via single tap (waiting past
        // kDoubleTapTimeout), then lock controls.
        await tester.pump(const Duration(milliseconds: 1200));
        await tester.tapAt(const Offset(420, 195));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Interstellar'), findsOneWidget);

        await tester.tap(find.byTooltip('Lock controls'));
        await tester.pump();
        expect(find.text('Controls locked'), findsOneWidget);

        final int seekCountBeforeLock = engine.seekRequests.length;
        await tester.tapAt(rightZone);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(rightZone);
        await tester.pump();
        expect(engine.seekRequests.length, seekCountBeforeLock);
      },
    );

    // Context: Jellyfin credentials are unconfigured, then return 401 Unauthorized, then return offline error.
    // Expected result: Renders localized unconfigured, session-expired, and offline recovery overlays cleanly in EN and FR.
    testWidgets(
      'errorRecovery_unconfiguredUnauthorizedAndOffline_rendersLocalizedRecoveryStates',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        addTearDown(deviceControls.dispose);

        // 1. Unconfigured Jellyfin server (EN)
        await tester.pumpWidget(
          buildTestApp(
            scopeKey: const ValueKey<String>('scope_unconfigured'),
            engine: engine,
            playbackService: FakeJellyfinPlaybackService(),
            deviceControls: deviceControls,
            session: const PlayerJellyfinSessionState(isConfigured: false),
            onOpenSettings: () {},
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('Jellyfin not configured'), findsOneWidget);
        expect(find.text('Open Settings'), findsOneWidget);

        // 2. Session expired 401 (FR)
        final FakeOpenfinPlayerEngine engineFr = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService unauthorizedService =
            FakeJellyfinPlaybackService(
              playbackInfoHandler: (request) async =>
                  ObjectResult<JellyfinPlaybackInfo>.failure(
                    actionType: request.actionType,
                    status: ResultStatus.unauthorized,
                    error: const OpenfinError(
                      code: OpenfinErrorCodes.jellyfinSessionExpired,
                      localizationKey:
                          OpenfinErrorLocalizationKeys.jellyfinSessionExpired,
                      technicalMessage: '401 Unauthorized',
                    ),
                  ),
            );
        await tester.pumpWidget(
          buildTestApp(
            scopeKey: const ValueKey<String>('scope_unauthorized_fr'),
            engine: engineFr,
            playbackService: unauthorizedService,
            deviceControls: deviceControls,
            locale: const Locale('fr'),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('Session Jellyfin expirée'), findsOneWidget);

        // 3. Offline network error (EN)
        final FakeOpenfinPlayerEngine engineOffline = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService offlineService =
            FakeJellyfinPlaybackService(
              playbackInfoHandler: (request) async =>
                  ObjectResult<JellyfinPlaybackInfo>.failure(
                    actionType: request.actionType,
                    status: ResultStatus.offline,
                    error: const OpenfinError(
                      code: OpenfinErrorCodes.jellyfinServerUnreachable,
                      localizationKey: OpenfinErrorLocalizationKeys
                          .jellyfinServerUnreachable,
                      technicalMessage: 'No network',
                    ),
                  ),
            );
        await tester.pumpWidget(
          buildTestApp(
            scopeKey: const ValueKey<String>('scope_offline'),
            engine: engineOffline,
            playbackService: offlineService,
            deviceControls: deviceControls,
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('Connection interrupted'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
      },
    );

    // Context: A child widget inside ModuleErrorBoundaryWidget throws during build.
    // Expected result: Isolates the failure inside the boundary fallback without crashing sibling widgets.
    testWidgets('errorBoundary_throwingHudChild_isolatesCrashWithFallback', (
      WidgetTester tester,
    ) async {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: Column(
              children: <Widget>[
                const Text('Sibling Video Surface'),
                Expanded(
                  child: ComponentVariantHostWidget(
                    slotId: ComponentSlotIds.videoPlayerHud,
                    variantId: ComponentVariantIds.playerHudLiquidGlass,
                    componentDisplayName: 'Interstellar',
                    isDefaultVariant: true,
                    fallbackTitle: 'Playback Failed',
                    fallbackMessage: 'HUD crashed',
                    retryLabel: 'Retry',
                    onError: (_, _, _) {},
                    builder: (_) => throw StateError('Simulated HUD crash'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Sibling Video Surface'), findsOneWidget);
      expect(find.text('Playback Failed'), findsOneWidget);
    });
  });
}
