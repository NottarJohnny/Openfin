import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('MediaCarouselVariantsTest', () {
    const List<MediaCarouselItemData> sampleItems = <MediaCarouselItemData>[
      MediaCarouselItemData(
        id: 'item_1',
        title: 'Solaris Horizon',
        subtitle: '2024 • Sci-Fi',
        ratingLabel: '8.4',
        badgeLabel: 'Available',
        badgeTone: GlassStatusTone.positive,
      ),
      MediaCarouselItemData(
        id: 'item_2',
        title: 'Glass Harbor',
        subtitle: '2023 • Drama',
        badgeLabel: '4K HDR',
        badgeTone: GlassStatusTone.info,
      ),
    ];

    ThemeData buildTheme({
      Brightness brightness = Brightness.dark,
      bool reducedTransparency = false,
    }) {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: OpenfinThemeConfiguration(
          reducedTransparency: reducedTransparency,
        ),
        brightness: brightness,
      );
    }

    // Context: ClassicPosterRailCarouselWidget renders populated sample items with selection and See All callbacks.
    // Expected result: Renders FullBleedMediaPosterCardWidget cards at exact 2:3 height with ratingLabel, zero BackdropFilter layers, and triggers onItemSelected on tap.
    testWidgets(
      'classicPosterRail_populatedItems_rendersPostersAndInvokesCallback',
      (WidgetTester tester) async {
        MediaCarouselItemData? tappedItem;
        int seeAllTapCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ClassicPosterRailCarouselWidget(
                  contract: MediaCarouselContract(
                    sectionTitle: 'Trending Now',
                    sectionSubtitle: 'Populated preview',
                    items: sampleItems,
                    emptyTitle: 'Empty',
                    emptyMessage: 'No items',
                    seeAllLabel: 'See All',
                    onSeeAllPressed: () {
                      seeAllTapCount++;
                    },
                    onItemSelected: (MediaCarouselItemData item) {
                      tappedItem = item;
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(FullBleedMediaPosterCardWidget), findsNWidgets(2));
        expect(find.text('Solaris Horizon'), findsOneWidget);
        expect(find.text('8.4'), findsOneWidget);
        expect(find.text('Available'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        final Size firstCardSize = tester.getSize(
          find.byType(FullBleedMediaPosterCardWidget).first,
        );
        expect(
          firstCardSize.width / firstCardSize.height,
          closeTo(FullBleedMediaPosterCardWidget.posterAspectRatio, 0.01),
        );

        await tester.tap(find.text('Solaris Horizon'));
        await tester.pump();
        expect(tappedItem, sampleItems.first);

        await tester.tap(find.text('See All'));
        await tester.pump();
        expect(seeAllTapCount, 1);
      },
    );

    // Context: ClassicPosterRailCarouselWidget has an onItemSelectedWithOrigin callback configured.
    // Expected result: Tapping a poster card invokes onItemSelectedWithOrigin with the tapped item and a non-null positive-area global Rect.
    testWidgets(
      'classicPosterRail_tapCard_invokesOnItemSelectedWithOriginRect',
      (WidgetTester tester) async {
        MediaCarouselItemData? tappedItem;
        Rect? capturedOriginRect;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ClassicPosterRailCarouselWidget(
                  contract: MediaCarouselContract(
                    sectionTitle: 'Trending Now',
                    items: sampleItems,
                    emptyTitle: 'Empty',
                    emptyMessage: 'No items',
                    onItemSelectedWithOrigin:
                        (MediaCarouselItemData item, Rect? sourceGlobalRect) {
                          tappedItem = item;
                          capturedOriginRect = sourceGlobalRect;
                        },
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('media_poster_card_item_1')),
        );
        await tester.pump();

        expect(tappedItem, sampleItems.first);
        expect(capturedOriginRect, isNotNull);
        expect(capturedOriginRect!.width, greaterThan(0));
        expect(capturedOriginRect!.height, greaterThan(0));
      },
    );

    // Context: ClassicPosterRailCarouselWidget switches from isLoading: true to an empty item list.
    // Expected result: Renders FullBleedMediaPosterSkeletonCardWidget placeholders while loading, and GlassEmptyStateWidget when empty.
    testWidgets(
      'classicPosterRail_loadingAndEmptyStates_rendersSkeletonsAndEmptyState',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: ClassicPosterRailCarouselWidget(
                  contract: MediaCarouselContract(
                    sectionTitle: 'Trending Now',
                    items: <MediaCarouselItemData>[],
                    isLoading: true,
                    emptyTitle: 'Nothing to show',
                    emptyMessage: 'Connect a server to browse media.',
                  ),
                ),
              ),
            ),
          ),
        );

        expect(
          find.byType(FullBleedMediaPosterSkeletonCardWidget),
          findsWidgets,
        );
        expect(find.byType(GlassEmptyStateWidget), findsNothing);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: ClassicPosterRailCarouselWidget(
                  contract: MediaCarouselContract(
                    sectionTitle: 'Trending Now',
                    items: <MediaCarouselItemData>[],
                    emptyTitle: 'Nothing to show',
                    emptyMessage: 'Connect a server to browse media.',
                  ),
                ),
              ),
            ),
          ),
        );

        expect(
          find.byType(FullBleedMediaPosterSkeletonCardWidget),
          findsNothing,
        );
        expect(find.byType(GlassEmptyStateWidget), findsOneWidget);
        expect(find.text('Nothing to show'), findsOneWidget);
        expect(find.text('Connect a server to browse media.'), findsOneWidget);
      },
    );

    // Context: SpotlightBackdropCarouselWidget renders populated items with a selection callback.
    // Expected result: Renders MediaSpotlightBackdropCardWidget with GlassReadabilityScrimWidget, zero BackdropFilter, and invokes onItemSelected on tap.
    testWidgets(
      'spotlightBackdrop_populatedItems_rendersReadabilityScrimAndInvokesCallback',
      (WidgetTester tester) async {
        MediaCarouselItemData? tappedItem;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: SpotlightBackdropCarouselWidget(
                  contract: MediaCarouselContract(
                    sectionTitle: 'Spotlight Picks',
                    items: sampleItems,
                    emptyTitle: 'Empty',
                    emptyMessage: 'No items',
                    onItemSelected: (MediaCarouselItemData item) {
                      tappedItem = item;
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(MediaSpotlightBackdropCardWidget), findsWidgets);
        expect(find.byType(GlassReadabilityScrimWidget), findsWidgets);
        expect(find.text('Solaris Horizon'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(find.text('Solaris Horizon'));
        await tester.pump();
        expect(tappedItem, sampleItems.first);
      },
    );

    // Context: Both carousel variants render simultaneously under Light theme with Reduced Transparency enabled.
    // Expected result: Both variants render cleanly with zero BackdropFilter layers inside scrolling cards and zero layout exceptions.
    testWidgets(
      'build_reducedTransparencyAndLightTheme_omitsBackdropFilterInBothVariants',
      (WidgetTester tester) async {
        const MediaCarouselContract contract = MediaCarouselContract(
          sectionTitle: 'Featured Media',
          items: sampleItems,
          emptyTitle: 'Empty',
          emptyMessage: 'No items',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(
              brightness: Brightness.light,
              reducedTransparency: true,
            ),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: <Widget>[
                    ClassicPosterRailCarouselWidget(contract: contract),
                    SizedBox(height: OpenfinSpacing.medium),
                    SpotlightBackdropCarouselWidget(contract: contract),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(find.byType(ClassicPosterRailCarouselWidget), findsOneWidget);
        expect(find.byType(SpotlightBackdropCarouselWidget), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
