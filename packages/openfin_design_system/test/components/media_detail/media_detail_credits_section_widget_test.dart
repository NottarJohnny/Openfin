import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('MediaDetailCreditsSectionWidgetTest', () {
    Widget buildTestApp({
      required Widget child,
      bool reducedTransparency = false,
      double textScaleFactor = 1.0,
      Size surfaceSize = const Size(520, 900),
    }) {
      return MaterialApp(
        theme: OpenfinThemeBuilder.buildThemeData(
          configuration: OpenfinThemeConfiguration(
            reducedTransparency: reducedTransparency,
          ),
          brightness: Brightness.dark,
        ),
        home: MediaQuery(
          data: MediaQueryData(
            size: surfaceSize,
            textScaler: TextScaler.linear(textScaleFactor),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
          ),
        ),
      );
    }

    // Context: MediaDetailCreditsSectionData contains Key Credits rows and Cast members with accessible semantics labels.
    // Expected result: Renders Key Credits rows, horizontal Cast rail, and screen-reader semantics with zero BackdropFilter layers.
    testWidgets(
      'build_keyCreditsAndCast_rendersRowsRailAndAccessibleSemanticsWithZeroBackdropFilter',
      (WidgetTester tester) async {
        final MediaDetailCreditsSectionData section =
            MediaDetailCreditsSectionData(
              creditRows: const <MediaDetailCreditRowData>[
                MediaDetailCreditRowData(
                  label: 'Director',
                  value: 'Denis Villeneuve',
                ),
                MediaDetailCreditRowData(
                  label: 'Writers',
                  value: 'Jon Spaihts, Denis Villeneuve',
                ),
                MediaDetailCreditRowData(
                  label: 'Studio',
                  value: 'Legendary Pictures',
                ),
              ],
              castSectionTitle: 'Cast',
              castMembers: const <MediaDetailCastMemberData>[
                MediaDetailCastMemberData(
                  memberKey: 'cast_1',
                  name: 'Timothée Chalamet',
                  role: 'Paul Atreides',
                  semanticsLabel: 'Timothée Chalamet as Paul Atreides',
                ),
                MediaDetailCastMemberData(
                  memberKey: 'cast_2',
                  name: 'Zendaya',
                  role: 'Chani',
                  semanticsLabel: 'Zendaya as Chani',
                ),
              ],
            );

        await tester.pumpWidget(
          buildTestApp(
            child: MediaDetailCreditsSectionWidget(section: section),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MediaDetailKeyCreditsBlockWidget), findsOneWidget);
        expect(find.byType(MediaDetailCreditRowWidget), findsNWidgets(3));
        expect(find.byType(MediaDetailCastRailWidget), findsOneWidget);
        expect(find.byType(MediaDetailCastCardWidget), findsNWidgets(2));
        expect(find.text('Cast'), findsOneWidget);
        expect(find.text('Timothée Chalamet'), findsOneWidget);
        expect(find.text('Paul Atreides'), findsOneWidget);
        expect(find.text('Zendaya'), findsOneWidget);
        expect(find.text('Chani'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        expect(
          find.bySemanticsLabel('Director: Denis Villeneuve'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('Writers: Jon Spaihts, Denis Villeneuve'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('Timothée Chalamet as Paul Atreides'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Zendaya as Chani'), findsOneWidget);
      },
    );

    // Context: Cast members lack portrait URLs (one with alphabetic name, one with punctuation-only name) under Reduced Transparency mode.
    // Expected result: Renders uppercase initials medallion for the named actor and silhouette person icon for the non-letter name with zero BackdropFilter layers.
    testWidgets(
      'build_missingPortraitUrl_rendersInitialsOrSilhouetteFallbackUnderReducedTransparency',
      (WidgetTester tester) async {
        final MediaDetailCreditsSectionData section =
            MediaDetailCreditsSectionData(
              castSectionTitle: 'Cast',
              castMembers: const <MediaDetailCastMemberData>[
                MediaDetailCastMemberData(
                  memberKey: 'cast_named',
                  name: 'Keanu Reeves',
                  role: 'Neo',
                  semanticsLabel: 'Keanu Reeves as Neo',
                ),
                MediaDetailCastMemberData(
                  memberKey: 'cast_symbol',
                  name: '---',
                  semanticsLabel: '---',
                ),
              ],
            );

        await tester.pumpWidget(
          buildTestApp(
            reducedTransparency: true,
            child: MediaDetailCreditsSectionWidget(section: section),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('KR'), findsOneWidget);
        expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    // Context: Cast rail contains one actor with a role and one actor without a role rendered at 1.6x accessibility text scale.
    // Expected result: Omits role text for the actor lacking a role, keeps uniform card heights across the rail, and triggers zero layout overflow exceptions.
    testWidgets(
      'build_castWithoutRole_omitsRoleTextAndMaintainsUniformHeightAtLargeTextScale',
      (WidgetTester tester) async {
        final MediaDetailCreditsSectionData section =
            MediaDetailCreditsSectionData(
              castSectionTitle: 'Cast',
              castMembers: const <MediaDetailCastMemberData>[
                MediaDetailCastMemberData(
                  memberKey: 'cast_with_role',
                  name: 'Rebecca Ferguson',
                  role: 'Lady Jessica Atreides',
                  semanticsLabel: 'Rebecca Ferguson as Lady Jessica Atreides',
                ),
                MediaDetailCastMemberData(
                  memberKey: 'cast_no_role',
                  name: 'Javier Bardem',
                  semanticsLabel: 'Javier Bardem',
                ),
              ],
            );

        await tester.pumpWidget(
          buildTestApp(
            textScaleFactor: 1.6,
            child: MediaDetailCreditsSectionWidget(section: section),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Lady Jessica Atreides'), findsOneWidget);
        expect(find.text('Javier Bardem'), findsOneWidget);

        final Size cardWithRoleSize = tester.getSize(
          find.byKey(const ValueKey<String>('cast_with_role')),
        );
        final Size cardWithoutRoleSize = tester.getSize(
          find.byKey(const ValueKey<String>('cast_no_role')),
        );
        expect(cardWithRoleSize.height, equals(cardWithoutRoleSize.height));
        expect(cardWithRoleSize.width, equals(cardWithoutRoleSize.width));
      },
    );

    // Context: MediaDetailCreditsSectionData has neither Key Credit rows nor Cast members.
    // Expected result: MediaDetailCreditsSectionWidget collapses cleanly to SizedBox.shrink() with zero height.
    testWidgets('build_emptySection_collapsesToSizedBoxShrink', (
      WidgetTester tester,
    ) async {
      final MediaDetailCreditsSectionData emptySection =
          MediaDetailCreditsSectionData();

      await tester.pumpWidget(
        buildTestApp(
          child: MediaDetailCreditsSectionWidget(section: emptySection),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MediaDetailKeyCreditsBlockWidget), findsNothing);
      expect(find.byType(MediaDetailCastRailWidget), findsNothing);
      expect(
        tester.getSize(find.byType(MediaDetailCreditsSectionWidget)).height,
        equals(0.0),
      );
    });
  });
}
