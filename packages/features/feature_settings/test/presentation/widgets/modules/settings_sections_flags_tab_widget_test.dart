import 'package:feature_settings/feature_settings.dart';
import 'package:feature_settings/src/presentation/widgets/modules/settings_sections_flags_tab_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('SettingsSectionsFlagsTabWidgetTest', () {
    List<FeatureFlagDefinition> buildPlatformDefinitions() {
      return <FeatureFlagDefinition>[
        FeatureFlagDefinition(
          id: FeatureFlagIds.moduleSettings,
          scope: FeatureFlagScope.module,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagModuleSettingsTitle',
          descriptionKey: 'flagModuleSettingsDescription',
          isCoreRequired: true,
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.capabilityPlayerEnabled,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagCapabilityPlayerEnabledTitle',
          descriptionKey: 'flagCapabilityPlayerEnabledDescription',
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.playerFeatureCast,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagPlayerFeatureCastTitle',
          descriptionKey: 'flagPlayerFeatureCastDescription',
          dependsOnFlags: const <String>[
            FeatureFlagIds.capabilityPlayerEnabled,
          ],
          supportedPlatforms: OpenfinAppPlatform.mobileOnly,
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.playerFeatureCastVpnRelay,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagPlayerFeatureCastVpnRelayTitle',
          descriptionKey: 'flagPlayerFeatureCastVpnRelayDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.playerFeatureCast],
          supportedPlatforms: OpenfinAppPlatform.mobileOnly,
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.tvFeatureOverscanSafeArea,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagTvOverscanSafeAreaTitle',
          descriptionKey: 'flagTvOverscanSafeAreaDescription',
          supportedPlatforms: OpenfinAppPlatform.tvOnly,
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.tvFeatureCollapsibleNavigationRail,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagTvCollapsibleNavigationRailTitle',
          descriptionKey: 'flagTvCollapsibleNavigationRailDescription',
          supportedPlatforms: OpenfinAppPlatform.tvOnly,
        ),
      ];
    }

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
            buildPlatformDefinitions(),
          ),
          settingsSlotEntriesProvider(
            UiSlotIds.settingsModules,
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
              child: SettingsSectionsFlagsTabWidget(),
            ),
          ),
        ),
      );
    }

    // Context: SettingsSectionsFlagsTabWidget renders with openfinAppPlatformProvider overridden to OpenfinAppPlatform.tv.
    // Expected result: Displays tv.feature.overscan_safe_area and tv.feature.collapsible_navigation_rail while hiding mobileOnly Cast flags.
    testWidgets('build_tvPlatform_showsTvFlagsAndHidesMobileCastFlags', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          platform: OpenfinAppPlatform.tv,
          store: InMemoryKeyValueStore(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey<String>(
            'feature_flag_tile_${FeatureFlagIds.tvFeatureOverscanSafeArea}',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>(
            'feature_flag_tile_${FeatureFlagIds.tvFeatureCollapsibleNavigationRail}',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>(
            'feature_flag_tile_${FeatureFlagIds.playerFeatureCast}',
          ),
        ),
        findsNothing,
      );
      expect(
        find.byKey(
          const ValueKey<String>(
            'feature_flag_tile_${FeatureFlagIds.playerFeatureCastVpnRelay}',
          ),
        ),
        findsNothing,
      );
    });

    // Context: SettingsSectionsFlagsTabWidget renders with openfinAppPlatformProvider set to OpenfinAppPlatform.mobile.
    // Expected result: Displays mobileOnly Cast flags while completely hiding TV-only flags.
    testWidgets('build_mobilePlatform_showsMobileCastFlagsAndHidesTvFlags', (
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
        find.byKey(
          const ValueKey<String>(
            'feature_flag_tile_${FeatureFlagIds.playerFeatureCast}',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>(
            'feature_flag_tile_${FeatureFlagIds.playerFeatureCastVpnRelay}',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>(
            'feature_flag_tile_${FeatureFlagIds.tvFeatureOverscanSafeArea}',
          ),
        ),
        findsNothing,
      );
      expect(
        find.byKey(
          const ValueKey<String>(
            'feature_flag_tile_${FeatureFlagIds.tvFeatureCollapsibleNavigationRail}',
          ),
        ),
        findsNothing,
      );
    });

    // Context: Storage contains a stale persisted override for a mobileOnly flag while running on TV with all TV-visible flags at their defaults.
    // Expected result: featureFlagsProvider.areAllDefaults remains true and the Reset to Defaults button stays disabled.
    testWidgets('areAllDefaults_staleOutOfPlatformOverride_remainsTrue', (
      WidgetTester tester,
    ) async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore(
        initialEntries: const <String, String>{
          OpenfinStorageKeys.featureFlags:
              '{"${FeatureFlagIds.playerFeatureCast}": false}',
        },
      );

      await tester.pumpWidget(
        buildHarness(platform: OpenfinAppPlatform.tv, store: store),
      );
      await tester.pumpAndSettle();

      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsSectionsFlagsTabWidget)),
      );
      expect(container.read(featureFlagsProvider).areAllDefaults, isTrue);

      final GlassActionButtonWidget resetButton = tester
          .widget<GlassActionButtonWidget>(
            find.byKey(const ValueKey<String>('reset_feature_flags_button')),
          );
      expect(resetButton.onPressed, isNull);
    });
  });
}
