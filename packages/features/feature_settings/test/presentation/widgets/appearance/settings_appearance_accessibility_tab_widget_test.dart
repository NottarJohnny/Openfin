import 'package:feature_settings/feature_settings.dart';
import 'package:feature_settings/src/presentation/widgets/appearance/settings_appearance_accessibility_tab_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('SettingsAppearanceAccessibilityTabWidgetTest', () {
    Widget buildHarness({
      required OpenfinAppPlatform platform,
      required InMemoryKeyValueStore store,
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
      return ProviderScope(
        overrides: [
          openfinAppPlatformProvider.overrideWithValue(platform),
          localKeyValueStoreProvider.overrideWithValue(store),
          featureFlagDefinitionsProvider.overrideWithValue(
            SettingsModuleManifest.buildDescriptor().featureFlags,
          ),
          settingsSlotEntriesProvider(
            UiSlotIds.settingsAppearance,
          ).overrideWithValue(const <GlassSlotEntry>[]),
        ],
        child: MaterialApp(
          theme: darkTheme,
          locale: const Locale('en'),
          supportedLocales: FeatureSettingsLocalizations.supportedLocales,
          localizationsDelegates:
              FeatureSettingsLocalizations.localizationsDelegates,
          home: const Scaffold(
            body: SizedBox(
              width: 800,
              height: 900,
              child: SettingsAppearanceAccessibilityTabWidget(),
            ),
          ),
        ),
      );
    }

    // Context: SettingsAppearanceAccessibilityTabWidget renders with openfinAppPlatformProvider set to OpenfinAppPlatform.tv and the user toggles the TV Overscan Safe Area switch.
    // Expected result: Displays the TV Overscan Safe Area toggle initialized to true and immediately updates tv.feature.overscan_safe_area in featureFlagsProvider live.
    testWidgets('build_tvPlatform_showsOverscanToggleAndUpdatesFlagLive', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          platform: OpenfinAppPlatform.tv,
          store: InMemoryKeyValueStore(),
        ),
      );
      await tester.pumpAndSettle();

      final Finder overscanTileFinder = find.byKey(
        const ValueKey<String>('tv_overscan_safe_area_switch_tile'),
      );
      expect(overscanTileFinder, findsOneWidget);
      expect(find.text('TV Overscan Safe Area'), findsOneWidget);

      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsAppearanceAccessibilityTabWidget)),
      );
      expect(
        container
            .read(featureFlagsProvider)
            .isEffectiveEnabled(FeatureFlagIds.tvFeatureOverscanSafeArea),
        isTrue,
      );

      // Toggle OFF live.
      await tester.tap(overscanTileFinder);
      await tester.pumpAndSettle();

      expect(
        container
            .read(featureFlagsProvider)
            .isEffectiveEnabled(FeatureFlagIds.tvFeatureOverscanSafeArea),
        isFalse,
      );

      // Toggle back ON live.
      await tester.tap(overscanTileFinder);
      await tester.pumpAndSettle();

      expect(
        container
            .read(featureFlagsProvider)
            .isEffectiveEnabled(FeatureFlagIds.tvFeatureOverscanSafeArea),
        isTrue,
      );
    });

    // Context: SettingsAppearanceAccessibilityTabWidget renders with openfinAppPlatformProvider set to OpenfinAppPlatform.mobile.
    // Expected result: Keeps Reduced Transparency visible while completely hiding the TV-only Overscan Safe Area toggle.
    testWidgets('build_mobilePlatform_hidesTvOverscanToggle', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          platform: OpenfinAppPlatform.mobile,
          store: InMemoryKeyValueStore(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('reduced_transparency_switch_tile')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('tv_overscan_safe_area_switch_tile')),
        findsNothing,
      );
      expect(find.text('TV Overscan Safe Area'), findsNothing);
    });
  });
}
