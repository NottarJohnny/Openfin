import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('StandardPosterMediaDetailWidgetTest', () {
    Widget buildTestApp({
      required Widget child,
      bool reducedTransparency = false,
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
          data: MediaQueryData(size: surfaceSize),
          child: Scaffold(
            body: GlassDockInsetScope(bottomInset: 84, child: child),
          ),
        ),
      );
    }

    // Context: A complete MediaDetailContract with poster header, primary/genre/technical/audio/subtitle pills, synopsis, action bar, and episodes is rendered.
    // Expected result: All sections render cleanly without BackdropFilter layers inside the scrolling detail pane and invoke callbacks on interaction.
    testWidgets(
      'build_fullContract_rendersPosterPillsSynopsisActionBarAndEpisodes',
      (WidgetTester tester) async {
        bool primaryPressed = false;
        bool favoritePressed = false;
        int? selectedSeason;

        final MediaDetailContract contract = MediaDetailContract(
          title: 'Andor',
          tagline: 'One Way Out',
          overview: 'Cassian Andor embarks on a path to become a rebel hero.',
          seeMoreLabel: 'See more',
          seeLessLabel: 'See less',
          resumeProgressFraction: 0.45,
          primaryPills: const <MediaDetailPillData>[
            MediaDetailPillData(label: '2022–2025'),
            MediaDetailPillData(label: '2 Seasons'),
            MediaDetailPillData(label: '8.4', icon: Icons.star_rounded),
          ],
          genrePills: const <MediaDetailPillData>[
            MediaDetailPillData(label: 'Sci-Fi'),
            MediaDetailPillData(label: 'Thriller'),
          ],
          technicalPills: const <MediaDetailPillData>[
            MediaDetailPillData(label: '4K'),
            MediaDetailPillData(label: 'DV'),
            MediaDetailPillData(label: 'Dolby Atmos'),
          ],
          audioLanguagePills: const <MediaDetailLanguagePillData>[
            MediaDetailLanguagePillData(
              languageCode: 'en',
              semanticsLabel: 'English audio',
            ),
          ],
          subtitleLanguagePills: const <MediaDetailLanguagePillData>[
            MediaDetailLanguagePillData(
              languageCode: 'fr',
              semanticsLabel: 'French subtitles',
              isSubtitle: true,
            ),
          ],
          primaryAction: MediaDetailActionData(
            label: 'Resume',
            icon: Icons.play_arrow_rounded,
            onPressed: () {
              primaryPressed = true;
            },
          ),
          secondaryActions: <MediaDetailSecondaryActionData>[
            MediaDetailSecondaryActionData(
              tooltip: 'Favorite',
              icon: Icons.favorite_border_rounded,
              onPressed: () {
                favoritePressed = true;
              },
            ),
          ],
          episodesSection: MediaDetailEpisodesSectionData(
            seasons: <MediaDetailSeasonData>[
              MediaDetailSeasonData(
                seasonNumber: 1,
                label: 'Season 1',
                isSelected: true,
                onSelected: () {
                  selectedSeason = 1;
                },
              ),
              MediaDetailSeasonData(
                seasonNumber: 2,
                label: 'Season 2',
                isSelected: false,
                onSelected: () {
                  selectedSeason = 2;
                },
              ),
            ],
            episodes: const <MediaDetailEpisodeData>[
              MediaDetailEpisodeData(
                episodeKey: 's1e1',
                episodeNumberLabel: 'E01',
                title: 'Kassa',
                durationLabel: '42m',
                airDateLabel: '2022-09-21',
                overview: 'Cassian searches for his sister on Morlana One.',
                seeMoreLabel: 'See more',
                seeLessLabel: 'See less',
                canWatch: true,
                watchTooltip: 'Watch Kassa',
              ),
            ],
            emptySeasonsMessage: 'No seasons available',
            emptyEpisodesMessage: 'No episodes available',
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            child: StandardPosterMediaDetailWidget(contract: contract),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Andor'), findsOneWidget);
        expect(find.text('One Way Out'), findsOneWidget);
        expect(find.text('2022–2025'), findsOneWidget);
        expect(find.text('Sci-Fi'), findsOneWidget);
        expect(find.text('4K'), findsOneWidget);
        expect(find.text('Dolby Atmos'), findsOneWidget);
        expect(find.text('Resume'), findsOneWidget);
        expect(find.text('Season 1'), findsOneWidget);
        expect(find.text('Season 2'), findsOneWidget);
        expect(find.text('E01 · Kassa'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(find.text('Resume'));
        await tester.pump();
        expect(primaryPressed, isTrue);

        await tester.tap(find.byTooltip('Favorite'));
        await tester.pump();
        expect(favoritePressed, isTrue);

        await tester.tap(find.text('Season 2'));
        await tester.pump();
        expect(selectedSeason, 2);
      },
    );

    // Context: Reduced Transparency mode is enabled in OpenfinTheme.
    // Expected result: StandardPosterMediaDetailWidget renders all content cleanly with zero BackdropFilter widgets.
    testWidgets(
      'build_reducedTransparencyEnabled_rendersWithoutBackdropFilter',
      (WidgetTester tester) async {
        final MediaDetailContract contract = MediaDetailContract(
          title: 'Dune',
          overview:
              'Feature adaptation of Frank Herbert science fiction novel.',
          seeMoreLabel: 'See more',
          seeLessLabel: 'See less',
          primaryPills: const <MediaDetailPillData>[
            MediaDetailPillData(label: '2021'),
          ],
          primaryAction: const MediaDetailActionData(
            label: 'Watch',
            icon: Icons.play_arrow_rounded,
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            reducedTransparency: true,
            child: StandardPosterMediaDetailWidget(contract: contract),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Dune'), findsOneWidget);
        expect(find.text('Watch'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    // Context: A synopsis exceeds the collapsed line limit inside CollapsibleSynopsisTextWidget.
    // Expected result: Renders "See more", expands to "See less" when tapped, and collapses back to "See more" on second tap.
    testWidgets('collapsibleSynopsis_longText_togglesSeeMoreAndSeeLess', (
      WidgetTester tester,
    ) async {
      final String longSynopsis = List<String>.filled(
        3,
        'Paul Atreides unites with Chani and the Fremen while seeking revenge '
        'against the conspirators who destroyed his family.',
      ).join(' ');

      await tester.pumpWidget(
        buildTestApp(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: 320,
              child: CollapsibleSynopsisTextWidget(
                text: longSynopsis,
                seeMoreLabel: 'See more',
                seeLessLabel: 'See less',
                collapsedMaxLines: 2,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('See more'), findsOneWidget);
      expect(find.text('See less'), findsNothing);

      await tester.tap(find.text('See more'));
      await tester.pumpAndSettle();

      expect(find.text('See less'), findsOneWidget);
      expect(find.text('See more'), findsNothing);

      await tester.ensureVisible(find.text('See less'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('See less'));
      await tester.pumpAndSettle();

      expect(find.text('See more'), findsOneWidget);
    });

    // Context: An unreleased episode card has upcomingBadgeLabel set and canWatch == false / onWatchPressed == null.
    // Expected result: Renders the "Upcoming" badge and omits the thumbnail Play/Resume overlay cleanly.
    testWidgets(
      'episodeCard_unreleasedEpisode_omitsPlayOverlayAndShowsUpcoming',
      (WidgetTester tester) async {
        const MediaDetailEpisodeData unreleasedEpisode = MediaDetailEpisodeData(
          episodeKey: 's2e9',
          episodeNumberLabel: 'E09',
          title: 'Future Finale',
          airDateLabel: '2099-05-01',
          upcomingBadgeLabel: 'Upcoming',
          overview: 'Coming soon.',
          seeMoreLabel: 'See more',
          seeLessLabel: 'See less',
          watchTooltip: 'Watch Future Finale',
        );

        await tester.pumpWidget(
          buildTestApp(
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: MediaDetailEpisodeCardWidget(episode: unreleasedEpisode),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('E09 · Future Finale'), findsOneWidget);
        expect(find.text('Upcoming'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('episode_thumbnail_play_overlay')),
          findsNothing,
        );
      },
    );

    // Context: A series detail screen has an ambient trailer header and a wide horizontal season pill rail.
    // Expected result: Scrolling the nested horizontal season rail never triggers onHeaderVisibilityChanged, whereas scrolling the primary vertical detail view past the header does.
    testWidgets(
      'scroll_horizontalSeasonRail_doesNotTriggerOnHeaderVisibilityChanged',
      (WidgetTester tester) async {
        final List<bool> visibilityEvents = <bool>[];
        final List<MediaDetailSeasonData> manySeasons =
            List<MediaDetailSeasonData>.generate(12, (int index) {
              final int seasonNumber = index + 1;
              return MediaDetailSeasonData(
                seasonNumber: seasonNumber,
                label: 'Season $seasonNumber',
                isSelected: seasonNumber == 1,
                onSelected: () {},
              );
            });
        final List<MediaDetailEpisodeData> manyEpisodes =
            List<MediaDetailEpisodeData>.generate(10, (int index) {
              final int episodeNumber = index + 1;
              return MediaDetailEpisodeData(
                episodeKey: 's1e$episodeNumber',
                episodeNumberLabel: 'E0$episodeNumber',
                title: 'Episode $episodeNumber',
                durationLabel: '45m',
                overview: 'Detailed episode overview text.',
                seeMoreLabel: 'See more',
                seeLessLabel: 'See less',
              );
            });

        final MediaDetailContract contract = MediaDetailContract(
          title: 'Andor',
          overview: 'Rebellion against the Empire.',
          seeMoreLabel: 'See more',
          seeLessLabel: 'See less',
          ambientTrailerHeader: MediaDetailAmbientHeaderData(
            isVideoVisible: false,
            showMuteToggle: false,
            isMuted: true,
            muteTooltip: 'Mute',
            unmuteTooltip: 'Unmute',
            onToggleMute: () {},
            onHeaderVisibilityChanged: visibilityEvents.add,
          ),
          episodesSection: MediaDetailEpisodesSectionData(
            seasons: manySeasons,
            episodes: manyEpisodes,
            emptySeasonsMessage: 'No seasons',
            emptyEpisodesMessage: 'No episodes',
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            surfaceSize: const Size(390, 640),
            child: StandardPosterMediaDetailWidget(contract: contract),
          ),
        );
        await tester.pumpAndSettle();

        // Scroll horizontally on the season pill rail.
        await tester.drag(find.text('Season 1'), const Offset(-240, 0));
        await tester.pumpAndSettle();
        expect(visibilityEvents, isEmpty);

        // Scroll vertically past the ambient header to confirm vertical notifications still fire.
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -500),
        );
        await tester.pumpAndSettle();
        expect(visibilityEvents, contains(false));
      },
    );

    // Context: A TV series MediaDetailContract includes genre/technical pills, a populated creditsSection, and an episodesSection.
    // Expected result: StandardPosterMediaDetailWidget renders MediaDetailCreditsSectionWidget strictly after the pills and strictly before the Seasons/Episodes section.
    testWidgets(
      'build_seriesWithCredits_placesCreditsAfterPillsAndBeforeEpisodesSection',
      (WidgetTester tester) async {
        final MediaDetailContract contract = MediaDetailContract(
          title: 'Severance',
          overview: 'Employees undergo a surgical memory-splitting procedure.',
          seeMoreLabel: 'See more',
          seeLessLabel: 'See less',
          genrePills: const <MediaDetailPillData>[
            MediaDetailPillData(label: 'Sci-Fi'),
          ],
          creditsSection: MediaDetailCreditsSectionData(
            creditRows: const <MediaDetailCreditRowData>[
              MediaDetailCreditRowData(label: 'Creator', value: 'Dan Erickson'),
              MediaDetailCreditRowData(label: 'Network', value: 'Apple TV+'),
            ],
            castSectionTitle: 'Cast',
            castMembers: const <MediaDetailCastMemberData>[
              MediaDetailCastMemberData(
                memberKey: 'cast_adam',
                name: 'Adam Scott',
                role: 'Mark Scout',
                semanticsLabel: 'Adam Scott as Mark Scout',
              ),
            ],
          ),
          episodesSection: MediaDetailEpisodesSectionData(
            seasons: <MediaDetailSeasonData>[
              MediaDetailSeasonData(
                seasonNumber: 1,
                label: 'Season 1',
                isSelected: true,
                onSelected: () {},
              ),
            ],
            episodes: const <MediaDetailEpisodeData>[
              MediaDetailEpisodeData(
                episodeKey: 's1e1',
                episodeNumberLabel: 'E01',
                title: 'Good News About Hell',
                overview: 'Mark is promoted.',
                seeMoreLabel: 'See more',
                seeLessLabel: 'See less',
              ),
            ],
            emptySeasonsMessage: 'No seasons',
            emptyEpisodesMessage: 'No episodes',
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            surfaceSize: const Size(520, 1400),
            child: StandardPosterMediaDetailWidget(contract: contract),
          ),
        );
        await tester.pumpAndSettle();

        final Finder pillsFinder = find.byType(
          MediaDetailMetadataPillsRowWidget,
        );
        final Finder creditsFinder = find.byType(
          MediaDetailCreditsSectionWidget,
        );
        final Finder seasonsFinder = find.byType(
          MediaDetailSeasonPillRailWidget,
        );

        expect(pillsFinder, findsOneWidget);
        expect(creditsFinder, findsOneWidget);
        expect(seasonsFinder, findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        final double pillsBottom = tester.getBottomLeft(pillsFinder).dy;
        final double creditsTop = tester.getTopLeft(creditsFinder).dy;
        final double creditsBottom = tester.getBottomLeft(creditsFinder).dy;
        final double seasonsTop = tester.getTopLeft(seasonsFinder).dy;

        expect(creditsTop, greaterThanOrEqualTo(pillsBottom));
        expect(seasonsTop, greaterThanOrEqualTo(creditsBottom));
      },
    );

    // Context: MediaDetailContract provides null creditsSection or an empty MediaDetailCreditsSectionData.
    // Expected result: StandardPosterMediaDetailWidget omits MediaDetailCreditsSectionWidget completely with identical vertical spacing between pills and seasons.
    testWidgets('build_nullOrEmptyCredits_rendersNoCreditsWidgetOrExtraGap', (
      WidgetTester tester,
    ) async {
      MediaDetailContract buildContract(
        MediaDetailCreditsSectionData? creditsSection,
      ) {
        return MediaDetailContract(
          title: 'Severance',
          overview: 'Employees undergo a procedure.',
          seeMoreLabel: 'See more',
          seeLessLabel: 'See less',
          genrePills: const <MediaDetailPillData>[
            MediaDetailPillData(label: 'Drama'),
          ],
          creditsSection: creditsSection,
          episodesSection: MediaDetailEpisodesSectionData(
            seasons: <MediaDetailSeasonData>[
              MediaDetailSeasonData(
                seasonNumber: 1,
                label: 'Season 1',
                isSelected: true,
                onSelected: () {},
              ),
            ],
            episodes: const <MediaDetailEpisodeData>[],
            emptySeasonsMessage: 'No seasons',
            emptyEpisodesMessage: 'No episodes',
          ),
        );
      }

      await tester.pumpWidget(
        buildTestApp(
          child: StandardPosterMediaDetailWidget(contract: buildContract(null)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MediaDetailCreditsSectionWidget), findsNothing);
      final double nullGap =
          tester.getTopLeft(find.byType(MediaDetailSeasonPillRailWidget)).dy -
          tester
              .getBottomLeft(find.byType(MediaDetailMetadataPillsRowWidget))
              .dy;

      await tester.pumpWidget(
        buildTestApp(
          child: StandardPosterMediaDetailWidget(
            contract: buildContract(MediaDetailCreditsSectionData()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MediaDetailCreditsSectionWidget), findsNothing);
      final double emptyGap =
          tester.getTopLeft(find.byType(MediaDetailSeasonPillRailWidget)).dy -
          tester
              .getBottomLeft(find.byType(MediaDetailMetadataPillsRowWidget))
              .dy;

      expect(emptyGap, equals(nullGap));
    });
  });
}
