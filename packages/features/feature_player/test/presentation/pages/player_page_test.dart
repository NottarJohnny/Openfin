import 'package:feature_player/feature_player.dart';
import 'package:feature_player/src/presentation/widgets/player_loading_overlay_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../support/fake_jellyfin_playback_service.dart';
import '../../support/fake_openfin_player_engine.dart';
import '../../support/fake_openfin_player_engine_factory.dart';
import '../../support/fake_player_cast_service.dart';
import '../../support/fake_player_device_control_service.dart';
import '../../support/fake_vpn_cast_foreground_keeper_service.dart';
import '../../support/fake_vpn_cast_relay_service.dart';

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
      FakePlayerCastService? castService,
      MediaPlaybackIntent intent = defaultIntent,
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
          if (castService != null)
            playerCastServiceProvider.overrideWithValue(castService),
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
              intent: intent,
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

    // Context: PlayerPage launches a movie and then a TV episode while the
    // engine defers first-frame rendering (autoRenderFirstFrame=false).
    // Expected result: Displays PlayerLoadingOverlayWidget with backdrop layer
    // enabled until hasRenderedFirstFrame becomes true, then fades out cleanly
    // and unmounts the loading overlay.
    testWidgets(
      'launchBackdrop_movieAndEpisodeLaunch_displaysBackdropUntilFirstFrameThenFadesOut',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine movieEngine = FakeOpenfinPlayerEngine(
          autoRenderFirstFrame: false,
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        addTearDown(deviceControls.dispose);

        await tester.pumpWidget(
          buildTestApp(
            scopeKey: const ValueKey<String>('scope_movie_backdrop'),
            engine: movieEngine,
            playbackService: FakeJellyfinPlaybackService(),
            deviceControls: deviceControls,
            intent: const MediaPlaybackIntent(
              itemId: 'movie-99',
              title: 'Interstellar',
              isSeries: false,
              backdropUrl:
                  'https://media.example.com/jellyfin/Items/movie-99/Images/Backdrop/0',
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        await tester.pump();

        expect(movieEngine.openMediaRequests, hasLength(1));
        expect(find.byType(PlayerLoadingOverlayWidget), findsOneWidget);
        final PlayerLoadingOverlayWidget movieOverlay = tester
            .widget<PlayerLoadingOverlayWidget>(
              find.byType(PlayerLoadingOverlayWidget),
            );
        expect(movieOverlay.showBackdropLayer, isTrue);
        expect(
          movieOverlay.backdropUrls.first,
          'https://media.example.com/jellyfin/Items/movie-99/Images/Backdrop/0',
        );
        expect(find.byType(MediaBackdropImageWidget), findsOneWidget);

        // Emit first frame -> fades out over OpenfinMotion.standard and unmounts.
        movieEngine.emitState(
          movieEngine.currentState.copyWith(hasRenderedFirstFrame: true),
        );
        await tester.pump();
        await tester.pump(OpenfinMotion.standard);
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(PlayerLoadingOverlayWidget), findsNothing);

        // Verify TV Episode launch displays parent series backdrop candidates.
        final FakeOpenfinPlayerEngine episodeEngine = FakeOpenfinPlayerEngine(
          autoRenderFirstFrame: false,
        );
        await tester.pumpWidget(
          buildTestApp(
            scopeKey: const ValueKey<String>('scope_episode_backdrop'),
            engine: episodeEngine,
            playbackService: FakeJellyfinPlaybackService(),
            deviceControls: deviceControls,
            intent: const MediaPlaybackIntent(
              itemId: 'series-42',
              episodeId: 'ep-101',
              title: 'Severance',
              isSeries: true,
              seasonNumber: 1,
              episodeNumber: 1,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        await tester.pump();

        expect(episodeEngine.openMediaRequests, hasLength(1));
        final PlayerLoadingOverlayWidget episodeOverlay = tester
            .widget<PlayerLoadingOverlayWidget>(
              find.byType(PlayerLoadingOverlayWidget),
            );
        expect(episodeOverlay.showBackdropLayer, isTrue);
        expect(
          episodeOverlay.backdropUrls.first,
          contains('/Items/series-42/Images/Backdrop/0'),
        );
        expect(find.text('S01E01 — Severance'), findsOneWidget);

        episodeEngine.emitState(
          episodeEngine.currentState.copyWith(hasRenderedFirstFrame: true),
        );
        await tester.pump();
        await tester.pump(OpenfinMotion.standard);
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(PlayerLoadingOverlayWidget), findsNothing);
      },
    );

    // Context: User taps the top-left Back button while the launch backdrop
    // overlay is still visible awaiting the first video frame.
    // Expected result: Cleanly closes the player session and invokes onClose.
    testWidgets(
      'launchBackdrop_earlyExitWhileLoading_tappingBackClosesSessionCleanly',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine(
          autoRenderFirstFrame: false,
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        addTearDown(deviceControls.dispose);
        bool didClose = false;

        await tester.pumpWidget(
          buildTestApp(
            engine: engine,
            playbackService: FakeJellyfinPlaybackService(),
            deviceControls: deviceControls,
            onClose: () {
              didClose = true;
            },
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byType(PlayerLoadingOverlayWidget), findsOneWidget);
        await tester.tap(find.byTooltip('Close player'));
        await tester.pump();
        await tester.pump();

        expect(didClose, isTrue);
        expect(engine.stopCount, greaterThanOrEqualTo(1));
      },
    );

    // Context: Stream negotiation fails with a fatal offline error while
    // launching playback.
    // Expected result: PlayerErrorRecoveryWidget is displayed and the launch
    // backdrop overlay yields cleanly without getting stuck over it.
    testWidgets(
      'launchBackdrop_fatalErrorState_yieldsToErrorRecoveryWithoutStuckBackdrop',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine(
          autoRenderFirstFrame: false,
        );
        final FakeJellyfinPlaybackService
        offlineService = FakeJellyfinPlaybackService(
          playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async =>
              ObjectResult<JellyfinPlaybackInfo>.failure(
                actionType: request.actionType,
                status: ResultStatus.offline,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.jellyfinServerUnreachable,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                  technicalMessage: 'Offline',
                ),
              ),
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        addTearDown(deviceControls.dispose);

        await tester.pumpWidget(
          buildTestApp(
            engine: engine,
            playbackService: offlineService,
            deviceControls: deviceControls,
          ),
        );
        await tester.pump();
        await tester.pump();
        await tester.pump(OpenfinMotion.standard);
        await tester.pump();

        expect(find.text('Connection interrupted'), findsOneWidget);
        expect(find.byType(PlayerLoadingOverlayWidget), findsNothing);
      },
    );

    // Context: A Cast receiver is actively connected while PlayerPage mounts.
    // Expected result: Preserves PlayerCastAmbientCanvasWidget and does not
    // render PlayerLoadingOverlayWidget over the Cast canvas.
    testWidgets(
      'launchBackdrop_activeCastSession_preservesCastAmbientCanvasWithoutLaunchBackdrop',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine(
          autoRenderFirstFrame: false,
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialSessionState: const CastSessionState(
            connectionState: CastConnectionState.connected,
            connectedDevice: CastDeviceDescriptor(
              id: 'cast-1',
              name: 'Living Room TV',
              protocol: CastProtocolType.googleCast,
            ),
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        addTearDown(() async {
          await deviceControls.dispose();
          await castService.dispose();
        });

        await tester.pumpWidget(
          buildTestApp(
            engine: engine,
            playbackService: FakeJellyfinPlaybackService(),
            deviceControls: deviceControls,
            castService: castService,
          ),
        );
        await tester.pump();
        await tester.pump();
        await tester.pump(OpenfinMotion.standard);
        await tester.pump();

        expect(find.byType(PlayerCastAmbientCanvasWidget), findsOneWidget);
        expect(find.byType(PlayerLoadingOverlayWidget), findsNothing);
      },
    );

    // Context: Launch backdrop overlay is rendered in English and French
    // locales while awaiting the first video frame.
    // Expected result: Displays localized buffering labels and Back button
    // tooltips in both EN and FR with zero hardcoded strings.
    testWidgets(
      'launchBackdrop_englishAndFrenchLocales_rendersLocalizedLoadingLabelsAndTooltips',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engineEn = FakeOpenfinPlayerEngine(
          autoRenderFirstFrame: false,
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        addTearDown(deviceControls.dispose);

        await tester.pumpWidget(
          buildTestApp(
            scopeKey: const ValueKey<String>('scope_l10n_en'),
            engine: engineEn,
            playbackService: FakeJellyfinPlaybackService(),
            deviceControls: deviceControls,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Loading video…'), findsOneWidget);
        expect(find.byTooltip('Close player'), findsOneWidget);

        final FakeOpenfinPlayerEngine engineFr = FakeOpenfinPlayerEngine(
          autoRenderFirstFrame: false,
        );
        await tester.pumpWidget(
          buildTestApp(
            scopeKey: const ValueKey<String>('scope_l10n_fr'),
            engine: engineFr,
            playbackService: FakeJellyfinPlaybackService(),
            deviceControls: deviceControls,
            locale: const Locale('fr'),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Chargement de la vidéo…'), findsOneWidget);
        expect(find.byTooltip('Fermer le lecteur'), findsOneWidget);
      },
    );

    // Context: PlayerPage is mounted and actively playing while 10 steady engine position/buffer ticks are emitted.
    // Expected result: Triggers 0 full PlayerPage rebuilds (video surface builder invocation count stays completely unchanged).
    testWidgets(
      'steadyPlaybackPositionTicks_producesZeroFullPlayerPageRebuilds',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        addTearDown(deviceControls.dispose);

        int playerPageBuildCount = 0;
        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              playerEngineFactoryProvider.overrideWithValue(
                FakeOpenfinPlayerEngineFactory(engine),
              ),
              jellyfinPlaybackServiceProvider.overrideWithValue(
                playbackService,
              ),
              playerDeviceControlServiceProvider.overrideWithValue(
                deviceControls,
              ),
              playerJellyfinSessionProvider.overrideWithValue(validSession),
              playerVideoSurfaceBuilderProvider.overrideWithValue((_, _, _, _) {
                playerPageBuildCount += 1;
                return const ColoredBox(
                  key: Key('fake_video_surface'),
                  color: Colors.black,
                );
              }),
            ],
            child: MaterialApp(
              theme: darkTheme,
              localizationsDelegates:
                  FeaturePlayerLocalizations.localizationsDelegates,
              supportedLocales: FeaturePlayerLocalizations.supportedLocales,
              home: SizedBox(
                width: 840,
                height: 390,
                child: PlayerPage(
                  intent: defaultIntent,
                  onClose: () {},
                  manageSystemOrientation: false,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        final int baselineBuildCount = playerPageBuildCount;
        expect(baselineBuildCount, greaterThan(0));

        for (int second = 1; second <= 10; second += 1) {
          engine.emitState(
            engine.currentState.copyWith(
              position: Duration(seconds: second),
              bufferedPosition: Duration(seconds: second + 20),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
        }

        expect(playerPageBuildCount, baselineBuildCount);
      },
    );

    // Context: PlayerPage runs on iOS in WireGuard VPN mode with cast_vpn_relay enabled; the user opens the Cast picker and then casts to a receiver.
    // Expected result: Both the Cast picker and ambient casting canvas display the "Relaying via VPN" badge and the non-blocking iOS foreground guidance banner.
    testWidgets('build_iosVpnCastMode_showsVpnBadgeAndIosForegroundBanner', (
      WidgetTester tester,
    ) async {
      const String bridgeToken =
          'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
      const PlayerJellyfinSessionState vpnSession = PlayerJellyfinSessionState(
        isConfigured: true,
        serverUrl: 'http://127.0.0.1:50000/t/$bridgeToken/jellyfin',
        vpnUpstreamOrigin: 'http://10.8.0.10:8096',
        userId: 'user-1',
        deviceId: 'device-1',
        accessToken: 'token-123',
      );
      const CastDeviceDescriptor livingRoomTv = CastDeviceDescriptor(
        id: 'chromecast-1',
        name: 'Living Room TV',
        protocol: CastProtocolType.googleCast,
        ipAddress: '192.168.1.88',
      );

      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService
      playbackService = FakeJellyfinPlaybackService(
        playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
          return ObjectResult<JellyfinPlaybackInfo>.success(
            actionType: request.actionType,
            data: JellyfinPlaybackInfo(
              playSessionId: 'ps-vpn',
              sources: <JellyfinPlaybackSource>[
                JellyfinPlaybackSource(
                  mediaSourceId: 'src-vpn',
                  name: 'VPN Source',
                  resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                  resolvedStreamUrl:
                      '${request.serverUrl}/Videos/${request.itemId}/stream.mp4?static=true',
                ),
              ],
            ),
          );
        },
      );
      final FakePlayerDeviceControlService deviceControls =
          FakePlayerDeviceControlService();
      final FakePlayerCastService castService = FakePlayerCastService(
        initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
      );
      final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
      final FakeVpnCastForegroundKeeperService foregroundKeeper =
          FakeVpnCastForegroundKeeperService();
      addTearDown(() async {
        await deviceControls.dispose();
        await castService.dispose();
        await relayService.dispose();
        await foregroundKeeper.dispose();
      });

      final ThemeData iosDarkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      ).copyWith(platform: TargetPlatform.iOS);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            playerEngineFactoryProvider.overrideWithValue(
              FakeOpenfinPlayerEngineFactory(engine),
            ),
            jellyfinPlaybackServiceProvider.overrideWithValue(playbackService),
            playerDeviceControlServiceProvider.overrideWithValue(
              deviceControls,
            ),
            playerCastServiceProvider.overrideWithValue(castService),
            vpnCastRelayServiceProvider.overrideWithValue(relayService),
            vpnCastForegroundKeeperServiceProvider.overrideWithValue(
              foregroundKeeper,
            ),
            playerJellyfinSessionProvider.overrideWithValue(vpnSession),
            playerFeatureFlagsProvider.overrideWithValue(
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
            ),
            playerVideoSurfaceBuilderProvider.overrideWithValue(
              (_, _, _, _) => const ColoredBox(color: Colors.black),
            ),
          ],
          child: MaterialApp(
            theme: iosDarkTheme,
            locale: const Locale('en'),
            localizationsDelegates:
                FeaturePlayerLocalizations.localizationsDelegates,
            supportedLocales: FeaturePlayerLocalizations.supportedLocales,
            home: SizedBox(
              width: 840,
              height: 390,
              child: PlayerPage(
                intent: defaultIntent,
                onClose: () {},
                manageSystemOrientation: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(PlayerPage)),
      );
      final PlayerSessionNotifier notifier = container.read(
        playerSessionProvider(defaultIntent).notifier,
      );

      // Verify Cast picker shows VPN badge + iOS foreground guidance banner.
      await notifier.openCastPicker();
      await tester.pump();
      await tester.pump();

      expect(find.byType(PlayerCastDevicePickerSheetWidget), findsOneWidget);
      expect(find.text('Relaying via VPN'), findsOneWidget);
      expect(
        find.text(
          "Keep Openfin open in the foreground while casting over VPN so iOS doesn't pause the relay.",
        ),
        findsOneWidget,
      );

      // Connect Cast receiver and verify ambient canvas also shows both.
      await notifier.connectCastDevice(livingRoomTv.id);
      await tester.pump();
      await tester.pump();

      expect(find.byType(PlayerCastAmbientCanvasWidget), findsOneWidget);
      expect(find.text('Relaying via VPN'), findsOneWidget);
      expect(
        find.text(
          "Keep Openfin open in the foreground while casting over VPN so iOS doesn't pause the relay.",
        ),
        findsOneWidget,
      );
    });

    // Context: PlayerPage casts on Android in VPN mode, and on iOS in Web mode.
    // Expected result: Android VPN shows the VPN badge but hides the iOS foreground banner; iOS Web hides both the VPN badge and the iOS foreground banner.
    testWidgets('build_androidOrWebCastMode_hidesIosForegroundBanner', (
      WidgetTester tester,
    ) async {
      const String bridgeToken =
          'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
      const PlayerJellyfinSessionState vpnSession = PlayerJellyfinSessionState(
        isConfigured: true,
        serverUrl: 'http://127.0.0.1:50000/t/$bridgeToken/jellyfin',
        vpnUpstreamOrigin: 'http://10.8.0.10:8096',
        userId: 'user-1',
        deviceId: 'device-1',
        accessToken: 'token-123',
      );
      const CastDeviceDescriptor livingRoomTv = CastDeviceDescriptor(
        id: 'chromecast-1',
        name: 'Living Room TV',
        protocol: CastProtocolType.googleCast,
        ipAddress: '192.168.1.88',
      );

      // Case 1: Android in VPN mode -> VPN badge visible, iOS banner hidden.
      final FakeOpenfinPlayerEngine androidEngine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService
      androidPlayback = FakeJellyfinPlaybackService(
        playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
          return ObjectResult<JellyfinPlaybackInfo>.success(
            actionType: request.actionType,
            data: JellyfinPlaybackInfo(
              playSessionId: 'ps-android',
              sources: <JellyfinPlaybackSource>[
                JellyfinPlaybackSource(
                  mediaSourceId: 'src-android',
                  name: 'VPN Source',
                  resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                  resolvedStreamUrl:
                      '${request.serverUrl}/Videos/${request.itemId}/stream.mp4?static=true',
                ),
              ],
            ),
          );
        },
      );
      final FakePlayerDeviceControlService androidControls =
          FakePlayerDeviceControlService();
      final FakePlayerCastService androidCast = FakePlayerCastService(
        initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
      );
      final FakeVpnCastRelayService androidRelay = FakeVpnCastRelayService();
      final FakeVpnCastForegroundKeeperService androidKeeper =
          FakeVpnCastForegroundKeeperService();
      addTearDown(() async {
        await androidControls.dispose();
        await androidCast.dispose();
        await androidRelay.dispose();
        await androidKeeper.dispose();
      });

      final ThemeData androidDarkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      ).copyWith(platform: TargetPlatform.android);

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey<String>('android-vpn-scope'),
          overrides: [
            playerEngineFactoryProvider.overrideWithValue(
              FakeOpenfinPlayerEngineFactory(androidEngine),
            ),
            jellyfinPlaybackServiceProvider.overrideWithValue(androidPlayback),
            playerDeviceControlServiceProvider.overrideWithValue(
              androidControls,
            ),
            playerCastServiceProvider.overrideWithValue(androidCast),
            vpnCastRelayServiceProvider.overrideWithValue(androidRelay),
            vpnCastForegroundKeeperServiceProvider.overrideWithValue(
              androidKeeper,
            ),
            playerJellyfinSessionProvider.overrideWithValue(vpnSession),
            playerFeatureFlagsProvider.overrideWithValue(
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
            ),
            playerVideoSurfaceBuilderProvider.overrideWithValue(
              (_, _, _, _) => const ColoredBox(color: Colors.black),
            ),
          ],
          child: MaterialApp(
            theme: androidDarkTheme,
            locale: const Locale('en'),
            localizationsDelegates:
                FeaturePlayerLocalizations.localizationsDelegates,
            supportedLocales: FeaturePlayerLocalizations.supportedLocales,
            home: SizedBox(
              width: 840,
              height: 390,
              child: PlayerPage(
                intent: defaultIntent,
                onClose: () {},
                manageSystemOrientation: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final ProviderContainer androidContainer = ProviderScope.containerOf(
        tester.element(find.byType(PlayerPage)),
      );
      await androidContainer
          .read(playerSessionProvider(defaultIntent).notifier)
          .connectCastDevice(livingRoomTv.id);
      await tester.pump();
      await tester.pump();

      expect(find.text('Relaying via VPN'), findsOneWidget);
      expect(
        find.text(
          "Keep Openfin open in the foreground while casting over VPN so iOS doesn't pause the relay.",
        ),
        findsNothing,
      );

      // Case 2: iOS in Web mode -> both VPN badge and iOS VPN banner hidden.
      final FakeOpenfinPlayerEngine webEngine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService webPlayback =
          FakeJellyfinPlaybackService();
      final FakePlayerDeviceControlService webControls =
          FakePlayerDeviceControlService();
      final FakePlayerCastService webCast = FakePlayerCastService(
        initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
      );
      addTearDown(() async {
        await webControls.dispose();
        await webCast.dispose();
      });

      final ThemeData iosDarkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      ).copyWith(platform: TargetPlatform.iOS);

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey<String>('ios-web-scope'),
          overrides: [
            playerEngineFactoryProvider.overrideWithValue(
              FakeOpenfinPlayerEngineFactory(webEngine),
            ),
            jellyfinPlaybackServiceProvider.overrideWithValue(webPlayback),
            playerDeviceControlServiceProvider.overrideWithValue(webControls),
            playerCastServiceProvider.overrideWithValue(webCast),
            playerJellyfinSessionProvider.overrideWithValue(validSession),
            playerFeatureFlagsProvider.overrideWithValue(
              const PlayerFeatureFlagsState(),
            ),
            playerVideoSurfaceBuilderProvider.overrideWithValue(
              (_, _, _, _) => const ColoredBox(color: Colors.black),
            ),
          ],
          child: MaterialApp(
            theme: iosDarkTheme,
            locale: const Locale('en'),
            localizationsDelegates:
                FeaturePlayerLocalizations.localizationsDelegates,
            supportedLocales: FeaturePlayerLocalizations.supportedLocales,
            home: SizedBox(
              width: 840,
              height: 390,
              child: PlayerPage(
                intent: defaultIntent,
                onClose: () {},
                manageSystemOrientation: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final ProviderContainer webContainer = ProviderScope.containerOf(
        tester.element(find.byType(PlayerPage)),
      );
      await webContainer
          .read(playerSessionProvider(defaultIntent).notifier)
          .connectCastDevice(livingRoomTv.id);
      await tester.pump();
      await tester.pump();

      expect(find.byType(PlayerCastAmbientCanvasWidget), findsOneWidget);
      expect(find.text('Relaying via VPN'), findsNothing);
      expect(
        find.text(
          "Keep Openfin open in the foreground while casting over VPN so iOS doesn't pause the relay.",
        ),
        findsNothing,
      );
    });
  });
}
