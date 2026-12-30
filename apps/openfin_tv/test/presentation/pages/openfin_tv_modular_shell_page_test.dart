import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_library/feature_library.dart';
import 'package:feature_settings/feature_settings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';
import 'package:openfin_tv/src/app/openfin_tv_app.dart';
import 'package:openfin_tv/src/app/openfin_tv_bootstrap.dart';
import 'package:openfin_tv/src/navigation/openfin_tv_router_provider.dart';

import '../../support/fake_tv_companion_onboarding_server_service.dart';

void main() {
  group('OpenfinTvModularShellPageTest', () {
    const Size tvViewport = Size(960, 540);

    const JellyfinSessionCredentials jellyfinCredentials =
        JellyfinSessionCredentials(
          serverUrl: 'https://jellyfin.example.com',
          serverId: 'tv-server-1',
          userId: 'tv-user-1',
          deviceId: 'tv-device-1',
          username: 'livingroom',
          accessToken: 'jellyfin-tv-token',
        );

    const SeerrSessionCredentials seerrCredentials = SeerrSessionCredentials(
      serverUrl: 'https://seerr.example.com',
      authMode: SeerrAuthMode.local,
      userId: 'tv-seerr-1',
      username: 'livingroom',
      sessionCredential: 'seerr-tv-cookie',
    );

    void useTvViewport(WidgetTester tester) {
      tester.view.physicalSize = tvViewport;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    Future<InMemorySecureKeyValueStore> buildConfiguredSecureStore() async {
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      final EncryptedServerCredentialsVaultService vault =
          EncryptedServerCredentialsVaultService(
            secureKeyValueStore: secureStore,
          );
      await vault.saveJellyfinCredentials(
        const SaveJellyfinCredentialsRequest(credentials: jellyfinCredentials),
      );
      await vault.saveSeerrCredentials(
        const SaveSeerrCredentialsRequest(credentials: seerrCredentials),
      );
      return secureStore;
    }

    Future<void> mountTvApp(
      WidgetTester tester, {
      InMemoryKeyValueStore? localStore,
      InMemorySecureKeyValueStore? secureStore,
      CompanionOnboardingServerService? companionOnboardingServerService,
      Locale? simulatedOsLocale = const Locale('en'),
      Key? scopeKey,
    }) async {
      final ProviderScope rootScope = (await tester.runAsync(
        () => OpenfinTvBootstrap.createRootScope(
          localKeyValueStore: localStore ?? InMemoryKeyValueStore(),
          secureKeyValueStore: secureStore ?? InMemorySecureKeyValueStore(),
          wireguardTunnelService: const UnsupportedWireguardTunnelService(),
          networkConnectivityObserver:
              const UnsupportedNetworkConnectivityObserver(),
          companionOnboardingServerService: companionOnboardingServerService,
          jellyfinConnectionService:
              const UnconfiguredJellyfinConnectionService(),
          jellyfinMoviesService: const UnconfiguredJellyfinMoviesService(),
          jellyfinSeriesService: const UnconfiguredJellyfinSeriesService(),
          jellyfinMediaDetailService:
              const UnconfiguredJellyfinMediaDetailService(),
          jellyfinPlaybackService: const UnconfiguredJellyfinPlaybackService(),
          jellyfinRecommendationSeedService:
              const UnconfiguredJellyfinRecommendationSeedService(),
          seerrConnectionService: const UnconfiguredSeerrConnectionService(),
          seerrCatalogueService: const UnconfiguredSeerrCatalogueService(),
          seerrMediaDetailService: const UnconfiguredSeerrMediaDetailService(),
          playerEngineFactory: const UnconfiguredOpenfinPlayerEngineFactory(),
          playerDeviceControlService: const NoopPlayerDeviceControlService(),
          trailerStreamResolverService:
              const UnconfiguredTrailerStreamResolverService(),
          externalUrlLauncherService: const NoopExternalUrlLauncherService(),
          initializeMediaKit: false,
          simulatedOsLocale: simulatedOsLocale,
          scopeKey: scopeKey,
        ),
      ))!;
      await tester.pumpWidget(rootScope);
      await tester.pumpAndSettle();
    }

    List<String> readRailLabels(WidgetTester tester) {
      final GlassNavigationRailWidget rail = tester
          .widget<GlassNavigationRailWidget>(
            find.byKey(const ValueKey<String>('tv_shell_navigation_rail')),
          );
      return rail.destinations
          .map((GlassDockDestination destination) => destination.label)
          .toList(growable: false);
    }

    ProviderContainer readContainer(WidgetTester tester) {
      return ProviderScope.containerOf(
        tester.element(find.byType(OpenfinTvApp)),
      );
    }

    String readCurrentRoutePath(WidgetTester tester) {
      final GoRouter router = readContainer(
        tester,
      ).read(openfinTvRouterProvider);
      return router.routerDelegate.currentConfiguration.uri.path;
    }

    // Context: OpenfinTvBootstrap cold-starts apps/openfin_tv at canonical 960x540 TV viewport with default flags.
    // Expected result: Mounts TV layout scope, applies 48dp x 27dp overscan safe-area padding, renders dynamic collapsible GlassNavigationRailWidget with Catalogue/Library/Settings, and omits FloatingGlassDockWidget.
    testWidgets('bootstrap_at960x540_rendersOverscanAndDynamicNavigationRail', (
      WidgetTester tester,
    ) async {
      useTvViewport(tester);
      await mountTvApp(tester);

      expect(tester.takeException(), isNull);
      expect(find.byType(FloatingGlassDockWidget), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('tv_shell_overscan_frame')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('tv_shell_navigation_rail')),
        findsOneWidget,
      );

      final GlassTvOverscanFrameWidget overscanFrame = tester
          .widget<GlassTvOverscanFrameWidget>(
            find.byKey(const ValueKey<String>('tv_shell_overscan_frame')),
          );
      expect(overscanFrame.isOverscanEnabled, isTrue);

      final AnimatedPadding overscanPadding = tester.widget<AnimatedPadding>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('tv_shell_overscan_frame')),
          matching: find.byType(AnimatedPadding),
        ),
      );
      expect(
        overscanPadding.padding,
        const EdgeInsets.symmetric(
          horizontal: OpenfinSpacing.tvOverscanHorizontal,
          vertical: OpenfinSpacing.tvOverscanVertical,
        ),
      );

      expect(readRailLabels(tester), <String>[
        'Catalogue',
        'Library',
        'Settings',
      ]);

      // Starts with focus in page content, so collapsible rail is collapsed at 76dp.
      final double railWidth = tester
          .getSize(
            find.byKey(
              const ValueKey<String>('glass_navigation_rail_container'),
            ),
          )
          .width;
      expect(railWidth, OpenfinSpacing.tvNavigationRailCollapsedWidth);

      final BuildContext railContext = tester.element(
        find.byKey(const ValueKey<String>('tv_shell_navigation_rail')),
      );
      expect(railContext.openfinFormFactor, OpenfinFormFactor.tv);
      expect(railContext.isTvFormFactor, isTrue);
      expect(railContext.openfinDockBottomInset, 0.0);

      // Cold start must land primary focus on a real interactive descendant
      // (never a bare FocusScopeNode with zero visible focus ring).
      final FocusNode? initialFocus = FocusManager.instance.primaryFocus;
      expect(initialFocus, isNotNull);
      expect(initialFocus, isNot(isA<FocusScopeNode>()));

      // Content pane must match the Left Glass Navigation Rail's exact vertical
      // height and top/bottom alignment on TV.
      final Rect railRect = tester.getRect(
        find.byKey(const ValueKey<String>('glass_navigation_rail_container')),
      );
      final Rect contentPaneRect = tester.getRect(
        find
            .descendant(
              of: find.byType(GlassSinglePaneScaffold),
              matching: find.byType(GlassSurfaceWidget),
            )
            .first,
      );
      expect(contentPaneRect.top, railRect.top);
      expect(contentPaneRect.bottom, railRect.bottom);
      expect(contentPaneRect.height, railRect.height);
    });

    // Context: User starts focused in page content on TV and presses D-Pad BACK twice, then cancels the Exit dialog via SELECT.
    // Expected result: First BACK moves focus to the Left Glass Navigation Rail (expanding it to 228dp) without opening Exit dialog; second BACK opens the Exit Openfin dialog with Cancel auto-focused; rapid BACK does not stack dialogs; SELECT dismisses the dialog and returns focus to the rail.
    testWidgets('dpadBack_fromContentToRailToExitDialog_followsLayeredBackContract', (
      WidgetTester tester,
    ) async {
      useTvViewport(tester);
      await mountTvApp(tester);

      final Finder railContainerFinder = find.byKey(
        const ValueKey<String>('glass_navigation_rail_container'),
      );
      expect(
        tester.getSize(railContainerFinder).width,
        OpenfinSpacing.tvNavigationRailCollapsedWidth,
      );

      // Layer 4: BACK from page content -> moves focus to Navigation Rail and expands it.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(
        tester.getSize(railContainerFinder).width,
        OpenfinSpacing.tvNavigationRailExpandedWidth,
      );
      expect(find.text('Exit Openfin?'), findsNothing);
      expect(find.text('Catalogue'), findsOneWidget);

      // Layer 5: BACK while in Navigation Rail -> opens Exit Openfin? confirmation dialog.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('Exit Openfin?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);
      expect(find.byType(GlassConfirmationDialogWidget), findsOneWidget);

      // Cancel is auto-focused by default, so pressing SELECT dismisses cleanly back to the rail.
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();

      expect(find.text('Exit Openfin?'), findsNothing);
      expect(
        tester.getSize(railContainerFinder).width,
        OpenfinSpacing.tvNavigationRailExpandedWidth,
      );
    });

    // Context: User toggles tv.feature.overscan_safe_area OFF and back ON live while Openfin TV shell is mounted.
    // Expected result: GlassTvOverscanFrameWidget immediately collapses padding to EdgeInsets.zero and restores 48dp x 27dp when re-enabled.
    testWidgets(
      'toggleOverscanFlagLive_immediatelyRemovesAndRestoresOverscanPadding',
      (WidgetTester tester) async {
        useTvViewport(tester);
        await mountTvApp(tester);

        final ProviderContainer container = readContainer(tester);
        final Finder overscanPaddingFinder = find.descendant(
          of: find.byKey(const ValueKey<String>('tv_shell_overscan_frame')),
          matching: find.byType(AnimatedPadding),
        );

        expect(
          tester.widget<AnimatedPadding>(overscanPaddingFinder).padding,
          const EdgeInsets.symmetric(
            horizontal: OpenfinSpacing.tvOverscanHorizontal,
            vertical: OpenfinSpacing.tvOverscanVertical,
          ),
        );

        await tester.runAsync(
          () => container
              .read(featureFlagsProvider.notifier)
              .setFlag(
                flagId: FeatureFlagIds.tvFeatureOverscanSafeArea,
                isEnabled: false,
              ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.widget<AnimatedPadding>(overscanPaddingFinder).padding,
          EdgeInsets.zero,
        );

        await tester.runAsync(
          () => container
              .read(featureFlagsProvider.notifier)
              .setFlag(
                flagId: FeatureFlagIds.tvFeatureOverscanSafeArea,
                isEnabled: true,
              ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.widget<AnimatedPadding>(overscanPaddingFinder).padding,
          const EdgeInsets.symmetric(
            horizontal: OpenfinSpacing.tvOverscanHorizontal,
            vertical: OpenfinSpacing.tvOverscanVertical,
          ),
        );
      },
    );

    // Context: User toggles tv.feature.collapsible_navigation_rail OFF and back ON live while focus remains in page content.
    // Expected result: Rail switches immediately from auto-collapsed 76dp to persistently expanded 228dp with labels visible, and collapses back to 76dp when re-enabled.
    testWidgets(
      'toggleCollapsibleRailFlagLive_switchesBetweenAutoCollapseAndPersistentExpanded',
      (WidgetTester tester) async {
        useTvViewport(tester);
        await mountTvApp(tester);

        final ProviderContainer container = readContainer(tester);
        final Finder railContainerFinder = find.byKey(
          const ValueKey<String>('glass_navigation_rail_container'),
        );

        expect(
          tester.getSize(railContainerFinder).width,
          OpenfinSpacing.tvNavigationRailCollapsedWidth,
        );

        await tester.runAsync(
          () => container
              .read(featureFlagsProvider.notifier)
              .setFlag(
                flagId: FeatureFlagIds.tvFeatureCollapsibleNavigationRail,
                isEnabled: false,
              ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getSize(railContainerFinder).width,
          OpenfinSpacing.tvNavigationRailExpandedWidth,
        );
        expect(find.text('Catalogue'), findsOneWidget);
        expect(find.text('Library'), findsOneWidget);
        expect(find.text('Settings'), findsOneWidget);

        await tester.runAsync(
          () => container
              .read(featureFlagsProvider.notifier)
              .setFlag(
                flagId: FeatureFlagIds.tvFeatureCollapsibleNavigationRail,
                isEnabled: true,
              ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getSize(railContainerFinder).width,
          OpenfinSpacing.tvNavigationRailCollapsedWidth,
        );
      },
    );

    // Context: User disables module.catalogue live while currently on /catalogue, then disables module.library as well.
    // Expected result: Navigation Rail removes Catalogue immediately and router redirects safely to /library; disabling Library shrinks rail to Settings and redirects cleanly to /settings with zero errors.
    testWidgets(
      'toggleCatalogueModuleOffLive_removesRailItemAndRedirectsSafely',
      (WidgetTester tester) async {
        useTvViewport(tester);
        await mountTvApp(tester);

        final ProviderContainer container = readContainer(tester);
        expect(readCurrentRoutePath(tester), OpenfinRoutePaths.catalogue);
        expect(readRailLabels(tester), <String>[
          'Catalogue',
          'Library',
          'Settings',
        ]);

        await tester.runAsync(
          () => container
              .read(featureFlagsProvider.notifier)
              .setFlag(
                flagId: FeatureFlagIds.moduleCatalogue,
                isEnabled: false,
              ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(readRailLabels(tester), <String>['Library', 'Settings']);
        expect(readCurrentRoutePath(tester), OpenfinRoutePaths.library);
        expect(find.byType(LibraryModulePage), findsOneWidget);

        await tester.runAsync(
          () => container
              .read(featureFlagsProvider.notifier)
              .setFlag(flagId: FeatureFlagIds.moduleLibrary, isEnabled: false),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(readRailLabels(tester), <String>['Settings']);
        expect(readCurrentRoutePath(tester), OpenfinRoutePaths.settings);
        expect(find.byType(SettingsModulePage), findsOneWidget);
      },
    );

    // Context: Configured TV shell at 960x540 selects a media item in Catalogue and in Library, and then navigates to Settings.
    // Expected result: Catalogue and Library open AdaptiveDetailPresentationMode.fullscreen (`expandable_fullscreen_detail_pane`, never split), while Settings preserves its Master-Detail split layout (`AdaptiveMasterDetailScaffold`).
    testWidgets(
      'selectMediaInCatalogueAndLibrary_opensFullscreenDetailWhileSettingsStaysSplit',
      (WidgetTester tester) async {
        useTvViewport(tester);
        final InMemorySecureKeyValueStore configuredSecureStore =
            await buildConfiguredSecureStore();
        await mountTvApp(tester, secureStore: configuredSecureStore);

        final ProviderContainer container = readContainer(tester);

        // 1. Catalogue: select a movie -> opens fullscreen detail pane instead of 38/62 split.
        expect(find.byType(CatalogueModulePage), findsOneWidget);
        container
            .read(catalogueProvider.notifier)
            .selectItem(
              SeerrCatalogueItem(
                tmdbId: 157336,
                mediaType: SeerrMediaType.movie,
                title: 'Interstellar',
                releaseYear: 2014,
              ),
            );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('expandable_fullscreen_detail_pane'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
          findsNothing,
        );

        // Press BACK -> closes fullscreen detail cleanly (layer 3) before moving to rail.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('expandable_fullscreen_detail_pane'),
          ),
          findsNothing,
        );

        // 2. Library: navigate to /library and select a movie -> opens fullscreen detail pane.
        container.read(openfinTvRouterProvider).go(OpenfinRoutePaths.library);
        await tester.pumpAndSettle();
        expect(find.byType(LibraryModulePage), findsOneWidget);

        container
            .read(libraryProvider.notifier)
            .selectMovie(
              JellyfinMovieItem(
                id: 'jf-movie-1',
                title: 'Blade Runner 2049',
                releaseYear: 2017,
              ),
            );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('expandable_fullscreen_detail_pane'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
          findsNothing,
        );

        // 3. Settings: navigate to /settings -> stays in split Master-Detail layout.
        container.read(openfinTvRouterProvider).go(OpenfinRoutePaths.settings);
        await tester.pumpAndSettle();
        expect(find.byType(SettingsModulePage), findsOneWidget);
        expect(find.byType(AdaptiveMasterDetailScaffold), findsOneWidget);

        // Both master category list and detail pane are simultaneously visible in split layout.
        expect(
          find.byKey(const ValueKey<String>('settings_category_appearance')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('settings_category_modules')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('settings_appearance_tab_bar')),
          findsOneWidget,
        );
      },
    );

    // Context: User switches language preference live from English to French on the TV shell.
    // Expected result: Left Glass Navigation Rail destination labels and the Exit Openfin confirmation dialog immediately update to French (`Bibliothèque`, `Paramètres`, `Quitter Openfin ?`, `Annuler`, `Quitter`).
    testWidgets('switchLocaleLive_enToFr_updatesRailAndExitDialogStrings', (
      WidgetTester tester,
    ) async {
      useTvViewport(tester);
      await mountTvApp(tester);

      final ProviderContainer container = readContainer(tester);
      expect(readRailLabels(tester), <String>[
        'Catalogue',
        'Library',
        'Settings',
      ]);

      // Switch language preference live to French.
      await tester.runAsync(
        () => container
            .read(languagePreferenceProvider.notifier)
            .updateLanguagePreference(OpenfinLanguagePreference.french),
      );
      await tester.pumpAndSettle();

      expect(readRailLabels(tester), <String>[
        'Catalogue',
        'Bibliothèque',
        'Paramètres',
      ]);

      // Press BACK to enter rail -> labels render in French.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Bibliothèque'), findsOneWidget);
      expect(find.text('Paramètres'), findsOneWidget);

      // Press BACK again from rail -> Exit dialog renders completely in French.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('Quitter Openfin ?'), findsOneWidget);
      expect(find.text('Annuler'), findsOneWidget);
      expect(find.text('Quitter'), findsOneWidget);
    });

    // Context: User cold-starts the TV shell, navigates to Library via the Left Navigation Rail, and opens a fullscreen Media Detail view.
    // Expected result: Primary focus lands on a real interactive descendant (never a bare FocusScopeNode) on cold start, after activating a Rail destination, and upon opening fullscreen Media Detail.
    testWidgets(
      'focusTransitions_coldStartRailSwitchAndFullscreenDetail_alwaysFocusInteractiveLeaf',
      (WidgetTester tester) async {
        useTvViewport(tester);
        final InMemorySecureKeyValueStore configuredSecureStore =
            await buildConfiguredSecureStore();
        await mountTvApp(tester, secureStore: configuredSecureStore);

        final ProviderContainer container = readContainer(tester);

        // 1. Cold start lands on an interactive leaf inside Catalogue content.
        final FocusNode? coldStartFocus = FocusManager.instance.primaryFocus;
        expect(coldStartFocus, isNotNull);
        expect(coldStartFocus, isNot(isA<FocusScopeNode>()));

        // 2. Press BACK to enter the Left Navigation Rail -> focuses active Rail item.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        final FocusNode? railFocus = FocusManager.instance.primaryFocus;
        expect(railFocus, isNotNull);
        expect(railFocus, isNot(isA<FocusScopeNode>()));

        // 3. Move DOWN to Library -> switches immediately to /library while staying focused in the expanded rail.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        expect(readCurrentRoutePath(tester), OpenfinRoutePaths.library);
        expect(find.byType(LibraryModulePage), findsOneWidget);
        expect(
          tester
              .getSize(
                find.byKey(
                  const ValueKey<String>('glass_navigation_rail_container'),
                ),
              )
              .width,
          OpenfinSpacing.tvNavigationRailExpandedWidth,
        );

        // Press RIGHT -> collapses rail and focuses interactive leaf inside Library content without needing Enter.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();

        expect(readCurrentRoutePath(tester), OpenfinRoutePaths.library);
        expect(find.byType(LibraryModulePage), findsOneWidget);
        expect(
          tester
              .getSize(
                find.byKey(
                  const ValueKey<String>('glass_navigation_rail_container'),
                ),
              )
              .width,
          OpenfinSpacing.tvNavigationRailCollapsedWidth,
        );
        final FocusNode? libraryContentFocus =
            FocusManager.instance.primaryFocus;
        expect(libraryContentFocus, isNotNull);
        expect(libraryContentFocus, isNot(isA<FocusScopeNode>()));

        // 4. Open fullscreen Media Detail in Library -> focuses interactive leaf inside Detail.
        container
            .read(libraryProvider.notifier)
            .selectMovie(
              JellyfinMovieItem(
                id: 'jf-movie-focus',
                title: 'Arrival',
                releaseYear: 2016,
              ),
            );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('expandable_fullscreen_detail_pane'),
          ),
          findsOneWidget,
        );
        final FocusNode? detailFocus = FocusManager.instance.primaryFocus;
        expect(detailFocus, isNotNull);
        expect(detailFocus, isNot(isA<FocusScopeNode>()));
      },
    );

    // Context: OpenfinTvBootstrap launches with default flags, starts a Phone Companion LAN onboarding session, and then the host OS sends AppLifecycleState.paused.
    // Expected result: capability.onboarding.phone_companion resolves true by default on TV with clean default state, and AppLifecycleState.paused immediately stops the active companion server and clears session state.
    testWidgets(
      'bootstrap_phoneCompanionDefaultTrueAndAppPaused_tearsDownActiveSession',
      (WidgetTester tester) async {
        useTvViewport(tester);
        final FakeTvCompanionOnboardingServerService companionServer =
            FakeTvCompanionOnboardingServerService();
        addTearDown(companionServer.dispose);

        await mountTvApp(
          tester,
          companionOnboardingServerService: companionServer,
        );

        final ProviderContainer container = readContainer(tester);
        final FeatureFlagsViewState flagsState = container.read(
          featureFlagsProvider,
        );
        expect(
          flagsState.isEffectiveEnabled(
            FeatureFlagIds.capabilityOnboardingPhoneCompanion,
          ),
          isTrue,
        );
        expect(flagsState.areAllDefaults, isTrue);

        await tester.runAsync(
          () => container
              .read(companionOnboardingProvider.notifier)
              .startSession(),
        );
        await tester.pump();

        expect(
          container.read(companionOnboardingProvider).phase,
          CompanionOnboardingPhase.waitingForPhone,
        );
        expect(companionServer.activeSession, isNotNull);

        // Simulate TV app moving to background -> immediate teardown required by ADR-0017.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pumpAndSettle();

        expect(companionServer.activeSession, isNull);
        expect(companionServer.stopRequests, isNotEmpty);
        expect(companionServer.stopRequests.last.reason, 'app_backgrounded');
        expect(
          container.read(companionOnboardingProvider).phase,
          CompanionOnboardingPhase.idle,
        );
      },
    );
  });
}
