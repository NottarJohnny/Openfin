import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('SpotlightBackdropCarouselWidgetTest', () {
    // Context: MediaCarouselItemData has both imageUrl and backdropImageUrl vs only imageUrl.
    // Expected result: effectiveBackdropImageUrl prefers backdropImageUrl when non-blank and falls back to imageUrl otherwise.
    test('effectiveBackdropImageUrl_prefersBackdropAndFallsBackToPoster', () {
      const MediaCarouselItemData withBackdrop = MediaCarouselItemData(
        id: 'movie-1',
        title: 'Dune',
        imageUrl: 'https://image.tmdb.org/t/p/w500/poster.jpg',
        backdropImageUrl: 'https://image.tmdb.org/t/p/w1280/backdrop.jpg',
      );
      const MediaCarouselItemData posterOnly = MediaCarouselItemData(
        id: 'movie-2',
        title: 'Arrival',
        imageUrl: 'https://image.tmdb.org/t/p/w500/arrival.jpg',
      );

      expect(
        withBackdrop.effectiveBackdropImageUrl,
        'https://image.tmdb.org/t/p/w1280/backdrop.jpg',
      );
      expect(
        posterOnly.effectiveBackdropImageUrl,
        'https://image.tmdb.org/t/p/w500/arrival.jpg',
      );
    });

    // Context: Rendering SpotlightBackdropCarouselWidget with scrollStorageId, See All CTA, and two items.
    // Expected result: Attaches PageStorageKey('spotlight_rail_<id>'), renders zero BackdropFilter inside cards, invokes onSeeAllPressed, and triggers onEndReached on swiping to the last item.
    testWidgets(
      'build_withScrollStorageIdAndItems_preservesKeyAndFiresCallbacks',
      (WidgetTester tester) async {
        int seeAllCalls = 0;
        int endReachedCalls = 0;
        String? selectedId;

        final List<MediaCarouselItemData> items = <MediaCarouselItemData>[
          const MediaCarouselItemData(
            id: 'movie-1',
            title: 'Dune: Part Two',
            subtitle: '2024',
            badgeLabel: 'Available',
            badgeTone: GlassStatusTone.positive,
          ),
          const MediaCarouselItemData(
            id: 'movie-2',
            title: 'Blade Runner 2049',
            subtitle: '2017',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: OpenfinThemeBuilder.buildThemeData(
              configuration: const OpenfinThemeConfiguration(),
              brightness: Brightness.dark,
            ),
            home: Scaffold(
              body: SizedBox(
                width: 400,
                child: SpotlightBackdropCarouselWidget(
                  contract: MediaCarouselContract(
                    sectionTitle: 'Popular Movies',
                    items: items,
                    emptyTitle: 'Empty',
                    emptyMessage: 'Nothing here',
                    scrollStorageId: 'popular_movies',
                    seeAllLabel: 'See All',
                    onSeeAllPressed: () => seeAllCalls++,
                    onItemSelected: (MediaCarouselItemData item) {
                      selectedId = item.id;
                    },
                    onEndReached: () => endReachedCalls++,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsNothing);
        expect(
          find.byKey(
            const PageStorageKey<String>('spotlight_rail_popular_movies'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('See All'));
        await tester.pump();
        expect(seeAllCalls, 1);

        await tester.tap(
          find.byKey(const ValueKey<String>('media_spotlight_card_movie-1')),
        );
        await tester.pump();
        expect(selectedId, 'movie-1');

        await tester.drag(find.byType(PageView), const Offset(-350, 0));
        await tester.pumpAndSettle();
        expect(endReachedCalls, 1);
      },
    );

    // Context: SpotlightBackdropCarouselWidget renders 5 items inside an expanded 1200dp viewport.
    // Expected result: Caps each MediaSpotlightBackdropCardWidget width at <= 260dp with 16:9 height (~146dp), shows multiple cards simultaneously, zero BackdropFilter, and zero layout overflow.
    testWidgets(
      'build_expandedViewport_rendersCompactCardsWithDynamicViewportFraction',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 760);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final List<MediaCarouselItemData> items =
            List<MediaCarouselItemData>.generate(
              5,
              (int index) => MediaCarouselItemData(
                id: 'movie-$index',
                title: 'Spotlight Film $index',
                subtitle: '2025 • Movie',
                ratingLabel: '8.$index',
                badgeLabel: 'Available',
                badgeTone: GlassStatusTone.positive,
              ),
            );

        await tester.pumpWidget(
          MaterialApp(
            theme: OpenfinThemeBuilder.buildThemeData(
              configuration: const OpenfinThemeConfiguration(),
              brightness: Brightness.dark,
            ),
            home: Scaffold(
              body: SizedBox(
                width: 1200,
                child: SpotlightBackdropCarouselWidget(
                  contract: MediaCarouselContract(
                    sectionTitle: 'Trending Now',
                    items: items,
                    emptyTitle: 'Empty',
                    emptyMessage: 'Nothing here',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder cardFinder = find.byType(MediaSpotlightBackdropCardWidget);
        final int renderedCardCount = tester.widgetList(cardFinder).length;
        expect(renderedCardCount, greaterThanOrEqualTo(3));
        expect(find.byType(BackdropFilter), findsNothing);
        expect(tester.takeException(), isNull);

        for (int index = 0; index < renderedCardCount; index++) {
          final Size cardSize = tester.getSize(cardFinder.at(index));
          expect(cardSize.width, lessThanOrEqualTo(260.0));
          expect(
            cardSize.height,
            closeTo(
              cardSize.width /
                  MediaSpotlightBackdropCardWidget.backdropAspectRatio,
              1.0,
            ),
          );
        }
      },
    );

    // Context: SpotlightBackdropCarouselWidget renders on a compact 360dp viewport with onItemSelectedWithOrigin wired.
    // Expected result: Card width respects minimum width (>= 220dp), height >= 132dp, and tapping invokes onItemSelectedWithOrigin with a valid non-null Rect.
    testWidgets('build_compactViewport_preservesMinimumWidthAndTapOriginRect', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      MediaCarouselItemData? selectedItem;
      Rect? capturedOriginRect;

      const List<MediaCarouselItemData> items = <MediaCarouselItemData>[
        MediaCarouselItemData(
          id: 'compact-1',
          title: 'Arrival',
          subtitle: '2016 • Movie',
          ratingLabel: '7.9',
        ),
        MediaCarouselItemData(
          id: 'compact-2',
          title: 'Dune',
          subtitle: '2021 • Movie',
          ratingLabel: '8.1',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: OpenfinThemeBuilder.buildThemeData(
            configuration: const OpenfinThemeConfiguration(),
            brightness: Brightness.dark,
          ),
          home: Scaffold(
            body: SizedBox(
              width: 360,
              child: SpotlightBackdropCarouselWidget(
                contract: MediaCarouselContract(
                  sectionTitle: 'Popular Movies',
                  items: items,
                  emptyTitle: 'Empty',
                  emptyMessage: 'Nothing here',
                  onItemSelectedWithOrigin:
                      (MediaCarouselItemData item, Rect? sourceGlobalRect) {
                        selectedItem = item;
                        capturedOriginRect = sourceGlobalRect;
                      },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder firstCard = find.byKey(
        const ValueKey<String>('media_spotlight_card_compact-1'),
      );
      final Size cardSize = tester.getSize(firstCard);
      expect(cardSize.width, greaterThanOrEqualTo(220.0));
      expect(cardSize.height, greaterThanOrEqualTo(132.0));
      expect(find.byType(BackdropFilter), findsNothing);

      await tester.tap(firstCard);
      await tester.pump();

      expect(selectedItem, items.first);
      expect(capturedOriginRect, isNotNull);
      expect(capturedOriginRect!.width, greaterThan(0));
      expect(capturedOriginRect!.height, greaterThan(0));
    });
  });
}
