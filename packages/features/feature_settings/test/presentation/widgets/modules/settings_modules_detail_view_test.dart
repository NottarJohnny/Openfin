import 'package:feature_settings/feature_settings.dart';
import 'package:feature_settings/src/presentation/widgets/modules/settings_modules_detail_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('SettingsModulesDetailViewTest', () {
    List<FeatureFlagDefinition> buildDefinitions() {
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
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.capabilityVpnWireguardEnabled,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagCapabilityVpnWireguardEnabledTitle',
          descriptionKey: 'flagCapabilityVpnWireguardEnabledDescription',
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.playerFeatureCastVpnRelay,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagPlayerFeatureCastVpnRelayTitle',
          descriptionKey: 'flagPlayerFeatureCastVpnRelayDescription',
          dependsOnFlags: const <String>[
            FeatureFlagIds.playerFeatureCast,
            FeatureFlagIds.capabilityVpnWireguardEnabled,
          ],
        ),
      ];
    }

    Widget buildHarness({
      required Locale locale,
      required InMemoryKeyValueStore store,
      Key? scopeKey,
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
      return ProviderScope(
        key: scopeKey,
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(store),
          featureFlagDefinitionsProvider.overrideWithValue(buildDefinitions()),
          settingsSlotEntriesProvider(
            UiSlotIds.settingsModules,
          ).overrideWithValue(const <GlassSlotEntry>[]),
        ],
        child: MaterialApp(
          theme: darkTheme,
          locale: locale,
          supportedLocales: FeatureSettingsLocalizations.supportedLocales,
          localizationsDelegates:
              FeatureSettingsLocalizations.localizationsDelegates,
          home: const Scaffold(
            body: SizedBox(
              width: 800,
              height: 900,
              child: SettingsModulesDetailView(),
            ),
          ),
        ),
      );
    }

    // Context: SettingsModulesDetailView renders the Sections tab in English and then in French, and the user hot-toggles player.feature.cast_vpn_relay OFF and back ON live.
    // Expected result: Displays localized EN ("Cast over WireGuard VPN") and FR ("Diffusion via VPN WireGuard") titles & descriptions and updates featureFlagsProvider live on toggle.
    testWidgets('build_displaysCastVpnRelayFlagInEnAndFrAndHotTogglesLive', (
      WidgetTester tester,
    ) async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();

      await tester.pumpWidget(
        buildHarness(
          locale: const Locale('en'),
          store: store,
          scopeKey: const ValueKey<String>('en_scope'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('settings_modules_tab_sections')),
      );
      await tester.pumpAndSettle();

      final Finder relayTileFinder = find.byKey(
        const ValueKey<String>(
          'feature_flag_tile_${FeatureFlagIds.playerFeatureCastVpnRelay}',
        ),
      );
      await tester.scrollUntilVisible(
        relayTileFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Cast over WireGuard VPN'), findsOneWidget);
      expect(
        find.text(
          'Relay Jellyfin streams locally to Chromecast and AirPlay receivers while WireGuard VPN mode is active.',
        ),
        findsOneWidget,
      );

      final Finder relaySwitchFinder = find.descendant(
        of: relayTileFinder,
        matching: find.byType(Switch),
      );
      expect(tester.widget<Switch>(relaySwitchFinder).value, isTrue);

      // Hot-toggle OFF live.
      await tester.tap(relaySwitchFinder);
      await tester.pumpAndSettle();

      final ProviderContainer enContainer = ProviderScope.containerOf(
        tester.element(find.byType(SettingsModulesDetailView)),
      );
      expect(
        enContainer
            .read(featureFlagsProvider)
            .isEffectiveEnabled(FeatureFlagIds.playerFeatureCastVpnRelay),
        isFalse,
      );
      expect(tester.widget<Switch>(relaySwitchFinder).value, isFalse);

      // Switch to French on the same store and verify FR copy + persisted OFF state, then hot-toggle back ON.
      await tester.pumpWidget(
        buildHarness(
          locale: const Locale('fr'),
          store: store,
          scopeKey: const ValueKey<String>('fr_scope'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('settings_modules_tab_sections')),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        relayTileFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Diffusion via VPN WireGuard'), findsOneWidget);
      expect(
        find.text(
          'Relaie localement les flux Jellyfin vers les récepteurs Chromecast et AirPlay lorsque le mode VPN WireGuard est actif.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<Switch>(relaySwitchFinder).value, isFalse);

      // Hot-toggle back ON live.
      await tester.tap(relaySwitchFinder);
      await tester.pumpAndSettle();

      final ProviderContainer frContainer = ProviderScope.containerOf(
        tester.element(find.byType(SettingsModulesDetailView)),
      );
      expect(
        frContainer
            .read(featureFlagsProvider)
            .isEffectiveEnabled(FeatureFlagIds.playerFeatureCastVpnRelay),
        isTrue,
      );
      expect(tester.widget<Switch>(relaySwitchFinder).value, isTrue);
    });
  });
}
