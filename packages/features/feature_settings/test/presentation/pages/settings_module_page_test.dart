import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('SettingsModulePageTest', () {
    Widget buildHarness({
      required Size viewportSize,
      String? initialCategoryId,
      InMemoryKeyValueStore? store,
      List<GlassSlotEntry> integrationsSlotEntries = const <GlassSlotEntry>[],
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return ProviderScope(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(
            store ?? InMemoryKeyValueStore(),
          ),
          settingsSlotEntriesProvider(
            UiSlotIds.settingsIntegrations,
          ).overrideWithValue(integrationsSlotEntries),
        ],
        child: MediaQuery(
          data: MediaQueryData(size: viewportSize),
          child: MaterialApp(
            theme: darkTheme,
            locale: const Locale('en'),
            supportedLocales: FeatureSettingsLocalizations.supportedLocales,
            localizationsDelegates:
                FeatureSettingsLocalizations.localizationsDelegates,
            home: Scaffold(
              body: GlassAmbientBackdropWidget(
                child: SettingsModulePage(
                  requestedLocaleTag: 'en',
                  initialCategoryId: initialCategoryId,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Context: SettingsModulePage renders on a compact portrait viewport (390x844) without a deep-link category.
    // Expected result: Displays the Master category list first; tapping a category opens the full-screen Detail pane with a Back button returning to Master.
    testWidgets(
      'build_compactViewport_navigatesBetweenMasterListAndDetailPane',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildHarness(viewportSize: const Size(390, 844)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Appearance & Language'), findsOneWidget);
        expect(find.text('Modules & Feature Flags'), findsOneWidget);
        expect(find.text('Back'), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_integrations')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Back'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('seerr_integration_section_card')),
          findsOneWidget,
        );

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();

        expect(find.text('Appearance & Language'), findsOneWidget);
        expect(find.text('Back'), findsNothing);
      },
    );

    // Context: SettingsModulePage renders on a compact viewport with initialCategoryId set to integrations (simulating /settings/integrations deep link).
    // Expected result: Opens the Integrations Detail pane directly with its empty state when no connector sections are registered, or displays injected sections when populated.
    testWidgets(
      'build_deepLinkIntegrations_opensDetailDirectlyAndRendersPopulatedSlot',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildHarness(
            viewportSize: const Size(390, 844),
            initialCategoryId: OpenfinSettingsCategoryIds.integrations,
            integrationsSlotEntries: <GlassSlotEntry>[
              GlassSlotEntry(
                id: 'jellyfin_connector',
                title: 'Jellyfin Server',
                priority: 10,
                builder: (BuildContext context) =>
                    const Text('Jellyfin Connection Section'),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Back'), findsOneWidget);
        expect(find.text('Jellyfin Connection Section'), findsOneWidget);
        expect(find.text('No Integrations Installed Yet'), findsNothing);
      },
    );

    // Context: SettingsModulePage renders on a landscape expanded viewport (1200x800) and the user toggles Glass Surface Gallery ON in Modules & Feature Flags, then views Appearance & Language.
    // Expected result: Master and Detail panes render side-by-side (<= 2 BackdropFilter layers), and toggling Glass Surface Gallery live injects the gallery into the settings.appearance slot.
    testWidgets(
      'toggleGlassSurfaceGallery_landscapeSplitView_updatesAppearanceSlotLive',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildHarness(viewportSize: const Size(1200, 800)),
        );
        await tester.pumpAndSettle();

        // Both Master categories and Appearance Detail are visible side-by-side.
        expect(find.text('Modules & Feature Flags'), findsOneWidget);
        expect(find.text('Language'), findsOneWidget);
        expect(find.byType(GlassSurfaceGallerySectionWidget), findsNothing);

        // Enforce GPU blur budget on Settings split panes (<= 2 BackdropFilter layers).
        expect(
          find.byType(BackdropFilter).evaluate().length,
          lessThanOrEqualTo(2),
        );

        // Navigate to Modules & Feature Flags and verify Settings is core-locked.
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_modules')),
        );
        await tester.pumpAndSettle();

        final Switch settingsSwitch = tester.widget<Switch>(
          find.byKey(
            const ValueKey<String>(
              'feature_flag_switch_${FeatureFlagIds.moduleSettings}',
            ),
          ),
        );
        expect(settingsSwitch.value, isTrue);
        expect(settingsSwitch.onChanged, isNull);

        // Enable the experimental Glass Surface Gallery section live.
        final Finder gallerySwitchFinder = find.byKey(
          const ValueKey<String>(
            'feature_flag_switch_${FeatureFlagIds.sectionSettingsGlassGallery}',
          ),
        );
        await tester.ensureVisible(gallerySwitchFinder);
        await tester.tap(gallerySwitchFinder);
        await tester.pumpAndSettle();

        // Switch back to Appearance & Language and confirm the slot now renders the gallery.
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_appearance')),
        );
        await tester.pumpAndSettle();

        final Finder appearanceListView = find.byType(Scrollable).last;
        await tester.scrollUntilVisible(
          find.byType(GlassSurfaceGallerySectionWidget),
          300,
          scrollable: appearanceListView,
        );
        expect(find.byType(GlassSurfaceGallerySectionWidget), findsOneWidget);
      },
    );
  });
}
