import 'dart:async';
import 'dart:convert';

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
import 'package:openfin_mobile/src/app/openfin_mobile_app.dart';
import 'package:openfin_mobile/src/app/openfin_mobile_bootstrap.dart';
import 'package:openfin_mobile/src/l10n/generated/openfin_mobile_localizations.dart';
import 'package:openfin_mobile/src/module/mobile_module_catalog.dart';
import 'package:openfin_mobile/src/navigation/openfin_mobile_router_provider.dart';

import '../support/fake_mobile_companion_onboarding_server_service.dart';

void main() {
  group('OpenfinMobileBootstrapTest', () {
    const Size compactViewport = Size(390, 844);
    const Size mediumViewport = Size(800, 600);
    const Size expandedViewport = Size(1280, 800);
    const Key shellErrorBannerKey = ValueKey<String>('shell_error_banner');

    const JellyfinSessionCredentials jellyfinCredentials =
        JellyfinSessionCredentials(
          serverUrl: 'https://jellyfin.example.com',
          serverId: 'server-1',
          userId: 'user-1',
          deviceId: 'device-1',
          username: 'alice',
          accessToken: 'jellyfin-secret-token',
        );
    const SeerrSessionCredentials seerrCredentials = SeerrSessionCredentials(
      serverUrl: 'https://seerr.example.com',
      authMode: SeerrAuthMode.local,
      userId: 'user-7',
      username: 'alice',
      sessionCredential: 'seerr-secret-cookie',
    );

    List<FeatureFlagDefinition> readFlagDefinitions() {
      return MobileModuleCatalog.buildRegistry().registeredFeatureFlags;
    }

    void useViewport(WidgetTester tester, Size viewport) {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    /// Cold-starts the app: runs the real asynchronous bootstrap hydration
    /// outside FakeAsync, then mounts the resulting root scope with exactly one
    /// `pumpWidget` so assertions describe Frame 1 only.
    Future<void> mountFrameOne(
      WidgetTester tester, {
      required InMemoryKeyValueStore localStore,
      required InMemorySecureKeyValueStore secureStore,
      CompanionOnboardingServerService? companionOnboardingServerService,
      Locale? simulatedOsLocale,
    }) async {
      final ProviderScope rootScope = (await tester.runAsync(
        () => OpenfinMobileBootstrap.createRootScope(
          localKeyValueStore: localStore,
          secureKeyValueStore: secureStore,
          companionOnboardingServerService: companionOnboardingServerService,
          seerrConnectionService: const UnconfiguredSeerrConnectionService(),
          seerrCatalogueService: const UnconfiguredSeerrCatalogueService(),
          simulatedOsLocale: simulatedOsLocale,
          initializeMediaKit: false,
        ),
      ))!;
      await tester.pumpWidget(rootScope);
    }

    List<String> readDockLabels(WidgetTester tester) {
      final FloatingGlassDockWidget dock = tester
          .widget<FloatingGlassDockWidget>(
            find.byType(FloatingGlassDockWidget),
          );
      return dock.destinations
          .map((GlassDockDestination destination) => destination.label)
          .toList(growable: false);
    }

    ProviderContainer readContainer(WidgetTester tester) {
      return ProviderScope.containerOf(
        tester.element(find.byType(OpenfinMobileApp)),
      );
    }

    String readCurrentRoutePath(WidgetTester tester) {
      final GoRouter router = readContainer(
        tester,
      ).read(openfinMobileRouterProvider);
      return router.routerDelegate.currentConfiguration.uri.path;
    }

    Future<void> seedFlagOverride(
      InMemoryKeyValueStore localStore,
      String flagId, {
      required bool isEnabled,
    }) async {
      await PersistentFeatureFlagService(
        definitions: readFlagDefinitions(),
        keyValueStore: localStore,
      ).setFeatureFlag(
        SetFeatureFlagRequest(flagId: flagId, isEnabled: isEnabled),
      );
    }

    Future<InMemorySecureKeyValueStore> buildSecureStoreWithSessions() async {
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

    // Context: Persisted Light mode + Aurora accents + Reduced Transparency, with the OS reporting dark, cold-started on compact, medium, and expanded viewports.
    // Expected result: After a single pumpWidget, Frame 1 already renders the persisted Light/Aurora preferences with zero BackdropFilter layers and the full dock.
    testWidgets(
      'coldStart_persistedLightAuroraReducedTransparency_rendersFrameOneWithoutBlur',
      (WidgetTester tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        for (final Size viewport in <Size>[
          compactViewport,
          mediumViewport,
          expandedViewport,
        ]) {
          useViewport(tester, viewport);
          final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
          await PersistentThemePreferencesService(
            keyValueStore: localStore,
          ).updateThemePreferences(
            UpdateThemePreferencesRequest(
              themeMode: OpenfinThemeMode.light,
              primaryColorValue: OpenfinAccentPalettePresets
                  .openfinAurora
                  .palette
                  .primaryColorValue,
              secondaryColorValue: OpenfinAccentPalettePresets
                  .openfinAurora
                  .palette
                  .secondaryColorValue,
              tertiaryColorValue: OpenfinAccentPalettePresets
                  .openfinAurora
                  .palette
                  .tertiaryColorValue,
              reducedTransparency: true,
            ),
          );

          await mountFrameOne(
            tester,
            localStore: localStore,
            secureStore: InMemorySecureKeyValueStore(),
          );

          final MaterialApp materialApp = tester.widget<MaterialApp>(
            find.byType(MaterialApp),
          );
          expect(materialApp.themeMode, ThemeMode.light, reason: '$viewport');
          final OpenfinThemePreferences frameOnePreferences = readContainer(
            tester,
          ).read(themePreferencesProvider).preferences;
          expect(frameOnePreferences.themeMode, OpenfinThemeMode.light);
          expect(
            frameOnePreferences.accentPalette,
            OpenfinAccentPalettePresets.openfinAurora.palette,
          );
          expect(frameOnePreferences.reducedTransparency, isTrue);
          expect(find.byType(FloatingGlassDockWidget), findsOneWidget);
          expect(readDockLabels(tester), <String>[
            'Catalogue',
            'Library',
            'Settings',
          ]);
          expect(
            find.byType(BackdropFilter),
            findsNothing,
            reason: '$viewport',
          );
          expect(find.byKey(shellErrorBannerKey), findsNothing);

          // Unmount between viewport iterations so each cold start is independent.
          await tester.pumpWidget(const SizedBox.shrink());
        }
      },
    );

    // Context: A persisted French preference while the OS reports English, and a persisted English preference while the OS reports French.
    // Expected result: Frame 1 labels follow the persisted language immediately, with no OS-locale flash.
    testWidgets('coldStart_persistedLanguage_overridesOsLocaleOnFrameOne', (
      WidgetTester tester,
    ) async {
      useViewport(tester, compactViewport);
      final InMemoryKeyValueStore frenchStore = InMemoryKeyValueStore();
      await PersistentLanguagePreferenceService(
        keyValueStore: frenchStore,
      ).updateLanguagePreference(
        const UpdateLanguagePreferenceRequest(
          languagePreference: OpenfinLanguagePreference.french,
        ),
      );

      await mountFrameOne(
        tester,
        localStore: frenchStore,
        secureStore: InMemorySecureKeyValueStore(),
        simulatedOsLocale: const Locale('en'),
      );

      expect(readDockLabels(tester), <String>[
        'Catalogue',
        'Bibliothèque',
        'Paramètres',
      ]);
      expect(find.text("Seerr n'est pas configuré"), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());

      final InMemoryKeyValueStore englishStore = InMemoryKeyValueStore();
      await PersistentLanguagePreferenceService(
        keyValueStore: englishStore,
      ).updateLanguagePreference(
        const UpdateLanguagePreferenceRequest(
          languagePreference: OpenfinLanguagePreference.english,
        ),
      );

      await mountFrameOne(
        tester,
        localStore: englishStore,
        secureStore: InMemorySecureKeyValueStore(),
        simulatedOsLocale: const Locale('fr'),
      );

      expect(readDockLabels(tester), <String>[
        'Catalogue',
        'Library',
        'Settings',
      ]);
      expect(find.text('Seerr is not configured'), findsOneWidget);
    });

    // Context: Catalogue was disabled in a previous session (`module.catalogue=false`) and the app cold-starts.
    // Expected result: Frame 1 mounts /library directly with a 2-item dock and never shows the disabled Catalogue destination.
    testWidgets(
      'coldStart_catalogueFlagDisabled_mountsLibraryWithTwoItemDock',
      (WidgetTester tester) async {
        useViewport(tester, compactViewport);
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        await seedFlagOverride(
          localStore,
          FeatureFlagIds.moduleCatalogue,
          isEnabled: false,
        );

        await mountFrameOne(
          tester,
          localStore: localStore,
          secureStore: InMemorySecureKeyValueStore(),
        );

        expect(readDockLabels(tester), <String>['Library', 'Settings']);
        expect(readCurrentRoutePath(tester), OpenfinRoutePaths.library);
        expect(find.text('Jellyfin is not configured'), findsOneWidget);
        expect(find.text('Seerr is not configured'), findsNothing);
      },
    );

    // Context: A corrupted theme payload and a tampered `module.settings=false` override exist next to a valid French preference.
    // Expected result: Frame 1 shows the French recovery banner within the blur budget (<= 2 BackdropFilter), Settings stays in the dock, and one tap dismisses every recovery notice.
    testWidgets(
      'coldStart_corruptedThemeAndTamperedCoreFlag_showsFrenchBannerDismissedByOneTap',
      (WidgetTester tester) async {
        useViewport(tester, compactViewport);
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.themePreferences: '{not-json',
            OpenfinStorageKeys.languagePreference: 'fr',
            OpenfinStorageKeys.featureFlags: '{"module.settings":false}',
          },
        );
        final OpenfinMobileLocalizations frenchLocalizations =
            await OpenfinMobileLocalizations.delegate.load(const Locale('fr'));

        await mountFrameOne(
          tester,
          localStore: localStore,
          secureStore: InMemorySecureKeyValueStore(),
        );

        expect(find.byKey(shellErrorBannerKey), findsOneWidget);
        expect(find.text(frenchLocalizations.errorBannerTitle), findsOneWidget);
        expect(
          find.text(frenchLocalizations.errorPreferencesStorageCorrupted),
          findsOneWidget,
        );
        expect(
          find.byType(BackdropFilter).evaluate().length,
          lessThanOrEqualTo(2),
        );
        expect(readDockLabels(tester), contains('Paramètres'));
        final ProviderContainer container = readContainer(tester);
        expect(container.read(themePreferencesProvider).lastError, isNotNull);
        expect(container.read(featureFlagsProvider).lastError, isNotNull);

        await tester.tap(
          find.text(frenchLocalizations.errorBannerDismissButton),
        );
        await tester.pump();

        expect(find.byKey(shellErrorBannerKey), findsNothing);
        expect(container.read(themePreferencesProvider).lastError, isNull);
        expect(container.read(languagePreferenceProvider).lastError, isNull);
        expect(container.read(featureFlagsProvider).lastError, isNull);
      },
    );

    // Context: Live toggles (Library off, French, dark + Reduced Transparency) run after hydration, then the app cold-starts again on the same stores while vault sessions exist.
    // Expected result: The second Frame 1 reflects every toggle, the vault payloads stay byte-identical, and no secret or vault key enters the local store.
    testWidgets(
      'coldStart_liveTogglesThenSecondColdStart_persistsPreferencesAndKeepsVaultUntouched',
      (WidgetTester tester) async {
        useViewport(tester, compactViewport);
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        final InMemorySecureKeyValueStore secureStore =
            await buildSecureStoreWithSessions();
        final String? jellyfinPayload = await secureStore.readSecret(
          OpenfinSecureStorageKeys.jellyfinSessionCredentials,
        );
        final String? seerrPayload = await secureStore.readSecret(
          OpenfinSecureStorageKeys.seerrSessionCredentials,
        );

        await mountFrameOne(
          tester,
          localStore: localStore,
          secureStore: secureStore,
        );
        expect(readDockLabels(tester), <String>[
          'Catalogue',
          'Library',
          'Settings',
        ]);

        final ProviderContainer firstContainer = readContainer(tester);
        await tester.runAsync(() async {
          await firstContainer
              .read(featureFlagsProvider.notifier)
              .setFlag(flagId: FeatureFlagIds.moduleLibrary, isEnabled: false);
          await firstContainer
              .read(languagePreferenceProvider.notifier)
              .updateLanguagePreference(OpenfinLanguagePreference.french);
          await firstContainer
              .read(themePreferencesProvider.notifier)
              .updateThemeMode(OpenfinThemeMode.dark);
          await firstContainer
              .read(themePreferencesProvider.notifier)
              .updateReducedTransparency(true);
        });
        await tester.pump();
        expect(readDockLabels(tester), <String>['Catalogue', 'Paramètres']);

        await tester.pumpWidget(const SizedBox.shrink());
        await mountFrameOne(
          tester,
          localStore: localStore,
          secureStore: secureStore,
        );

        expect(readDockLabels(tester), <String>['Catalogue', 'Paramètres']);
        final ProviderContainer secondContainer = readContainer(tester);
        final OpenfinThemePreferences restoredPreferences = secondContainer
            .read(themePreferencesProvider)
            .preferences;
        expect(restoredPreferences.themeMode, OpenfinThemeMode.dark);
        expect(restoredPreferences.reducedTransparency, isTrue);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byKey(shellErrorBannerKey), findsNothing);

        expect(
          await secureStore.readSecret(
            OpenfinSecureStorageKeys.jellyfinSessionCredentials,
          ),
          jellyfinPayload,
        );
        expect(
          await secureStore.readSecret(
            OpenfinSecureStorageKeys.seerrSessionCredentials,
          ),
          seerrPayload,
        );
        final ServerCredentialsVaultService vault = secondContainer.read(
          serverCredentialsVaultServiceProvider,
        );
        expect(
          (await vault.getJellyfinCredentials(
            const GetJellyfinCredentialsRequest(),
          )).data,
          jellyfinCredentials,
        );
        expect(
          (await vault.getSeerrCredentials(
            const GetSeerrCredentialsRequest(),
          )).data,
          seerrCredentials,
        );
        expect(
          await localStore.readString(
            OpenfinSecureStorageKeys.jellyfinSessionCredentials,
          ),
          isNull,
        );
        expect(
          await localStore.readString(
            OpenfinSecureStorageKeys.seerrSessionCredentials,
          ),
          isNull,
        );
      },
    );

    // Context: App cold-starts with VPN connected while periodic RX/TX byte telemetry ticks arrive on WireguardTunnelService, and no Cast UI has been opened.
    // Expected result: Emits 0 redundant refreshes of For You seed resolver, Jellyfin cross-link resolver, and session providers on RX/TX ticks, and leaves the native Cast EventChannel unattached on cold start.
    testWidgets(
      'bootstrap_vpnTelemetryTicksAndColdStart_zeroCascadeRebuildsAndLazyCastChannel',
      (WidgetTester tester) async {
        useViewport(tester, compactViewport);

        int castEventListenCount = 0;
        const EventChannel castEventChannel = EventChannel(
          'com.openfin.openfin_mobile/cast_events',
        );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockStreamHandler(
              castEventChannel,
              MockStreamHandler.inline(
                onListen: (_, _) {
                  castEventListenCount += 1;
                },
                onCancel: (_) {},
              ),
            );
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockStreamHandler(castEventChannel, null);
        });

        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        final InMemorySecureKeyValueStore secureStore =
            await buildSecureStoreWithSessions();
        final String validPrivateKey = base64Encode(
          Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
        );
        final String validPeerPublicKey = base64Encode(
          Uint8List.fromList(
            List<int>.generate(32, (int index) => 220 - index),
          ),
        );
        await EncryptedWireguardProfileVaultService(
          secureKeyValueStore: secureStore,
        ).saveProfile(
          SaveWireguardProfileRequest(
            profile: WireguardTunnelProfile(
              profileName: 'Home VPN',
              interfaceConfig: WireguardInterfaceConfig(
                privateKey: validPrivateKey,
                addresses: const <String>['10.8.0.2/32'],
                dnsServers: const <String>['10.8.0.1'],
              ),
              peerConfig: WireguardPeerConfig(
                publicKey: validPeerPublicKey,
                endpoint: 'vpn.example.com:51820',
                allowedIps: const <String>['10.8.0.0/24'],
              ),
            ),
          ),
        );
        await PersistentNetworkTransportPreferencesService(
          keyValueStore: localStore,
          secureKeyValueStore: secureStore,
        ).setTransportMode(
          const SetNetworkTransportModeRequest(mode: NetworkTransportMode.vpn),
        );

        final _StubTelemetryWireguardTunnelService stubTunnelService =
            _StubTelemetryWireguardTunnelService();
        addTearDown(stubTunnelService.dispose);

        final ProviderScope rootScope = (await tester.runAsync(
          () => OpenfinMobileBootstrap.createRootScope(
            localKeyValueStore: localStore,
            secureKeyValueStore: secureStore,
            wireguardTunnelService: stubTunnelService,
            networkConnectivityObserver:
                const UnsupportedNetworkConnectivityObserver(),
            seerrConnectionService: const UnconfiguredSeerrConnectionService(),
            seerrCatalogueService: const UnconfiguredSeerrCatalogueService(),
            jellyfinConnectionService:
                const UnconfiguredJellyfinConnectionService(),
            initializeMediaKit: false,
          ),
        ))!;
        await tester.pumpWidget(rootScope);
        await tester.pumpAndSettle();

        // Lazy Cast channel: zero native EventChannel subscriptions on cold start.
        expect(castEventListenCount, 0);

        final ProviderContainer container = readContainer(tester);
        // Ensure initial VPN connect and integration origin registration settle
        // before measuring periodic RX/TX telemetry ticks.
        container.read(catalogueJellyfinSeedResolverProvider);
        container.read(catalogueJellyfinCrossLinkResolverProvider);
        container.read(catalogueSeerrSessionProvider);
        container.read(libraryJellyfinSessionProvider);
        await tester.pumpAndSettle();

        final WireguardTunnelTelemetry settledTelemetry = container
            .read(networkTransportProvider)
            .telemetry;
        expect(settledTelemetry.status, WireguardConnectionStatus.connected);

        int seedResolverNotifications = 0;
        int crossLinkNotifications = 0;
        int seerrSessionNotifications = 0;
        int librarySessionNotifications = 0;

        final subSeed = container.listen(
          catalogueJellyfinSeedResolverProvider,
          (_, _) => seedResolverNotifications += 1,
        );
        final subCrossLink = container.listen(
          catalogueJellyfinCrossLinkResolverProvider,
          (_, _) => crossLinkNotifications += 1,
        );
        final subSeerr = container.listen(
          catalogueSeerrSessionProvider,
          (_, _) => seerrSessionNotifications += 1,
        );
        final subLibrary = container.listen(
          libraryJellyfinSessionProvider,
          (_, _) => librarySessionNotifications += 1,
        );
        addTearDown(() {
          subSeed.close();
          subCrossLink.close();
          subSeerr.close();
          subLibrary.close();
        });

        // Emit 5 periodic VPN RX/TX byte telemetry ticks with unchanged bridge URL & status.
        for (int tick = 1; tick <= 5; tick += 1) {
          stubTunnelService.emit(
            settledTelemetry.copyWith(
              rxBytes: 1000 + (tick * 4096),
              txBytes: 500 + (tick * 1024),
              lastHandshakeAtUtc: DateTime.utc(2026, 12, 19, 12, 0, tick),
            ),
          );
          await tester.pump();
        }

        // Verify telemetry actually flowed into NetworkTransportNotifier while
        // triggering 0 cascade rebuilds in downstream session/resolver providers.
        expect(
          container.read(networkTransportProvider).telemetry.rxBytes,
          1000 + (5 * 4096),
        );
        expect(seedResolverNotifications, 0);
        expect(crossLinkNotifications, 0);
        expect(seerrSessionNotifications, 0);
        expect(librarySessionNotifications, 0);
        expect(castEventListenCount, 0);
      },
    );

    // Context: App cold-starts via OpenfinMobileBootstrap and capability.detail.credits is toggled OFF -> ON live.
    // Expected result: Both libraryFeatureFlagsProvider.isDetailCreditsEnabled and catalogueFeatureFlagsProvider.isDetailCreditsEnabled default to true and reactively mirror the live flag toggle.
    testWidgets(
      'bootstrap_capabilityDetailCreditsFlag_bridgesReactivelyToLibraryAndCatalogue',
      (WidgetTester tester) async {
        useViewport(tester, compactViewport);
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();

        await mountFrameOne(
          tester,
          localStore: localStore,
          secureStore: InMemorySecureKeyValueStore(),
        );

        final ProviderContainer container = readContainer(tester);
        expect(
          container.read(libraryFeatureFlagsProvider).isDetailCreditsEnabled,
          isTrue,
        );
        expect(
          container.read(catalogueFeatureFlagsProvider).isDetailCreditsEnabled,
          isTrue,
        );

        await tester.runAsync(() async {
          await container
              .read(featureFlagsProvider.notifier)
              .setFlag(
                flagId: FeatureFlagIds.capabilityDetailCredits,
                isEnabled: false,
              );
        });
        await tester.pump();

        expect(
          container.read(libraryFeatureFlagsProvider).isDetailCreditsEnabled,
          isFalse,
        );
        expect(
          container.read(catalogueFeatureFlagsProvider).isDetailCreditsEnabled,
          isFalse,
        );

        await tester.runAsync(() async {
          await container
              .read(featureFlagsProvider.notifier)
              .setFlag(
                flagId: FeatureFlagIds.capabilityDetailCredits,
                isEnabled: true,
              );
        });
        await tester.pump();

        expect(
          container.read(libraryFeatureFlagsProvider).isDetailCreditsEnabled,
          isTrue,
        );
        expect(
          container.read(catalogueFeatureFlagsProvider).isDetailCreditsEnabled,
          isTrue,
        );
      },
    );

    // Context: OpenfinMobileBootstrap cold-starts with default flags, user opts into capability.onboarding.phone_companion and starts a session, then the app enters AppLifecycleState.paused.
    // Expected result: capability.onboarding.phone_companion defaults to false on mobile with clean default state, and pausing tears down any active opt-in companion listener immediately.
    testWidgets(
      'bootstrap_phoneCompanionDefaultFalseAndAppPaused_tearsDownOptInSession',
      (WidgetTester tester) async {
        useViewport(tester, compactViewport);
        final FakeMobileCompanionOnboardingServerService companionServer =
            FakeMobileCompanionOnboardingServerService();
        addTearDown(companionServer.dispose);

        await mountFrameOne(
          tester,
          localStore: InMemoryKeyValueStore(),
          secureStore: InMemorySecureKeyValueStore(),
          companionOnboardingServerService: companionServer,
        );
        await tester.pumpAndSettle();

        final ProviderContainer container = readContainer(tester);
        final FeatureFlagsViewState flagsState = container.read(
          featureFlagsProvider,
        );
        expect(
          flagsState.isEffectiveEnabled(
            FeatureFlagIds.capabilityOnboardingPhoneCompanion,
          ),
          isFalse,
        );
        expect(flagsState.areAllDefaults, isTrue);

        // Opt-in enable Phone Companion on mobile and start pairing session.
        await tester.runAsync(
          () => container
              .read(featureFlagsProvider.notifier)
              .setFlag(
                flagId: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
                isEnabled: true,
              ),
        );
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

final class _StubTelemetryWireguardTunnelService
    implements WireguardTunnelService {
  final StreamController<WireguardTunnelTelemetry> _controller =
      StreamController<WireguardTunnelTelemetry>.broadcast();
  WireguardTunnelTelemetry _current = WireguardTunnelTelemetry.unconfigured;

  void emit(WireguardTunnelTelemetry telemetry) {
    _current = telemetry;
    if (!_controller.isClosed) {
      _controller.add(telemetry);
    }
  }

  Future<void> dispose() async {
    await _controller.close();
  }

  @override
  Stream<WireguardTunnelTelemetry> get telemetryStream => _controller.stream;

  @override
  WireguardTunnelTelemetry get currentTelemetry => _current;

  @override
  Future<ObjectResult<WireguardTunnelProfile>> parseConfig(
    ParseWireguardConfigRequest request,
  ) async {
    return ObjectResult<WireguardTunnelProfile>.failure(
      actionType: request.actionType,
      error: const OpenfinError(
        code: OpenfinErrorCodes.wireguardNativeEngineUnavailable,
        localizationKey:
            OpenfinErrorLocalizationKeys.wireguardNativeEngineUnavailable,
        technicalMessage: 'Not needed in telemetry stub.',
      ),
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> connectTunnel(
    ConnectWireguardTunnelRequest request,
  ) async {
    emit(
      WireguardTunnelTelemetry(
        status: WireguardConnectionStatus.connected,
        profileName: request.profile.profileName,
        peerEndpoint: request.profile.peerConfig.endpoint,
        clientTunnelAddresses: request.profile.interfaceConfig.addresses,
        lastHandshakeAtUtc: DateTime.utc(2026, 12, 19, 12),
        loopbackBridgeBaseUrl: 'http://127.0.0.1:45678/t/token123',
        registeredOriginsBySlot: request.allowedOriginsBySlot,
        rxBytes: 1000,
        txBytes: 500,
      ),
    );
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _current,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> reconnectTunnel(
    ReconnectWireguardTunnelRequest request,
  ) async {
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _current,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> notifyNetworkChanged(
    NotifyWireguardNetworkChangedRequest request,
  ) async {
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _current,
    );
  }

  @override
  Future<ActionResult> disconnectTunnel(
    DisconnectWireguardTunnelRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> updateAllowedOrigins(
    UpdateWireguardAllowedOriginsRequest request,
  ) async {
    emit(
      _current.copyWith(registeredOriginsBySlot: request.allowedOriginsBySlot),
    );
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _current,
    );
  }

  @override
  Future<ObjectResult<WireguardTunnelTelemetry>> getTelemetry(
    GetWireguardTunnelTelemetryRequest request,
  ) async {
    return ObjectResult<WireguardTunnelTelemetry>.success(
      actionType: request.actionType,
      data: _current,
    );
  }
}
