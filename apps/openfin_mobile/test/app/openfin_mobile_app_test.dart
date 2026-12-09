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
    // Expected result: Floating Glass Dock populates Catalogue, Movies, Series, and Settings in canonical order; Catalogue shows Seerr unconfigured state and tapping "Configure in Settings" navigates directly to Settings -> Integrations.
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
          'Movies',
          'Series',
          'Settings',
        ]);
        expect(find.text('Seerr Server Not Configured'), findsOneWidget);
        expect(find.text('Configure in Settings'), findsOneWidget);

        await tester.tap(find.text('Configure in Settings'));
        await tester.pumpAndSettle();

        expect(find.byType(SettingsModulePage), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('seerr_integration_section_card')),
          findsOneWidget,
        );
      },
    );

    // Context: User opens Settings -> Modules & Feature Flags and toggles Movies OFF, then back ON.
    // Expected result: Movies immediately disappears from the Floating Glass Dock without restart and reappears in its canonical second position when re-enabled.
    testWidgets('toggleModuleFlag_moviesOffAndOn_updatesFloatingGlassDockLive', (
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

      final Finder moviesSwitch = find.byKey(
        const ValueKey<String>(
          'feature_flag_switch_${FeatureFlagIds.moduleMovies}',
        ),
      );
      await tester.ensureVisible(moviesSwitch);
      await tester.tap(moviesSwitch);
      await tester.pumpAndSettle();

      expect(readDockLabels(tester), <String>[
        'Catalogue',
        'Series',
        'Settings',
      ]);

      await tester.tap(moviesSwitch);
      await tester.pumpAndSettle();

      expect(readDockLabels(tester), <String>[
        'Catalogue',
        'Movies',
        'Series',
        'Settings',
      ]);
    });

    // Context: User disables Catalogue, Movies, and Series in Settings and then attempts to navigate to disabled route /movies.
    // Expected result: Floating Glass Dock shrinks smoothly to a single Settings pill with zero errors, and navigating to /movies redirects cleanly back to /settings.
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
          FeatureFlagIds.moduleMovies,
          FeatureFlagIds.moduleSeries,
        ]) {
          final Finder flagSwitch = find.byKey(
            ValueKey<String>('feature_flag_switch_$flagId'),
          );
          await tester.ensureVisible(flagSwitch);
          await tester.tap(flagSwitch);
          await tester.pumpAndSettle();
        }

        expect(readDockLabels(tester), <String>['Settings']);

        // Attempt direct navigation to disabled route `/movies`.
        final BuildContext settingsContext = tester.element(
          find.byType(SettingsModulePage),
        );
        GoRouter.of(settingsContext).go(OpenfinRoutePaths.movies);
        await tester.pumpAndSettle();

        expect(find.byType(SettingsModulePage), findsOneWidget);
        expect(find.text('Jellyfin Server Not Configured'), findsNothing);
      },
    );

    // Context: User disables Series and switches Language to Français in Settings, then restarts the app sharing the same LocalKeyValueStore.
    // Expected result: Dock labels and Settings strings immediately update to French, and after restart Series stays disabled while the app launches in French.
    testWidgets(
      'switchLanguageAndFlags_frenchAndSeriesOff_updatesLiveAndPersistsAcrossRestart',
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

        // Switch Language live to Français in Appearance & Language.
        await tester.tap(find.text('Français'));
        await tester.pumpAndSettle();

        expect(readDockLabels(tester), <String>[
          'Catalogue',
          'Films',
          'Séries',
          'Paramètres',
        ]);
        expect(find.text('Modules et drapeaux'), findsOneWidget);

        // Disable Series in Modules & Feature Flags.
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_modules')),
        );
        await tester.pumpAndSettle();

        final Finder seriesSwitch = find.byKey(
          const ValueKey<String>(
            'feature_flag_switch_${FeatureFlagIds.moduleSeries}',
          ),
        );
        await tester.ensureVisible(seriesSwitch);
        await tester.tap(seriesSwitch);
        await tester.pumpAndSettle();

        expect(readDockLabels(tester), <String>[
          'Catalogue',
          'Films',
          'Paramètres',
        ]);

        // Simulate full app restart with a new ProviderScope backed by the same store.
        await tester.pumpWidget(
          buildApp(
            store: sharedStore,
            scopeKey: const ValueKey<String>('session_2'),
          ),
        );
        await tester.pumpAndSettle();

        expect(readDockLabels(tester), <String>[
          'Catalogue',
          'Films',
          'Paramètres',
        ]);
        expect(find.text('Serveur Seerr non configuré'), findsOneWidget);
      },
    );
  });
}
