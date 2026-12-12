import 'package:feature_settings/feature_settings.dart';
import 'package:feature_settings/src/presentation/widgets/components/settings_components_player_tab_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('SettingsComponentsPlayerTabWidgetTest', () {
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
              child: SettingsComponentsPlayerTabWidget(),
            ),
          ),
        ),
      );
    }

    // Context: Settings -> UI Components -> Player tab is mounted with default preferences.
    // Expected result: Renders the video.player.hud slot card, toggles subtitle background, adjusts opacity/font size with live preview update, and restores defaults via scoped Reset to Defaults.
    testWidgets(
      'build_subtitleCustomizationAndScopedReset_updatesLivePreviewAndRestoresDefaults',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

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

        // 1. Renders video.player.hud slot card & live preview at defaults.
        expect(find.text('Video Player HUD'), findsOneWidget);
        expect(find.text('Liquid Glass HUD'), findsWidgets);
        final Finder previewFinder = find.byKey(
          const ValueKey<String>('settings_player_subtitle_live_preview'),
        );
        expect(previewFinder, findsOneWidget);
        PlayerSubtitleLivePreviewWidget preview = tester.widget(previewFinder);
        expect(preview.showBackground, isTrue);
        expect(
          preview.backgroundOpacity,
          SubtitleAppearancePreferences.defaultBackgroundOpacity,
        );
        expect(preview.fontSize, SubtitleAppearancePreferences.defaultFontSize);

        // 2. Adjust font size & opacity via sliders and verify live preview updates.
        final Finder opacitySliderFinder = find.byKey(
          const ValueKey<String>('settings_player_subtitle_opacity_slider'),
        );
        final Slider opacitySlider = tester.widget<Slider>(opacitySliderFinder);
        opacitySlider.onChanged!(0.4);
        await tester.pumpAndSettle();

        final Finder fontSizeSliderFinder = find.byKey(
          const ValueKey<String>('settings_player_subtitle_font_size_slider'),
        );
        final Slider fontSizeSlider = tester.widget<Slider>(
          fontSizeSliderFinder,
        );
        fontSizeSlider.onChanged!(34.0);
        await tester.pumpAndSettle();

        preview = tester.widget(previewFinder);
        expect(preview.backgroundOpacity, closeTo(0.4, 0.01));
        expect(preview.fontSize, 34.0);

        // 3. Toggle subtitle background OFF and verify live preview updates.
        final Finder bgSwitchFinder = find.byKey(
          const ValueKey<String>('settings_player_subtitle_background_switch'),
        );
        await tester.ensureVisible(bgSwitchFinder);
        await tester.tap(bgSwitchFinder);
        await tester.pumpAndSettle();

        preview = tester.widget(previewFinder);
        expect(preview.showBackground, isFalse);

        // 4. Tap scoped Reset to Defaults and confirm dialog -> restores defaults.
        final Finder resetButtonFinder = find.byKey(
          const ValueKey<String>('components_player_reset_button'),
        );
        await tester.ensureVisible(resetButtonFinder);
        await tester.tap(resetButtonFinder);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Reset'));
        await tester.pumpAndSettle();

        preview = tester.widget(previewFinder);
        expect(preview.showBackground, isTrue);
        expect(
          preview.backgroundOpacity,
          SubtitleAppearancePreferences.defaultBackgroundOpacity,
        );
        expect(preview.fontSize, SubtitleAppearancePreferences.defaultFontSize);
      },
    );
  });
}
