import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';
import 'package:openfin_mobile/src/app/openfin_mobile_app.dart';
import 'package:openfin_mobile/src/module/mobile_module_catalog.dart';
import 'package:openfin_mobile/src/module/mobile_module_registry_provider.dart';

void main() {
  group('OpenfinMobileAppTest', () {
    Widget buildApp({
      required InMemoryKeyValueStore store,
      Locale locale = const Locale('en'),
      Key? scopeKey,
    }) {
      final ModuleRegistry moduleRegistry = MobileModuleCatalog.buildRegistry();
      return ProviderScope(
        key: scopeKey,
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(store),
          mobileModuleRegistryProvider.overrideWithValue(moduleRegistry),
          featureFlagDefinitionsProvider.overrideWithValue(
            moduleRegistry.registeredFeatureFlags,
          ),
        ],
        child: OpenfinMobileApp(locale: locale),
      );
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

    // Context: OpenfinMobileApp launches with default flags on an unconfigured device.
    // Expected result: Floating Glass Dock populates Catalogue, Library, and Settings in canonical order; Catalogue shows Seerr unconfigured state and tapping "Open Integrations" navigates directly to Settings -> Integrations.
    testWidgets(
      'startup_defaultFlags_populatesDynamicDockAndRoutesUnconfiguredCtaToIntegrations',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        await tester.pumpWidget(buildApp(store: store));
        await tester.pumpAndSettle();

        expect(readDockLabels(tester), <String>[
          'Catalogue',
          'Library',
          'Settings',
        ]);
        expect(find.text('Seerr is not configured'), findsOneWidget);
        expect(find.text('Open Integrations'), findsOneWidget);

        await tester.tap(find.text('Open Integrations'));
        await tester.pumpAndSettle();

        expect(find.byType(SettingsModulePage), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('settings_integrations_tab_bar')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>(
              'network_transport_integration_section_card',
            ),
          ),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_${SettingsModuleManifest.jellyfinIntegrationSectionId}',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('jellyfin_integration_section_card'),
          ),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_${SettingsModuleManifest.seerrIntegrationSectionId}',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('seerr_integration_section_card')),
          findsOneWidget,
        );
      },
    );

    // Context: User opens Settings -> Modules & Feature Flags and toggles Library OFF, then back ON.
    // Expected result: Library immediately disappears from the Floating Glass Dock without restart and reappears in its canonical second position when re-enabled.
    testWidgets('toggleModuleFlag_libraryOffAndOn_updatesFloatingGlassDockLive', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      await tester.pumpWidget(buildApp(store: store));
      await tester.pumpAndSettle();

      // Navigate to Settings via the dock icon, then open Modules & Feature Flags.
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('settings_category_modules')),
      );
      await tester.pumpAndSettle();

      final Finder librarySwitch = find.byKey(
        const ValueKey<String>(
          'feature_flag_switch_${FeatureFlagIds.moduleLibrary}',
        ),
      );
      await tester.ensureVisible(librarySwitch);
      await tester.tap(librarySwitch);
      await tester.pumpAndSettle();

      expect(readDockLabels(tester), <String>['Catalogue', 'Settings']);

      await tester.tap(librarySwitch);
      await tester.pumpAndSettle();

      expect(readDockLabels(tester), <String>[
        'Catalogue',
        'Library',
        'Settings',
      ]);
    });

    // Context: User disables Catalogue and Library in Settings and then attempts to navigate to disabled route /library.
    // Expected result: Floating Glass Dock shrinks smoothly to a single Settings pill with zero errors, and navigating to /library redirects cleanly back to /settings.
    testWidgets(
      'disableAllNonCoreModules_andNavigateToDisabledRoute_showsSingleSettingsDockAndRedirects',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        await tester.pumpWidget(buildApp(store: store));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_modules')),
        );
        await tester.pumpAndSettle();

        for (final String flagId in const <String>[
          FeatureFlagIds.moduleCatalogue,
          FeatureFlagIds.moduleLibrary,
        ]) {
          final Finder flagSwitch = find.byKey(
            ValueKey<String>('feature_flag_switch_$flagId'),
          );
          await tester.ensureVisible(flagSwitch);
          await tester.tap(flagSwitch);
          await tester.pumpAndSettle();
        }

        expect(readDockLabels(tester), <String>['Settings']);

        // Attempt direct navigation to disabled route `/library`.
        final BuildContext settingsContext = tester.element(
          find.byType(SettingsModulePage),
        );
        GoRouter.of(settingsContext).go(OpenfinRoutePaths.library);
        await tester.pumpAndSettle();

        expect(find.byType(SettingsModulePage), findsOneWidget);
        expect(find.text('Jellyfin is not configured'), findsNothing);
      },
    );

    // Context: User switches Language to Français and disables Library in Settings, then restarts the app sharing the same LocalKeyValueStore.
    // Expected result: Dock labels immediately update to French (`Catalogue`, `Bibliothèque`, `Paramètres`), and after restart Library stays disabled while the app launches in French.
    testWidgets(
      'switchLanguageAndFlags_frenchAndLibraryOff_updatesLiveAndPersistsAcrossRestart',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore sharedStore = InMemoryKeyValueStore();
        await tester.pumpWidget(
          buildApp(
            store: sharedStore,
            scopeKey: const ValueKey<String>('session_1'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();

        // Switch Language live to Français in Appearance & Language -> Language tab.
        await tester.tap(
          find.byKey(
            const ValueKey<String>('settings_appearance_tab_language'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Français'));
        await tester.pumpAndSettle();

        expect(readDockLabels(tester), <String>[
          'Catalogue',
          'Bibliothèque',
          'Paramètres',
        ]);
        expect(find.text('Modules et drapeaux'), findsOneWidget);

        // Disable Library in Modules & Feature Flags.
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_modules')),
        );
        await tester.pumpAndSettle();

        final Finder librarySwitch = find.byKey(
          const ValueKey<String>(
            'feature_flag_switch_${FeatureFlagIds.moduleLibrary}',
          ),
        );
        await tester.ensureVisible(librarySwitch);
        await tester.tap(librarySwitch);
        await tester.pumpAndSettle();

        expect(readDockLabels(tester), <String>['Catalogue', 'Paramètres']);

        // Simulate full app restart with a new ProviderScope backed by the same store.
        await tester.pumpWidget(
          buildApp(
            store: sharedStore,
            scopeKey: const ValueKey<String>('session_2'),
          ),
        );
        await tester.pumpAndSettle();

        expect(readDockLabels(tester), <String>['Catalogue', 'Paramètres']);
        expect(find.text("Seerr n'est pas configuré"), findsOneWidget);
      },
    );

    // Context: OpenfinMobileApp rebuilds due to a non-theme update (language switch) and then due to a theme preference update (Reduced Transparency).
    // Expected result: Memoizes and reuses the exact same lightTheme and darkTheme ThemeData instances across non-theme rebuilds, and rebuilds fresh ThemeData only when OpenfinThemePreferences changes.
    testWidgets(
      'build_nonThemeRebuildVsThemeChange_memoizesThemeDataInstances',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        await tester.pumpWidget(buildApp(store: store));
        await tester.pumpAndSettle();

        final MaterialApp initialMaterialApp = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        final ThemeData? initialLightTheme = initialMaterialApp.theme;
        final ThemeData? initialDarkTheme = initialMaterialApp.darkTheme;
        expect(initialLightTheme, isNotNull);
        expect(initialDarkTheme, isNotNull);

        // Trigger a non-theme rebuild by switching language to French.
        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(OpenfinMobileApp)),
        );
        await tester.runAsync(
          () => container
              .read(languagePreferenceProvider.notifier)
              .updateLanguagePreference(OpenfinLanguagePreference.french),
        );
        await tester.pumpAndSettle();

        final MaterialApp afterLanguageMaterialApp = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(
          identical(afterLanguageMaterialApp.theme, initialLightTheme),
          isTrue,
        );
        expect(
          identical(afterLanguageMaterialApp.darkTheme, initialDarkTheme),
          isTrue,
        );

        // Now change a theme preference -> memoized ThemeData must regenerate.
        await tester.runAsync(
          () => container
              .read(themePreferencesProvider.notifier)
              .updateReducedTransparency(true),
        );
        await tester.pumpAndSettle();

        final MaterialApp afterThemeMaterialApp = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(
          identical(afterThemeMaterialApp.theme, initialLightTheme),
          isFalse,
        );
        expect(
          identical(afterThemeMaterialApp.darkTheme, initialDarkTheme),
          isFalse,
        );
      },
    );
  });
}
