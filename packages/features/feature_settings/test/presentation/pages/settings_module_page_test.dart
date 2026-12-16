import 'package:feature_settings/feature_settings.dart';
import 'package:feature_settings/src/presentation/widgets/navigation/settings_category_list_widget.dart';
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
      String? initialIntegrationTab,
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
                  initialIntegrationTab: initialIntegrationTab,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Context: SettingsModulePage renders on a compact portrait viewport (390x844) without a deep-link category.
    // Expected result: Displays the Master category list first; tapping a category opens the full-screen Detail pane with a Back button returning to Master.
    testWidgets('build_compactViewport_navigatesBetweenMasterListAndDetailPane', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildHarness(viewportSize: const Size(390, 844)));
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
        find.byKey(const ValueKey<String>('settings_integrations_tab_bar')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('network_transport_integration_section_card'),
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

      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();

      expect(find.text('Appearance & Language'), findsOneWidget);
      expect(find.text('Back'), findsNothing);
    });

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
        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_jellyfin_connector',
            ),
          ),
        );
        await tester.pumpAndSettle();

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

        // Both Master categories and Appearance Detail (Theme tab by default) are visible side-by-side.
        expect(find.text('Modules & Feature Flags'), findsOneWidget);
        expect(find.text('Theme Mode'), findsOneWidget);
        expect(find.byType(GlassSurfaceGallerySectionWidget), findsNothing);

        // Enforce GPU blur budget on Settings split panes (<= 2 BackdropFilter layers).
        expect(
          find.byType(BackdropFilter).evaluate().length,
          lessThanOrEqualTo(2),
        );

        // Navigate to Modules & Feature Flags and verify Settings is core-locked in the Modules tab.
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

        // Switch to the Sections tab and enable the experimental Glass Surface Gallery section live.
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_modules_tab_sections')),
        );
        await tester.pumpAndSettle();

        final Finder gallerySwitchFinder = find.byKey(
          const ValueKey<String>(
            'feature_flag_switch_${FeatureFlagIds.sectionSettingsGlassGallery}',
          ),
        );
        await tester.ensureVisible(gallerySwitchFinder);
        await tester.tap(gallerySwitchFinder);
        await tester.pumpAndSettle();

        // Switch back to Appearance & Language -> Accessibility tab and confirm the slot now renders the gallery.
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_appearance')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            const ValueKey<String>('settings_appearance_tab_accessibility'),
          ),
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

    // Context: User switches Language live from English to Français inside Appearance & Language -> Language tab.
    // Expected result: All Settings pill tabs across Appearance & Language, Modules & Feature Flags, and UI Components immediately update to French, and switching back to English restores English labels.
    testWidgets('switchLanguage_enToFr_updatesAllSettingsTabsLive', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
          ],
          child: Consumer(
            builder: (BuildContext context, WidgetRef ref, Widget? _) {
              final OpenfinLanguagePreference languagePreference = ref
                  .watch(languagePreferenceProvider)
                  .preference;
              final Locale activeLocale = switch (languagePreference) {
                OpenfinLanguagePreference.french => const Locale('fr'),
                OpenfinLanguagePreference.english ||
                OpenfinLanguagePreference.system => const Locale('en'),
              };
              return MediaQuery(
                data: const MediaQueryData(size: Size(1200, 800)),
                child: MaterialApp(
                  theme: darkTheme,
                  locale: activeLocale,
                  supportedLocales:
                      FeatureSettingsLocalizations.supportedLocales,
                  localizationsDelegates:
                      FeatureSettingsLocalizations.localizationsDelegates,
                  home: Scaffold(
                    body: GlassAmbientBackdropWidget(
                      child: SettingsModulePage(
                        requestedLocaleTag: activeLocale.languageCode,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Appearance -> Language tab and switch to Français.
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_appearance_tab_language')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Language'), findsWidgets);

      await tester.tap(find.text('Français'));
      await tester.pumpAndSettle();

      // Verify Appearance tabs updated to French.
      expect(find.text('Langue'), findsWidgets);
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_appearance_tab_theme')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Thème'), findsOneWidget);
      await tester.tap(
        find.byKey(
          const ValueKey<String>('settings_appearance_tab_accessibility'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Accessibilité'), findsOneWidget);

      // Verify Modules & Feature Flags tabs updated to French.
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_category_modules')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Modules'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_modules_tab_sections')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sections'), findsOneWidget);

      // Verify UI Components tabs updated to French.
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_category_components')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Général'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_components_tab_library')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bibliothèque'), findsOneWidget);
      await tester.tap(
        find.byKey(
          const ValueKey<String>('settings_components_tab_media_detail'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fiche média'), findsOneWidget);

      // Switch back to English and verify live restoration.
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_category_appearance')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_appearance_tab_language')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(find.text('Language'), findsWidgets);
      expect(find.text('Appearance & Language'), findsOneWidget);
    });

    // Context: SettingsModulePage renders on a landscape split viewport (1200x800).
    // Expected result: SettingsCategoryListWidget renders GlassNavigationPillTileWidget items without any GlassSectionHeaderWidget, subtitles, or trailing chevrons, and SettingsAppearanceThemeTabWidget renders a pill GlassSegmentedControlWidget<OpenfinThemeMode>.
    testWidgets(
      'build_harmonizedSettingsChrome_rendersPillCategoriesAndPillThemeModeControl',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildHarness(viewportSize: const Size(1200, 800)),
        );
        await tester.pumpAndSettle();

        final Finder categoryListFinder = find.byType(
          SettingsCategoryListWidget,
        );
        expect(categoryListFinder, findsOneWidget);

        // Master category list uses GlassNavigationPillTileWidget with no section header or chevrons.
        expect(
          find.descendant(
            of: categoryListFinder,
            matching: find.byType(GlassNavigationPillTileWidget),
          ),
          findsNWidgets(5),
        );
        expect(
          find.descendant(
            of: categoryListFinder,
            matching: find.byType(GlassSectionHeaderWidget),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: categoryListFinder,
            matching: find.byIcon(Icons.chevron_right_rounded),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: categoryListFinder,
            matching: find.byIcon(Icons.chevron_right),
          ),
          findsNothing,
        );
        // Each pill tile renders exactly one single-line Text (no subtitles).
        expect(
          find.descendant(of: categoryListFinder, matching: find.byType(Text)),
          findsNWidgets(5),
        );

        // Theme Mode selector in Appearance -> Theme uses full pill geometry with auto-collapse.
        final GlassSegmentedControlWidget<OpenfinThemeMode> themeModeControl =
            tester.widget<GlassSegmentedControlWidget<OpenfinThemeMode>>(
              find.byKey(const ValueKey<String>('theme_mode_control')),
            );
        expect(themeModeControl.isPill, isTrue);
        expect(themeModeControl.autoCollapseInactiveLabels, isTrue);
      },
    );

    // Context: SettingsModulePage is already mounted on Integrations -> Seerr and then Appearance & Language when initialIntegrationTab updates to 'network'.
    // Expected result: didUpdateWidget re-selects the Integrations category and opens Tab #1 (Network & VPN) both across category switches and in-place sub-tab switches.
    testWidgets(
      'didUpdateWidget_initialIntegrationTabUpdatesToNetwork_reselectsIntegrationsNetworkVpnTab',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore sharedStore = InMemoryKeyValueStore();

        await tester.pumpWidget(
          buildHarness(
            viewportSize: const Size(1200, 800),
            initialCategoryId: OpenfinSettingsCategoryIds.integrations,
            store: sharedStore,
          ),
        );
        await tester.pumpAndSettle();

        // User manually selects the Seerr tab inside Integrations, then switches to Appearance & Language.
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

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_appearance')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Theme Mode'), findsOneWidget);

        // Deep link updates initialIntegrationTab to 'network' while initialCategoryId remains 'integrations'.
        await tester.pumpWidget(
          buildHarness(
            viewportSize: const Size(1200, 800),
            initialCategoryId: OpenfinSettingsCategoryIds.integrations,
            initialIntegrationTab:
                OpenfinRoutePaths.settingsIntegrationsNetworkTabValue,
            store: sharedStore,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>(
              'network_transport_integration_section_card',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('seerr_integration_section_card')),
          findsNothing,
        );

        // User switches manually to Seerr while Integrations stays mounted, then initialIntegrationTab transitions null -> 'network'.
        await tester.pumpWidget(
          buildHarness(
            viewportSize: const Size(1200, 800),
            initialCategoryId: OpenfinSettingsCategoryIds.integrations,
            store: sharedStore,
          ),
        );
        await tester.pumpAndSettle();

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

        await tester.pumpWidget(
          buildHarness(
            viewportSize: const Size(1200, 800),
            initialCategoryId: OpenfinSettingsCategoryIds.integrations,
            initialIntegrationTab:
                OpenfinRoutePaths.settingsIntegrationsNetworkTabValue,
            store: sharedStore,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>(
              'network_transport_integration_section_card',
            ),
          ),
          findsOneWidget,
        );
      },
    );
  });
}
