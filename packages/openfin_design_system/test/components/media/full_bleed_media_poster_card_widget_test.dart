import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('FullBleedMediaPosterCardWidgetTest', () {
    // Context: Poster card renders with title, release year subtitle, rating pill, and availability status badge under standard Glass theme.
    // Expected result: Displays all overlays over GlassReadabilityScrimWidget with zero BackdropFilter layers and responds to taps.
    testWidgets('build_rendersRatingStatusAndTitleOverScrimWithZeroBlur', (
      WidgetTester tester,
    ) async {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 180,
                child: FullBleedMediaPosterCardWidget(
                  title: 'Dune: Part Two',
                  subtitle: '2024',
                  ratingLabel: '8.3',
                  statusBadgeLabel: 'Available',
                  statusBadgeTone: GlassStatusTone.positive,
                  isSelected: true,
                  onPressed: () {
                    tapped = true;
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dune: Part Two'), findsOneWidget);
      expect(find.text('2024'), findsOneWidget);
      expect(find.text('8.3'), findsOneWidget);
      expect(find.text('Available'), findsOneWidget);
      expect(find.byType(GlassReadabilityScrimWidget), findsOneWidget);
      final GlassReadabilityScrimWidget scrimWidget = tester.widget(
        find.byType(GlassReadabilityScrimWidget),
      );
      expect(scrimWidget.fadeTopToTransparent, isTrue);
      final DecoratedBox scrimBox = tester.widget(
        find
            .descendant(
              of: find.byType(GlassReadabilityScrimWidget),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final BoxDecoration scrimDecoration =
          scrimBox.decoration as BoxDecoration;
      final LinearGradient scrimGradient =
          scrimDecoration.gradient! as LinearGradient;
      expect(scrimGradient.colors.first.a, 0.0);
      expect(find.byType(BackdropFilter), findsNothing);

      await tester.tap(find.byType(FullBleedMediaPosterCardWidget));
      await tester.pump();
      expect(tapped, isTrue);
    });

    // Context: Poster card renders with Reduced Transparency enabled in OpenfinThemeConfiguration.
    // Expected result: Remains legible with zero BackdropFilter layers and opaque reduced-transparency surface fills.
    testWidgets('build_reducedTransparency_remainsLegible', (
      WidgetTester tester,
    ) async {
      final ThemeData reducedTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(
          reducedTransparency: true,
        ),
        brightness: Brightness.dark,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: reducedTheme,
          home: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 180,
                child: FullBleedMediaPosterCardWidget(
                  title: 'Interstellar',
                  subtitle: '2014',
                  ratingLabel: '8.6',
                  statusBadgeLabel: 'Requested',
                  statusBadgeTone: GlassStatusTone.info,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Interstellar'), findsOneWidget);
      expect(find.text('2014'), findsOneWidget);
      expect(find.text('8.6'), findsOneWidget);
      expect(find.text('Requested'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
    });
  });
}
