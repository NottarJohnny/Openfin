import 'package:feature_settings/feature_settings.dart';
import 'package:feature_settings/src/presentation/widgets/components/settings_components_media_detail_tab_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('SettingsComponentsMediaDetailTabWidgetTest', () {
    Widget buildHarness(ProviderContainer container) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: darkTheme,
          locale: const Locale('en'),
          supportedLocales: FeatureSettingsLocalizations.supportedLocales,
          localizationsDelegates:
              FeatureSettingsLocalizations.localizationsDelegates,
          home: const Scaffold(
            body: GlassDockInsetScope(
              bottomInset: 84,
              child: SettingsComponentsMediaDetailTabWidget(),
            ),
          ),
        ),
      );
    }

    // Context: Settings -> UI Components -> Media Detail tab is mounted with capability.detail.trailers enabled.
    // Expected result: Renders an interactive Background Trailer Autoplay switch that toggles detail.feature.background_trailer_autoplay live.
    testWidgets(
      'trailerAutoplaySwitch_capabilityEnabled_isInteractiveAndTogglesLive',
      (WidgetTester tester) async {
        final ProviderContainer container = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(buildHarness(container));
        await tester.pumpAndSettle();

        final Finder switchTileFinder = find.byKey(
          const ValueKey<String>(
            'settings_media_detail_background_trailer_autoplay_switch',
          ),
        );
        expect(switchTileFinder, findsOneWidget);

        GlassSwitchTileWidget switchTile = tester.widget<GlassSwitchTileWidget>(
          switchTileFinder,
        );
        expect(switchTile.value, isTrue);
        expect(switchTile.onChanged, isNotNull);

        await tester.tap(switchTileFinder);
        await tester.pumpAndSettle();

        switchTile = tester.widget<GlassSwitchTileWidget>(switchTileFinder);
        expect(switchTile.value, isFalse);
      },
    );

    // Context: capability.detail.trailers is toggled OFF while Settings -> UI Components -> Media Detail is mounted.
    // Expected result: Locks the Background Trailer Autoplay switch (onChanged == null, value == false) and displays the disabled capability hint.
    testWidgets(
      'trailerAutoplaySwitch_capabilityDisabled_locksSwitchAndShowsHint',
      (WidgetTester tester) async {
        final ProviderContainer container = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(buildHarness(container));
        await tester.pumpAndSettle();

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityDetailTrailers,
              isEnabled: false,
            );
        await tester.pumpAndSettle();

        final Finder switchTileFinder = find.byKey(
          const ValueKey<String>(
            'settings_media_detail_background_trailer_autoplay_switch',
          ),
        );
        final GlassSwitchTileWidget switchTile = tester
            .widget<GlassSwitchTileWidget>(switchTileFinder);

        expect(switchTile.value, isFalse);
        expect(switchTile.onChanged, isNull);
        expect(
          find.text(
            'Enable Media Detail Trailers in Modules & Feature Flags to turn on ambient background previews.',
          ),
          findsOneWidget,
        );
      },
    );

    // Context: Settings -> UI Components -> Media Detail tab is mounted with capability.detail.credits enabled.
    // Expected result: All 3 credits switches (crew, studios, cast) are interactive and update MediaDetailDisplayPreferences independently.
    testWidgets(
      'creditsToggles_capabilityEnabled_areInteractiveAndUpdatePreferencesIndependently',
      (WidgetTester tester) async {
        final ProviderContainer container = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(buildHarness(container));
        await tester.pumpAndSettle();

        final Finder scrollable = find.byType(Scrollable).first;
        final Finder crewSwitch = find.byKey(
          const ValueKey<String>('media_detail_credits_crew_switch'),
        );
        final Finder studiosSwitch = find.byKey(
          const ValueKey<String>('media_detail_credits_studios_switch'),
        );
        final Finder castSwitch = find.byKey(
          const ValueKey<String>('media_detail_credits_cast_switch'),
        );

        await tester.scrollUntilVisible(
          crewSwitch,
          300,
          scrollable: scrollable,
        );
        await tester.ensureVisible(crewSwitch);
        await tester.pumpAndSettle();

        expect(tester.widget<GlassSwitchTileWidget>(crewSwitch).value, isTrue);

        await tester.tap(crewSwitch);
        await tester.pumpAndSettle();

        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showCreditsCrew,
          isFalse,
        );
        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showCreditsStudios,
          isTrue,
        );
        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showCreditsCast,
          isTrue,
        );

        await tester.scrollUntilVisible(
          studiosSwitch,
          300,
          scrollable: scrollable,
        );
        await tester.ensureVisible(studiosSwitch);
        await tester.pumpAndSettle();
        expect(
          tester.widget<GlassSwitchTileWidget>(studiosSwitch).value,
          isTrue,
        );

        await tester.scrollUntilVisible(
          castSwitch,
          300,
          scrollable: scrollable,
        );
        await tester.ensureVisible(castSwitch);
        await tester.pumpAndSettle();
        expect(tester.widget<GlassSwitchTileWidget>(castSwitch).value, isTrue);

        await tester.tap(castSwitch);
        await tester.pumpAndSettle();

        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showCreditsCrew,
          isFalse,
        );
        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showCreditsStudios,
          isTrue,
        );
        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showCreditsCast,
          isFalse,
        );
      },
    );

    // Context: capability.detail.credits is toggled OFF while Settings -> UI Components -> Media Detail is mounted.
    // Expected result: Locks all 3 credits switches (onChanged == null, value == false), displays the localized disabled hint banner, and preserves saved preferences when re-enabled.
    testWidgets(
      'creditsToggles_capabilityDisabled_locksAllThreeSwitchesAndShowsHint',
      (WidgetTester tester) async {
        final ProviderContainer container = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(buildHarness(container));
        await tester.pumpAndSettle();

        // Customize one preference first to verify disabling the capability preserves it.
        await container
            .read(mediaDetailPreferencesProvider.notifier)
            .updatePreferences(
              const UpdateMediaDetailPreferencesRequest(
                showCreditsStudios: false,
              ),
            );
        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityDetailCredits,
              isEnabled: false,
            );
        await tester.pumpAndSettle();

        final Finder scrollable = find.byType(Scrollable).first;
        final Finder hintBanner = find.byKey(
          const ValueKey<String>(
            'media_detail_credits_capability_disabled_hint',
          ),
        );
        final Finder crewSwitch = find.byKey(
          const ValueKey<String>('media_detail_credits_crew_switch'),
        );
        final Finder studiosSwitch = find.byKey(
          const ValueKey<String>('media_detail_credits_studios_switch'),
        );
        final Finder castSwitch = find.byKey(
          const ValueKey<String>('media_detail_credits_cast_switch'),
        );

        await tester.scrollUntilVisible(
          hintBanner,
          300,
          scrollable: scrollable,
        );
        await tester.scrollUntilVisible(
          castSwitch,
          300,
          scrollable: scrollable,
        );
        await tester.pumpAndSettle();

        expect(hintBanner, findsOneWidget);
        expect(
          find.text(
            'Enable Media Detail Credits & Cast in Modules & Feature Flags to customize these sections.',
          ),
          findsOneWidget,
        );

        for (final Finder switchFinder in <Finder>[
          crewSwitch,
          studiosSwitch,
          castSwitch,
        ]) {
          final GlassSwitchTileWidget switchTile = tester
              .widget<GlassSwitchTileWidget>(switchFinder);
          expect(switchTile.value, isFalse);
          expect(switchTile.onChanged, isNull);
        }

        // Saved preferences remain untouched so re-enabling restores them.
        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showCreditsCrew,
          isTrue,
        );
        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showCreditsStudios,
          isFalse,
        );
      },
    );

    // Context: One or more credits toggles are turned OFF, then the user taps "Reset Media Detail to Defaults" and confirms the dialog.
    // Expected result: Restores all 3 credits switches back to enabled (true) and persists MediaDetailDisplayPreferences.defaults.
    testWidgets(
      'resetToDefaults_modifiedCreditsToggles_restoresAllThreeSwitchesToEnabled',
      (WidgetTester tester) async {
        final ProviderContainer container = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(buildHarness(container));
        await tester.pumpAndSettle();

        await container
            .read(mediaDetailPreferencesProvider.notifier)
            .updatePreferences(
              const UpdateMediaDetailPreferencesRequest(
                showCreditsCrew: false,
                showCreditsStudios: false,
                showCreditsCast: false,
              ),
            );
        await tester.pumpAndSettle();

        final Finder scrollable = find.byType(Scrollable).first;
        final Finder resetButton = find.byKey(
          const ValueKey<String>('components_media_detail_reset_button'),
        );

        await tester.scrollUntilVisible(
          resetButton,
          300,
          scrollable: scrollable,
        );
        await tester.pumpAndSettle();

        await tester.tap(resetButton);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Reset'));
        await tester.pumpAndSettle();

        final MediaDetailDisplayPreferences restored = container
            .read(mediaDetailPreferencesProvider)
            .preferences;
        expect(restored, MediaDetailDisplayPreferences.defaults);
        expect(restored.showCreditsCrew, isTrue);
        expect(restored.showCreditsStudios, isTrue);
        expect(restored.showCreditsCast, isTrue);

        final Finder crewSwitch = find.byKey(
          const ValueKey<String>('media_detail_credits_crew_switch'),
        );
        await tester.scrollUntilVisible(
          crewSwitch,
          -300,
          scrollable: scrollable,
        );
        await tester.pumpAndSettle();
        expect(tester.widget<GlassSwitchTileWidget>(crewSwitch).value, isTrue);
      },
    );
  });
}
