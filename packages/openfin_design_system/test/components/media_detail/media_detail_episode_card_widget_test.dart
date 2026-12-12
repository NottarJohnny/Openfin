import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('MediaDetailEpisodeCardWidgetTest', () {
    Widget buildHarness({
      required MediaDetailEpisodeData episode,
      double cardWidth = 520,
      bool reducedTransparency = false,
    }) {
      return MaterialApp(
        theme: OpenfinThemeBuilder.buildThemeData(
          configuration: OpenfinThemeConfiguration(
            reducedTransparency: reducedTransparency,
          ),
          brightness: Brightness.dark,
        ),
        home: Scaffold(
          body: GlassDockInsetScope(
            bottomInset: 84,
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: cardWidth,
                  child: MediaDetailEpisodeCardWidget(episode: episode),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Context: A released playable Jellyfin episode with resume progress, watched badge, synopsis, and popover actions is rendered.
    // Expected result: Renders centered thumbnail Play overlay, full-width collapsible synopsis, trailing overflow button, zero BackdropFilter while closed, and triggers playback on thumbnail tap.
    testWidgets(
      'build_playableJellyfinEpisode_rendersPlayOverlaySynopsisAndTriggersPlay',
      (WidgetTester tester) async {
        bool watchPressed = false;
        final MediaDetailEpisodeData episode = MediaDetailEpisodeData(
          episodeKey: 'ep-101',
          episodeNumberLabel: 'E01',
          title: 'Good News About Hell',
          durationLabel: '57m',
          airDateLabel: '2022-02-18',
          overview: 'Mark is promoted to lead a team of office workers.',
          seeMoreLabel: 'See more',
          seeLessLabel: 'See less',
          progressFraction: 0.42,
          canWatch: true,
          watchTooltip: 'Resume episode',
          onWatchPressed: () {
            watchPressed = true;
          },
          moreActionsTooltip: 'More options',
          menuActions: <GlassPopoverMenuItemData>[
            GlassPopoverMenuItemData(
              id: 'toggle_watched_ep-101',
              label: 'Mark as watched',
              onSelected: () {},
            ),
            GlassPopoverMenuItemData(
              id: 'restart_episode_ep-101',
              label: 'Restart from beginning',
              onSelected: () {},
            ),
          ],
        );

        await tester.pumpWidget(buildHarness(episode: episode));
        await tester.pumpAndSettle();

        expect(find.text('E01 · Good News About Hell'), findsOneWidget);
        expect(find.text('57m'), findsOneWidget);
        expect(find.text('2022-02-18'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('episode_thumbnail_play_overlay')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('episode_more_options_ep-101')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('episode_synopsis_ep-101')),
          findsOneWidget,
        );
        expect(find.byType(GlassProgressBarWidget), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey<String>('episode_thumbnail_play_overlay')),
        );
        await tester.pump();

        expect(watchPressed, isTrue);
      },
    );

    // Context: User taps the trailing overflow button and then long-presses a Jellyfin episode card.
    // Expected result: Both gestures open the Liquid Glass anchored popover menu and selecting an action invokes its callback.
    testWidgets(
      'tapOverflowAndLongPress_jellyfinEpisode_opensPopoverAndInvokesActions',
      (WidgetTester tester) async {
        int watchedCount = 0;
        int restartCount = 0;
        final MediaDetailEpisodeData episode = MediaDetailEpisodeData(
          episodeKey: 'ep-102',
          episodeNumberLabel: 'E02',
          title: 'Half Loop',
          seeMoreLabel: 'See more',
          seeLessLabel: 'See less',
          moreActionsTooltip: 'More options',
          menuActions: <GlassPopoverMenuItemData>[
            GlassPopoverMenuItemData(
              id: 'toggle_watched',
              label: 'Mark as watched',
              onSelected: () => watchedCount += 1,
            ),
            GlassPopoverMenuItemData(
              id: 'restart_episode',
              label: 'Restart from beginning',
              onSelected: () => restartCount += 1,
            ),
          ],
        );

        await tester.pumpWidget(buildHarness(episode: episode));
        await tester.pumpAndSettle();

        // Tap overflow button -> select Mark as watched.
        await tester.tap(
          find.byKey(const ValueKey<String>('episode_more_options_ep-102')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mark as watched'), findsOneWidget);
        expect(find.text('Restart from beginning'), findsOneWidget);

        await tester.tap(
          find.byKey(
            const ValueKey<String>('glass_popover_item_toggle_watched'),
          ),
        );
        await tester.pumpAndSettle();
        expect(watchedCount, 1);

        // Long-press card -> select Restart from beginning.
        await tester.longPress(find.text('E02 · Half Loop'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('glass_popover_item_restart_episode'),
          ),
        );
        await tester.pumpAndSettle();
        expect(restartCount, 1);
      },
    );

    // Context: A Seerr episode card has canWatch == false and empty menuActions, and the user long-presses it.
    // Expected result: Renders the full-width synopsis while omitting the thumbnail Play overlay and trailing overflow button, and ignores long-press.
    testWidgets(
      'build_seerrEpisodeWithoutActions_omitsPlayOverlayOverflowAndIgnoresLongPress',
      (WidgetTester tester) async {
        const MediaDetailEpisodeData seerrEpisode = MediaDetailEpisodeData(
          episodeKey: 'tmdb_1_s1_e1',
          episodeNumberLabel: 'E01',
          title: 'Pilot',
          airDateLabel: '2025-01-10',
          overview: 'Seerr full-width synopsis description.',
          seeMoreLabel: 'See more',
          seeLessLabel: 'See less',
        );

        await tester.pumpWidget(buildHarness(episode: seerrEpisode));
        await tester.pumpAndSettle();

        expect(find.text('E01 · Pilot'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('episode_synopsis_tmdb_1_s1_e1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('episode_thumbnail_play_overlay')),
          findsNothing,
        );
        expect(
          find.byKey(
            const ValueKey<String>('episode_more_options_tmdb_1_s1_e1'),
          ),
          findsNothing,
        );

        await tester.longPress(find.text('E01 · Pilot'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('glass_anchored_popover_surface_downward'),
          ),
          findsNothing,
        );
        expect(
          find.byKey(
            const ValueKey<String>('glass_anchored_popover_surface_upward'),
          ),
          findsNothing,
        );
      },
    );

    // Context: An episode has isActionLoading == true while a watched mutation is in flight.
    // Expected result: Disables the trailing overflow button and ignores long-press menu activation.
    testWidgets('build_actionLoading_blocksOverflowTapAndLongPress', (
      WidgetTester tester,
    ) async {
      final MediaDetailEpisodeData loadingEpisode = MediaDetailEpisodeData(
        episodeKey: 'ep-loading',
        episodeNumberLabel: 'E03',
        title: 'In Perpetuity',
        seeMoreLabel: 'See more',
        seeLessLabel: 'See less',
        moreActionsTooltip: 'More options',
        isActionLoading: true,
        menuActions: <GlassPopoverMenuItemData>[
          GlassPopoverMenuItemData(
            id: 'toggle_watched',
            label: 'Mark as watched',
            onSelected: () {},
          ),
        ],
      );

      await tester.pumpWidget(buildHarness(episode: loadingEpisode));
      await tester.pump();

      final GlassIconActionButtonWidget moreButton = tester.widget(
        find.byKey(const ValueKey<String>('episode_more_options_ep-loading')),
      );
      expect(moreButton.onPressed, isNull);
      expect(moreButton.isLoading, isTrue);

      await tester.longPress(find.text('E03 · In Perpetuity'));
      await tester.pump();

      expect(find.text('Mark as watched'), findsNothing);
    });
  });
}
