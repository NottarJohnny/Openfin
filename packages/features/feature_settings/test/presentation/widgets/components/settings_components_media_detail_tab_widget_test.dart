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
  });
}
