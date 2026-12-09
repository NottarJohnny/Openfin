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

    // Context: Poster card receives a partial playback progressFraction strictly between 0.0 and 1.0.
    // Expected result: Renders a GlassProgressBarWidget with the supplied fraction and semantics label while keeping zero BackdropFilter layers.
    testWidgets('build_partialProgressFraction_rendersGlassProgressBar', (
      WidgetTester tester,
    ) async {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 180,
                child: FullBleedMediaPosterCardWidget(
                  title: 'Arrival',
                  subtitle: '2016',
                  progressFraction: 0.42,
                  progressSemanticsLabel: '42% watched',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder progressFinder = find.byType(GlassProgressBarWidget);
      expect(progressFinder, findsOneWidget);
      final GlassProgressBarWidget progressBar = tester.widget(progressFinder);
      expect(progressBar.progress, closeTo(0.42, 0.0001));
      expect(progressBar.semanticsLabel, '42% watched');
      expect(find.byType(BackdropFilter), findsNothing);
    });

    // Context: Poster card receives boundary progressFraction values (0.0, 1.0, or null).
    // Expected result: Omits GlassProgressBarWidget completely in all three cases.
    testWidgets('build_zeroOrCompleteProgressFraction_omitsGlassProgressBar', (
      WidgetTester tester,
    ) async {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      for (final double? fraction in const <double?>[null, 0.0, 1.0]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 180,
                  child: FullBleedMediaPosterCardWidget(
                    title: 'Blade Runner',
                    subtitle: '1982',
                    progressFraction: fraction,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GlassProgressBarWidget), findsNothing);
      }
    });

    // Context: Poster card renders a compact numeric status badge ('12') with an explicit statusBadgeSemanticsLabel ('12 unplayed episodes').
    // Expected result: Displays the compact visual badge while wrapping GlassStatusBadgeWidget in Semantics with the custom label and zero BackdropFilter layers.
    testWidgets(
      'build_statusBadgeSemanticsLabel_appliesCustomSemanticsWithZeroBlur',
      (WidgetTester tester) async {
        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );

        final SemanticsHandle semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: darkTheme,
              home: const Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 180,
                    child: FullBleedMediaPosterCardWidget(
                      title: 'Severance',
                      subtitle: '2022',
                      ratingLabel: '8.7',
                      statusBadgeLabel: '12',
                      statusBadgeTone: GlassStatusTone.info,
                      statusBadgeSemanticsLabel: '12 unplayed episodes',
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('12'), findsOneWidget);
          final Semantics badgeSemantics = tester.widget<Semantics>(
            find
                .ancestor(
                  of: find.byType(GlassStatusBadgeWidget),
                  matching: find.byType(Semantics),
                )
                .first,
          );
          expect(badgeSemantics.properties.label, '12 unplayed episodes');
          expect(badgeSemantics.excludeSemantics, isTrue);
          expect(
            find.bySemanticsLabel(RegExp('12 unplayed episodes')),
            findsOneWidget,
          );
          expect(find.byType(BackdropFilter), findsNothing);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );
  });
}
