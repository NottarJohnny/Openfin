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
  });
}
