import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';
import 'package:openfin_mobile/src/app/openfin_mobile_app.dart';
import 'package:openfin_mobile/src/presentation/providers/bootstrap_greeting_service_provider.dart';

import '../support/failing_bootstrap_greeting_service.dart';

void main() {
  group('OpenfinMobileAppTest', () {
    // Context: OpenfinMobileApp launches cold with the English locale (`en`).
    // Expected result: Renders the 4-tab Floating Glass Dock, Catalogue preview items, System ThemeMode, and Openfin Crimson 3-role default accent colors.
    testWidgets('coldStart_englishLocale_rendersGlassShowcaseAndDefaultTheme', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(child: OpenfinMobileApp(locale: Locale('en'))),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FloatingGlassDockWidget), findsOneWidget);
      expect(find.text('Catalogue'), findsWidgets);
      expect(find.text('Eclipse Horizon'), findsWidgets);
      expect(find.text('Offline Preview'), findsOneWidget);

      final MaterialApp materialApp = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(materialApp.themeMode, ThemeMode.system);
      expect(materialApp.theme?.colorScheme.primary, const Color(0xFFC81D25));
      expect(materialApp.theme?.colorScheme.secondary, const Color(0xFF8C1D40));
      expect(materialApp.theme?.colorScheme.tertiary, const Color(0xFFE07A5F));
    });

    // Context: OpenfinMobileApp launches with the French locale (`fr`) and navigates through dock destinations to Settings -> Glass & Accessibility.
    // Expected result: Renders natural French UI strings across the Floating Glass Dock tabs, Settings categories, and Glass surface tier badges without raw English enum labels.
    testWidgets('coldStart_frenchLocale_rendersFrenchLocalizedShowcase', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(child: OpenfinMobileApp(locale: Locale('fr'))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aperçu hors ligne'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('floating_dock_item_movies')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(FloatingGlassDockWidget),
          matching: find.text('Films'),
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('floating_dock_item_series')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(FloatingGlassDockWidget),
          matching: find.text('Séries'),
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('floating_dock_item_settings')),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(FloatingGlassDockWidget),
          matching: find.text('Paramètres'),
        ),
        findsOneWidget,
      );
      expect(find.text('Apparence'), findsOneWidget);
      expect(find.text('Verre et accessibilité'), findsOneWidget);
      expect(find.text('À propos et diagnostics'), findsOneWidget);

      await tester.tap(find.text('Verre et accessibilité'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Niveau Dock'));
      await tester.pumpAndSettle();

      expect(find.text('Subtil'), findsOneWidget);
      expect(find.text('Régulier'), findsOneWidget);
      expect(find.text('Élevé'), findsOneWidget);
      expect(find.text('Dock'), findsOneWidget);
      expect(find.text('SUBTLE'), findsNothing);
      expect(find.text('REGULAR'), findsNothing);
      expect(find.text('ELEVATED'), findsNothing);
    });

    // Context: OpenfinMobileApp launches with an unsupported device locale (`de`) on a landscape tablet (1024x768) and opens Settings -> About & Diagnostics.
    // Expected result: Falls back cleanly to English UI strings and displays the localized Language Fallback Active notice in Diagnostics.
    testWidgets(
      'coldStart_unsupportedLocale_fallsBackToEnglishAndShowsDiagnosticsNotice',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(child: OpenfinMobileApp(locale: Locale('de'))),
        );
        await tester.pumpAndSettle();

        expect(find.text('Offline Preview'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('floating_dock_item_settings')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('About & Diagnostics'));
        await tester.pumpAndSettle();

        expect(find.text('Hello, Openfin!'), findsOneWidget);
        expect(find.text('Language Fallback Active'), findsOneWidget);
        expect(
          find.text(
            'Your device language is not supported yet. Displaying English fallback.',
          ),
          findsOneWidget,
        );
      },
    );

    // Context: User switches across all 4 Floating Glass Dock destinations (`Catalogue`, `Movies`, `Series`, `Settings`).
    // Expected result: Only the active dock destination shows its expanded text label while each tab renders its curated showcase content.
    testWidgets(
      'floatingGlassDock_switchingFourTabs_expandsOnlyActiveTabLabel',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(child: OpenfinMobileApp(locale: Locale('en'))),
        );
        await tester.pumpAndSettle();

        final Finder dockFinder = find.byType(FloatingGlassDockWidget);
        expect(
          find.descendant(of: dockFinder, matching: find.text('Catalogue')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: dockFinder, matching: find.text('Movies')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('floating_dock_item_movies')),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: dockFinder, matching: find.text('Movies')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: dockFinder, matching: find.text('Catalogue')),
          findsNothing,
        );
        expect(find.text('Neon Meridian'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('floating_dock_item_series')),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: dockFinder, matching: find.text('Series')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: dockFinder, matching: find.text('Movies')),
          findsNothing,
        );
        expect(find.text('Chronicle of Glass'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('floating_dock_item_settings')),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: dockFinder, matching: find.text('Settings')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: dockFinder, matching: find.text('Series')),
          findsNothing,
        );
        expect(find.text('Appearance'), findsOneWidget);
      },
    );

    // Context: User opens Starfall Protocol Detail on a portrait tablet (768x1024), rotates to landscape tablet (1024x768), then rotates back to portrait tablet (768x1024).
    // Expected result: Portrait tablet uses single-pane Master -> Detail with Back button; rotating to landscape preserves Starfall Protocol in the side-by-side Detail pane without Back; rotating back to portrait returns cleanly to Master with selection preserved.
    testWidgets(
      'viewportRotation_portraitTabletToLandscapeAndBack_switchesSinglePaneAndSplitCleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(child: OpenfinMobileApp(locale: Locale('en'))),
        );
        await tester.pumpAndSettle();

        // Portrait tablet starts in single-pane Master mode (Detail not split).
        expect(find.text('Cancel Preview Request'), findsNothing);
        expect(find.text('Back'), findsNothing);

        await tester.tap(find.text('Starfall Protocol'));
        await tester.pumpAndSettle();
        expect(find.text('Back'), findsOneWidget);
        expect(find.text('Cancel Preview Request'), findsOneWidget);

        // Rotate to landscape tablet: side-by-side split preserves Starfall Protocol.
        tester.view.physicalSize = const Size(1024, 768);
        await tester.pumpAndSettle();

        expect(find.text('Back'), findsNothing);
        expect(find.text('Cancel Preview Request'), findsOneWidget);
        expect(find.text('Eclipse Horizon'), findsOneWidget);

        // Rotate back to portrait tablet: lands cleanly on single-pane Master.
        tester.view.physicalSize = const Size(768, 1024);
        await tester.pumpAndSettle();

        expect(find.text('Back'), findsNothing);
        expect(find.text('Cancel Preview Request'), findsNothing);
        expect(find.text('Eclipse Horizon'), findsOneWidget);
        expect(find.text('Starfall Protocol'), findsOneWidget);
      },
    );

    // Context: User opens Settings on a landscape split viewport (1024x768) and updates Theme Mode, Accent Palette preset, Reduced Transparency, and then taps Reset to default.
    // Expected result: Live shell theme mode, 3-role accent colors, and BackdropFilter visibility update immediately and reset cleanly to Openfin defaults.
    testWidgets(
      'settingsControls_liveThemeAccentTransparencyAndReset_updatesShellImmediately',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(child: OpenfinMobileApp(locale: Locale('en'))),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('floating_dock_item_settings')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        MaterialApp materialApp = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(materialApp.themeMode, ThemeMode.dark);

        await tester.tap(
          find.byKey(const ValueKey<String>('accent_preset_cinema_violet')),
        );
        await tester.pumpAndSettle();
        materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(
          materialApp.darkTheme?.colorScheme.primary,
          const Color(OpenfinAccentPalettePresets.royalVioletSwatch),
        );
        expect(
          materialApp.darkTheme?.colorScheme.secondary,
          const Color(OpenfinAccentPalettePresets.magentaPulseSwatch),
        );

        await tester.tap(find.text('Glass & Accessibility'));
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsWidgets);
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();

        materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(
          materialApp.darkTheme
              ?.extension<OpenfinGlassThemeExtension>()
              ?.isReducedTransparencyEnabled,
          isTrue,
        );
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(find.text('Appearance'));
        await tester.pumpAndSettle();

        final Finder resetButtonFinder = find.byKey(
          const ValueKey<String>('reset_appearance_button'),
        );
        await tester.scrollUntilVisible(
          resetButtonFinder,
          200.0,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();

        await tester.tap(resetButtonFinder);
        await tester.pumpAndSettle();

        materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(materialApp.themeMode, ThemeMode.system);
        expect(materialApp.theme?.colorScheme.primary, const Color(0xFFC81D25));
        expect(
          materialApp.theme
              ?.extension<OpenfinGlassThemeExtension>()
              ?.isReducedTransparencyEnabled,
          isFalse,
        );
      },
    );

    // Context: Host operating system enables highContrast accessibility mode on a landscape tablet (1024x768) while user Reduced Transparency remains OFF.
    // Expected result: Disables every BackdropFilter across the entire shell and surfaces the OS High Contrast Active banner in Settings.
    testWidgets(
      'osHighContrast_enabled_disablesAllBackdropFiltersAcrossShell',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(size: Size(1024, 768), highContrast: true),
            child: ProviderScope(child: OpenfinMobileApp(locale: Locale('en'))),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey<String>('floating_dock_item_settings')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Glass & Accessibility'));
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('OS High Contrast Active'), findsOneWidget);
      },
    );

    // Context: OpenfinMobileApp runs in standard Liquid Glass mode across compact Catalogue Master and Series Detail (with episode cards).
    // Expected result: Zero GlassCardWidget scrolling items contain BackdropFilter, and active onscreen BackdropFilter count stays <= 2.
    testWidgets(
      'gpuBlurBudget_normalMode_zeroBlurOnCardsAndAtMostTwoActiveLayers',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(child: OpenfinMobileApp(locale: Locale('en'))),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GlassCardWidget), findsWidgets);
        expect(
          find.descendant(
            of: find.byType(GlassCardWidget),
            matching: find.byType(BackdropFilter),
          ),
          findsNothing,
        );
        expect(
          find.byType(BackdropFilter).evaluate().length,
          lessThanOrEqualTo(2),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('floating_dock_item_series')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Chronicle of Glass'));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(GlassCardWidget),
            matching: find.byType(BackdropFilter),
          ),
          findsNothing,
        );
        expect(
          find.byType(BackdropFilter).evaluate().length,
          lessThanOrEqualTo(2),
        );
      },
    );

    // Context: BootstrapGreetingService returns a failed ObjectResult with invalidLocaleCode and the user dismisses the error banner.
    // Expected result: Displays a non-blocking GlassNoticeBannerWidget with localized copy, keeps the shell usable, and dismisses cleanly on tap.
    testWidgets(
      'greetingFailure_serviceReturnsError_displaysDismissibleLocalizedErrorBanner',
      (WidgetTester tester) async {
        const FailingBootstrapGreetingService failingGreetingService =
            FailingBootstrapGreetingService(
              failureStatus: ResultStatus.validationError,
              failureError: OpenfinError(
                code: OpenfinErrorCodes.invalidLocaleCode,
                localizationKey: OpenfinErrorLocalizationKeys.invalidLocaleCode,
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
            child: const OpenfinMobileApp(locale: Locale('en')),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GlassNoticeBannerWidget), findsOneWidget);
        expect(find.text('Unable to complete action'), findsOneWidget);
        expect(
          find.text('The requested language tag is invalid.'),
          findsOneWidget,
        );
        expect(find.byType(FloatingGlassDockWidget), findsOneWidget);

        await tester.tap(find.text('Dismiss'));
        await tester.pumpAndSettle();

        expect(find.byType(GlassNoticeBannerWidget), findsNothing);
      },
    );

    // Context: OpenfinMobileApp renders across compact (360dp), medium (768dp), and expanded (1280dp) viewports at 1.35x accessibility text scaling.
    // Expected result: Every responsive tier renders cleanly with zero layout overflow errors.
    testWidgets(
      'responsiveLayout_compactMediumExpandedWithLargeTextScale_rendersWithoutOverflow',
      (WidgetTester tester) async {
        const List<Size> viewportSizes = <Size>[
          Size(360, 800),
          Size(768, 1024),
          Size(1280, 800),
        ];

        for (final Size viewportSize in viewportSizes) {
          tester.view.physicalSize = viewportSize;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: viewportSize,
                textScaler: const TextScaler.linear(1.35),
              ),
              child: const ProviderScope(
                child: OpenfinMobileApp(locale: Locale('en')),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(FloatingGlassDockWidget), findsOneWidget);
        }

        addTearDown(tester.view.reset);
      },
    );
  });
}
