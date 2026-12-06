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

    // Context: OpenfinMobileApp launches with the French locale (`fr`) and navigates to Settings -> Diagnostics.
    // Expected result: Renders natural French UI strings across the dock, curated showcase items, and diagnostics greeting.
    testWidgets('coldStart_frenchLocale_rendersFrenchLocalizedShowcase', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(child: OpenfinMobileApp(locale: Locale('fr'))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aperçu hors ligne'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('floating_dock_item_settings')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Paramètres'), findsWidgets);
      expect(find.text('Apparence'), findsOneWidget);
      expect(find.text('Verre et accessibilité'), findsOneWidget);
      expect(find.text('À propos et diagnostics'), findsOneWidget);
    });

    // Context: BootstrapGreetingService returns a failed ObjectResult with invalidLocaleCode.
    // Expected result: Displays a non-blocking GlassNoticeBannerWidget with localized error copy while keeping the Glass shell usable.
    testWidgets(
      'greetingFailure_serviceReturnsError_displaysLocalizedErrorBanner',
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
      },
    );
  });
}
