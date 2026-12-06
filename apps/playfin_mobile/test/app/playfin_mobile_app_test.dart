import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playfin_core/playfin_core.dart';
import 'package:playfin_mobile/src/app/playfin_mobile_app.dart';
import 'package:playfin_mobile/src/presentation/providers/bootstrap_greeting_service_provider.dart';
import 'package:playfin_mobile/src/presentation/widgets/bootstrap_error_banner_widget.dart';

import '../support/failing_bootstrap_greeting_service.dart';

void main() {
  group('PlayfinMobileAppTest', () {
    // Context: PlayfinMobileApp launches cold with the English locale (`en`).
    // Expected result: Renders English Hello World greeting, Playfin app icon, Playfin Crimson preset, System ThemeMode, and Playfin Crimson 3-role default accent colors.
    testWidgets('coldStart_englishLocale_rendersHelloWorldAndDefaultTheme', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(child: PlayfinMobileApp(locale: Locale('en'))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Playfin'), findsOneWidget);
      expect(find.text('Hello, Playfin!'), findsOneWidget);
      expect(find.text('Locale: EN'), findsOneWidget);
      expect(find.textContaining('playfin_core'), findsOneWidget);
      expect(find.text('Playfin Crimson'), findsOneWidget);
      expect(
        find.text(
          'Your device language is not supported yet. Displaying English fallback.',
        ),
        findsNothing,
      );

      final Finder playfinIconFinder = find.byWidgetPredicate(
        (Widget candidateWidget) =>
            candidateWidget is Image &&
            candidateWidget.image is AssetImage &&
            (candidateWidget.image as AssetImage).assetName ==
                'assets/icons/playfin_icon.png',
      );
      expect(playfinIconFinder, findsOneWidget);
      expect(tester.widget<Image>(playfinIconFinder).semanticLabel, 'Playfin');

      final ChoiceChip playfinCrimsonPresetChip = tester.widget<ChoiceChip>(
        find.byKey(
          const ValueKey<String>(
            'accent_preset_${PlayfinAccentPalettePresets.playfinCrimsonId}',
          ),
        ),
      );
      expect(playfinCrimsonPresetChip.selected, isTrue);

      final MaterialApp materialApp = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(materialApp.themeMode, ThemeMode.system);
      expect(materialApp.theme?.colorScheme.primary, const Color(0xFFC81D25));
      expect(materialApp.theme?.colorScheme.secondary, const Color(0xFF8C1D40));
      expect(materialApp.theme?.colorScheme.tertiary, const Color(0xFFE07A5F));
    });

    // Context: PlayfinMobileApp launches with the French locale (`fr`).
    // Expected result: Renders complete French localized greeting, Playfin Carmin preset, app icon, theme controls, and palette strings with zero fallback notice.
    testWidgets('coldStart_frenchLocale_rendersFrenchLocalizedStrings', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(child: PlayfinMobileApp(locale: Locale('fr'))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bonjour, Playfin !'), findsOneWidget);
      expect(find.text('Langue : FR'), findsOneWidget);
      expect(find.text('Mode de thème'), findsOneWidget);
      expect(find.text('Système'), findsOneWidget);
      expect(find.text('Clair'), findsOneWidget);
      expect(find.text('Sombre'), findsOneWidget);
      expect(find.text("Palette d'accents"), findsOneWidget);
      expect(find.text('Playfin Carmin'), findsOneWidget);
      expect(find.text('Réinitialiser par défaut'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (Widget candidateWidget) =>
              candidateWidget is Image &&
              candidateWidget.image is AssetImage &&
              (candidateWidget.image as AssetImage).assetName ==
                  'assets/icons/playfin_icon.png',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          "La langue de votre appareil n'est pas encore prise en charge. Affichage en anglais par défaut.",
        ),
        findsNothing,
      );
    });

    // Context: PlayfinMobileApp launches with an unsupported device locale (`de-DE`).
    // Expected result: Falls back cleanly to English UI copy and displays the localized fallback notice banner.
    testWidgets('coldStart_unsupportedLocale_fallsBackToEnglishWithNotice', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: PlayfinMobileApp(locale: Locale('de', 'DE')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hello, Playfin!'), findsOneWidget);
      expect(find.text('Locale: EN'), findsOneWidget);
      expect(
        find.text(
          'Your device language is not supported yet. Displaying English fallback.',
        ),
        findsOneWidget,
      );
    });

    // Context: The user switches theme modes across Dark, Light, and back to System on the live bootstrap screen.
    // Expected result: MaterialApp.themeMode updates immediately to match every selected mode without restarting.
    testWidgets('themeModeSwitch_darkAndLight_updatesMaterialAppThemeMode', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(child: PlayfinMobileApp(locale: Locale('en'))),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.system,
      );

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light,
      );

      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.system,
      );
    });

    // Context: The user customizes Primary, Secondary, and Tertiary swatches individually, applies a curated preset, and resets to default.
    // Expected result: Both light and dark MaterialApp ColorSchemes update live for every change and restore default Playfin Crimson colors on reset.
    testWidgets(
      'accentPaletteControls_roleSelectionPresetAndReset_updatesLiveColorScheme',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const ProviderScope(child: PlayfinMobileApp(locale: Locale('en'))),
        );
        await tester.pumpAndSettle();

        final Finder primaryCrimsonFinder = find.byKey(
          const ValueKey<String>('accent_swatch_primary_#E11D48'),
        );
        await tester.ensureVisible(primaryCrimsonFinder);
        await tester.tap(primaryCrimsonFinder);
        await tester.pumpAndSettle();

        final Finder secondaryAmberFinder = find.byKey(
          const ValueKey<String>('accent_swatch_secondary_#D97706'),
        );
        await tester.ensureVisible(secondaryAmberFinder);
        await tester.tap(secondaryAmberFinder);
        await tester.pumpAndSettle();

        final Finder tertiaryEmeraldFinder = find.byKey(
          const ValueKey<String>('accent_swatch_tertiary_#059669'),
        );
        await tester.ensureVisible(tertiaryEmeraldFinder);
        await tester.tap(tertiaryEmeraldFinder);
        await tester.pumpAndSettle();

        final MaterialApp customizedApp = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(
          customizedApp.theme?.colorScheme.primary,
          const Color(PlayfinAccentPalettePresets.crimsonRoseSwatch),
        );
        expect(
          customizedApp.theme?.colorScheme.secondary,
          const Color(PlayfinAccentPalettePresets.sunsetAmberSwatch),
        );
        expect(
          customizedApp.theme?.colorScheme.tertiary,
          const Color(PlayfinAccentPalettePresets.emeraldSwatch),
        );
        expect(
          customizedApp.darkTheme?.colorScheme.primary,
          const Color(PlayfinAccentPalettePresets.crimsonRoseSwatch),
        );
        expect(
          customizedApp.darkTheme?.colorScheme.secondary,
          const Color(PlayfinAccentPalettePresets.sunsetAmberSwatch),
        );
        expect(
          customizedApp.darkTheme?.colorScheme.tertiary,
          const Color(PlayfinAccentPalettePresets.emeraldSwatch),
        );

        final Finder cinemaVioletPresetFinder = find.byKey(
          const ValueKey<String>(
            'accent_preset_${PlayfinAccentPalettePresets.cinemaVioletId}',
          ),
        );
        await tester.ensureVisible(cinemaVioletPresetFinder);
        await tester.tap(cinemaVioletPresetFinder);
        await tester.pumpAndSettle();

        final MaterialApp presetApp = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(
          presetApp.theme?.colorScheme.primary,
          const Color(PlayfinAccentPalettePresets.royalVioletSwatch),
        );
        expect(
          presetApp.theme?.colorScheme.secondary,
          const Color(PlayfinAccentPalettePresets.magentaPulseSwatch),
        );
        expect(
          presetApp.theme?.colorScheme.tertiary,
          const Color(PlayfinAccentPalettePresets.cobaltBlueSwatch),
        );

        final Finder resetButtonFinder = find.byKey(
          const ValueKey<String>('reset_accent_palette_button'),
        );
        await tester.ensureVisible(resetButtonFinder);
        await tester.tap(resetButtonFinder);
        await tester.pumpAndSettle();

        final MaterialApp resetApp = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(resetApp.theme?.colorScheme.primary, const Color(0xFFC81D25));
        expect(resetApp.theme?.colorScheme.secondary, const Color(0xFF8C1D40));
        expect(resetApp.theme?.colorScheme.tertiary, const Color(0xFFE07A5F));

        final OutlinedButton resetButton = tester.widget<OutlinedButton>(
          resetButtonFinder,
        );
        expect(resetButton.onPressed, isNull);
      },
    );

    // Context: BootstrapGreetingService returns a failed ObjectResult with invalidLocaleCode.
    // Expected result: Displays BootstrapErrorBannerWidget with localized error copy while keeping the screen functional.
    testWidgets(
      'greetingFailure_serviceReturnsError_displaysLocalizedErrorBanner',
      (WidgetTester tester) async {
        const FailingBootstrapGreetingService failingGreetingService =
            FailingBootstrapGreetingService(
              failureStatus: ResultStatus.validationError,
              failureError: PlayfinError(
                code: PlayfinErrorCodes.invalidLocaleCode,
                localizationKey: PlayfinErrorLocalizationKeys.invalidLocaleCode,
                technicalMessage: 'Simulated greeting validation failure.',
              ),
            );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              bootstrapGreetingServiceProvider.overrideWithValue(
                failingGreetingService,
              ),
            ],
            child: const PlayfinMobileApp(locale: Locale('en')),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BootstrapErrorBannerWidget), findsOneWidget);
        expect(find.text('Unable to complete action'), findsOneWidget);
        expect(
          find.text('The requested language tag is invalid.'),
          findsOneWidget,
        );
        expect(find.text('Theme Mode'), findsOneWidget);
      },
    );

    // Context: PlayfinMobileApp renders on a compact mobile screen (360x640) and a medium tablet screen (840x1024) with 1.5x scaled accessibility text.
    // Expected result: Renders cleanly across both viewports with zero layout overflow exceptions.
    testWidgets(
      'responsiveLayout_compactAndMediumViewports_rendersWithoutOverflow',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        tester.view.physicalSize = const Size(360, 640);
        await tester.pumpWidget(
          const ProviderScope(child: PlayfinMobileApp(locale: Locale('en'))),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Hello, Playfin!'), findsOneWidget);
        expect(find.text('Theme Mode'), findsOneWidget);
        expect(find.text('Accent Palette'), findsOneWidget);

        tester.view.physicalSize = const Size(840, 1024);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Hello, Playfin!'), findsOneWidget);
        expect(find.text('Theme Mode'), findsOneWidget);
        expect(find.text('Accent Palette'), findsOneWidget);
      },
    );

    // Context: PlayfinMobileApp renders in Dark mode across compact landscape (640x360) and expanded (1200x800) viewports with 1.5x scaled text.
    // Expected result: Switching to Dark mode and resizing across landscape and expanded breakpoints renders cleanly with zero layout overflow exceptions.
    testWidgets(
      'responsiveLayout_landscapeExpandedAndDarkMode_rendersWithoutOverflow',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        tester.view.physicalSize = const Size(640, 360);
        await tester.pumpWidget(
          const ProviderScope(child: PlayfinMobileApp(locale: Locale('en'))),
        );
        await tester.pumpAndSettle();

        final Finder darkModeButtonFinder = find.text('Dark');
        await tester.ensureVisible(darkModeButtonFinder);
        await tester.tap(darkModeButtonFinder);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark,
        );
        expect(find.text('Hello, Playfin!'), findsOneWidget);
        expect(find.text('Accent Palette'), findsOneWidget);

        tester.view.physicalSize = const Size(1200, 800);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark,
        );
        expect(find.text('Hello, Playfin!'), findsOneWidget);
        expect(find.text('Theme Mode'), findsOneWidget);
        expect(find.text('Accent Palette'), findsOneWidget);
      },
    );
  });
}
