import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassActionButtonWidgetTest', () {
    Widget buildHarness(Widget child) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return MaterialApp(
        theme: darkTheme,
        home: Scaffold(body: Center(child: child)),
      );
    }

    // Context: GlassActionButtonWidget renders across primary, secondary, and ghost variants.
    // Expected result: Uses OpenfinRadius.pill on both its Material shape and InkWell borderRadius while preserving >= 48dp height.
    testWidgets('build_allVariants_usesPillGeometryAndMinimumTouchTarget', (
      WidgetTester tester,
    ) async {
      for (final GlassButtonVariant variant in GlassButtonVariant.values) {
        await tester.pumpWidget(
          buildHarness(
            GlassActionButtonWidget(
              label: 'Apply Filters',
              icon: Icons.check_rounded,
              variant: variant,
              onPressed: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Material buttonMaterial = tester.widget<Material>(
          find.descendant(
            of: find.byType(GlassActionButtonWidget),
            matching: find.byType(Material),
          ),
        );
        final RoundedRectangleBorder shape =
            buttonMaterial.shape! as RoundedRectangleBorder;
        expect(shape.borderRadius, OpenfinRadius.pill);

        final InkWell inkWell = tester.widget<InkWell>(
          find.descendant(
            of: find.byType(GlassActionButtonWidget),
            matching: find.byType(InkWell),
          ),
        );
        expect(inkWell.borderRadius, OpenfinRadius.pill);

        final Size buttonSize = tester.getSize(
          find.byType(GlassActionButtonWidget),
        );
        expect(
          buttonSize.height,
          greaterThanOrEqualTo(OpenfinSpacing.minimumTouchTarget),
        );
      }
    });

    // Context: Harmonized pill and circular controls/badges render across Openfin's design system.
    // Expected result: GlassIconActionButtonWidget uses CircleBorder, while GlassStatusBadgeWidget, MediaDetailLanguagePillWidget, and FullBleedMediaPosterCardWidget's rating pill use OpenfinRadius.pill.
    testWidgets('build_harmonizedControlsAndBadges_useCircleAndPillGeometry', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              GlassIconActionButtonWidget(
                icon: Icons.favorite_outline_rounded,
                tooltip: 'Favorite',
                onPressed: () {},
              ),
              const SizedBox(height: OpenfinSpacing.small),
              const GlassStatusBadgeWidget(
                label: 'Available',
                tone: GlassStatusTone.positive,
              ),
              const SizedBox(height: OpenfinSpacing.small),
              const MediaDetailLanguagePillWidget(
                data: MediaDetailLanguagePillData(
                  languageCode: 'en',
                  semanticsLabel: 'English audio',
                ),
              ),
              const SizedBox(height: OpenfinSpacing.small),
              const SizedBox(
                width: 160,
                child: FullBleedMediaPosterCardWidget(
                  title: 'Arrival',
                  ratingLabel: '8.4',
                  statusBadgeLabel: 'HD',
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. GlassIconActionButtonWidget -> CircleBorder.
      final Material iconButtonMaterial = tester.widget<Material>(
        find.descendant(
          of: find.byType(GlassIconActionButtonWidget),
          matching: find.byType(Material),
        ),
      );
      expect(iconButtonMaterial.shape, isA<CircleBorder>());
      final InkWell iconButtonInkWell = tester.widget<InkWell>(
        find.descendant(
          of: find.byType(GlassIconActionButtonWidget),
          matching: find.byType(InkWell),
        ),
      );
      expect(iconButtonInkWell.customBorder, isA<CircleBorder>());

      // 2. GlassStatusBadgeWidget -> OpenfinRadius.pill.
      final DecoratedBox statusBadgeBox = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(GlassStatusBadgeWidget),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(
        (statusBadgeBox.decoration as BoxDecoration).borderRadius,
        OpenfinRadius.pill,
      );

      // 3. MediaDetailLanguagePillWidget -> OpenfinRadius.pill.
      final DecoratedBox languagePillBox = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(MediaDetailLanguagePillWidget),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect(
        (languagePillBox.decoration as BoxDecoration).borderRadius,
        OpenfinRadius.pill,
      );

      // 4. FullBleedMediaPosterCardWidget rating pill -> OpenfinRadius.pill.
      final DecoratedBox ratingPillBox = tester.widget<DecoratedBox>(
        find
            .ancestor(of: find.text('8.4'), matching: find.byType(DecoratedBox))
            .first,
      );
      expect(
        (ratingPillBox.decoration as BoxDecoration).borderRadius,
        OpenfinRadius.pill,
      );
    });
  });
}
