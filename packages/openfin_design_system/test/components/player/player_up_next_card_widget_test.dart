import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('PlayerUpNextCardWidgetTest', () {
    // Context: PlayerUpNextCardWidget is rendered with a null thumbnailUrl, countdown text, and Play Now / Cancel callbacks.
    // Expected result: Falls back cleanly without mounting Image.network, displays countdown & title, and invokes Play Now and Cancel callbacks.
    testWidgets(
      'build_nullThumbnail_rendersFallbackAndInvokesPlayNowAndCancel',
      (WidgetTester tester) async {
        bool playNowTapped = false;
        bool cancelTapped = false;

        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: Center(
                child: PlayerUpNextCardWidget(
                  data: PlayerHudUpNextData(
                    headingLabel: 'Next Episode',
                    episodeTitle: 'S01E02 — The Next Chapter',
                    countdownLabel: 'Playing in 7s',
                    playNowLabel: 'Play Now',
                    cancelLabel: 'Cancel',
                    onPlayNow: () => playNowTapped = true,
                    onCancel: () => cancelTapped = true,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Next Episode'), findsOneWidget);
        expect(find.text('S01E02 — The Next Chapter'), findsOneWidget);
        expect(find.text('Playing in 7s'), findsOneWidget);
        expect(find.byType(Image), findsNothing);

        await tester.tap(find.text('Play Now'));
        await tester.pump();
        expect(playNowTapped, isTrue);

        await tester.tap(find.text('Cancel'));
        await tester.pump();
        expect(cancelTapped, isTrue);
      },
    );
  });
}
