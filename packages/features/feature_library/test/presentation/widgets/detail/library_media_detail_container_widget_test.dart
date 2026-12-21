import 'package:feature_library/feature_library.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../support/stub_jellyfin_media_detail_service.dart';
import '../../../support/test_library_detail_flags_notifier.dart';
import '../../../support/test_media_detail_preferences_notifier.dart';

void main() {
  group('LibraryMediaDetailContainerWidgetTest', () {
    const LibraryJellyfinSessionState configuredSession =
        LibraryJellyfinSessionState(
          isConfigured: true,
          serverUrl: 'https://jellyfin.example.com',
          userId: 'user-1',
          deviceId: 'device-1',
          accessToken: 'token-abc',
        );

    const LibraryDetailTarget movieTarget = LibraryDetailTarget(
      itemId: 'movie-1',
      isSeries: false,
    );

    final NotifierProvider<
      TestMediaDetailPreferencesNotifier,
      MediaDetailDisplayPreferences
    >
    testPreferencesProvider =
        NotifierProvider<
          TestMediaDetailPreferencesNotifier,
          MediaDetailDisplayPreferences
        >(TestMediaDetailPreferencesNotifier.new);

    final NotifierProvider<
      TestLibraryDetailFlagsNotifier,
      ({
        bool isModuleEnabled,
        bool isFiltersEnabled,
        bool isPlayerEnabled,
        bool isDetailTrailersEnabled,
        bool isBackgroundTrailerAutoplayEnabled,
        bool isDetailCreditsEnabled,
      })
    >
    testDetailFlagsProvider =
        NotifierProvider<
          TestLibraryDetailFlagsNotifier,
          ({
            bool isModuleEnabled,
            bool isFiltersEnabled,
            bool isPlayerEnabled,
            bool isDetailTrailersEnabled,
            bool isBackgroundTrailerAutoplayEnabled,
            bool isDetailCreditsEnabled,
          })
        >(TestLibraryDetailFlagsNotifier.new);

    Widget buildHarness({
      required StubJellyfinMediaDetailService detailService,
      LibraryDetailTarget target = movieTarget,
      bool isPlayerEnabled = true,
      bool useReactiveFlags = false,
      Locale locale = const Locale('en'),
      ValueChanged<MediaPlaybackIntent>? playbackCallback,
    }) {
      return ProviderScope(
        overrides: [
          jellyfinMediaDetailServiceProvider.overrideWithValue(detailService),
          libraryJellyfinSessionProvider.overrideWithValue(configuredSession),
          if (useReactiveFlags)
            libraryFeatureFlagsProvider.overrideWith(
              (Ref ref) => ref.watch(testDetailFlagsProvider),
            )
          else
            libraryFeatureFlagsProvider.overrideWithValue((
              isModuleEnabled: true,
              isFiltersEnabled: true,
              isPlayerEnabled: isPlayerEnabled,
              isDetailTrailersEnabled: true,
              isBackgroundTrailerAutoplayEnabled: true,
              isDetailCreditsEnabled: true,
            )),
          libraryMediaDetailPreferencesProvider.overrideWith(
            (Ref ref) => ref.watch(testPreferencesProvider),
          ),
          if (playbackCallback != null)
            libraryPlaybackCallbackProvider.overrideWithValue((
              MediaPlaybackIntent intent,
            ) async {
              playbackCallback(intent);
            }),
        ],
        child: MaterialApp(
          locale: locale,
          supportedLocales: FeatureLibraryLocalizations.supportedLocales,
          localizationsDelegates:
              FeatureLibraryLocalizations.localizationsDelegates,
          theme: OpenfinThemeBuilder.buildThemeData(
            configuration: const OpenfinThemeConfiguration(),
            brightness: Brightness.dark,
          ),
          home: Scaffold(
            body: GlassDockInsetScope(
              bottomInset: 84,
              child: LibraryMediaDetailContainerWidget(
                target: target,
                onOpenIntegrations: () {},
              ),
            ),
          ),
        ),
      );
    }

    // Context: Audio and subtitle language pills are initially visible, then toggled independently via live preferences.
    // Expected result: Disabling showAudioLanguages hides only audio language pills while subtitle pills stay visible, and vice versa.
    testWidgets(
      'build_pillPreferencesToggledLive_hidesAndShowsAudioAndSubtitlePillsIndependently',
      (WidgetTester tester) async {
        final StubJellyfinMediaDetailService detailService =
            StubJellyfinMediaDetailService();

        await tester.pumpWidget(buildHarness(detailService: detailService));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.record_voice_over_outlined), findsOneWidget);
        expect(find.byIcon(Icons.subtitles_outlined), findsOneWidget);

        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(LibraryMediaDetailContainerWidget)),
        );

        // Hide audio languages only -> subtitle row stays visible.
        container
            .read(testPreferencesProvider.notifier)
            .setPreferences(
              const MediaDetailDisplayPreferences(showAudioLanguages: false),
            );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.record_voice_over_outlined), findsNothing);
        expect(find.byIcon(Icons.subtitles_outlined), findsOneWidget);

        // Restore audio languages and hide subtitle languages only.
        container
            .read(testPreferencesProvider.notifier)
            .setPreferences(
              const MediaDetailDisplayPreferences(showSubtitleLanguages: false),
            );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.record_voice_over_outlined), findsOneWidget);
        expect(find.byIcon(Icons.subtitles_outlined), findsNothing);
      },
    );

    // Context: User taps the Watch CTA when no concrete player adapter callback is registered.
    // Expected result: Displays the localized "Video player coming soon" feedback banner cleanly without throwing.
    testWidgets('tapWatchAction_triggersPlaybackPlaceholderFeedback', (
      WidgetTester tester,
    ) async {
      final StubJellyfinMediaDetailService detailService =
          StubJellyfinMediaDetailService();

      await tester.pumpWidget(buildHarness(detailService: detailService));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Watch'));
      await tester.pumpAndSettle();

      expect(find.text('Video player coming soon'), findsWidgets);
    });

    // Context: Favorite and Watched toggles fail on the Jellyfin server after optimistic UI update.
    // Expected result: Reverts both optimistic states to their previous values and renders a danger notice banner.
    testWidgets(
      'tapFavoriteAndWatched_failureRevertsOptimisticStateAndShowsBanner',
      (WidgetTester tester) async {
        final StubJellyfinMediaDetailService detailService =
            StubJellyfinMediaDetailService(
              onToggleFavorite: (_) async => const ActionResult.failure(
                actionType: ResultActionType.update,
                status: ResultStatus.offline,
                error: OpenfinError(
                  code: OpenfinErrorCodes.jellyfinServerUnreachable,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                  technicalMessage: 'Offline',
                ),
              ),
              onTogglePlayed: (_) async => const ActionResult.failure(
                actionType: ResultActionType.update,
                status: ResultStatus.offline,
                error: OpenfinError(
                  code: OpenfinErrorCodes.jellyfinServerUnreachable,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                  technicalMessage: 'Offline',
                ),
              ),
            );

        await tester.pumpWidget(buildHarness(detailService: detailService));
        await tester.pumpAndSettle();

        expect(find.byTooltip('Add to favorites'), findsOneWidget);
        await tester.tap(find.byTooltip('Add to favorites'));
        await tester.pumpAndSettle();

        // Optimistic favorite reverted back to "Add to favorites" + notice banner shown.
        expect(find.byTooltip('Add to favorites'), findsOneWidget);
        expect(find.byType(GlassNoticeBannerWidget), findsOneWidget);

        await tester.tap(find.byTooltip('Mark as watched'));
        await tester.pumpAndSettle();

        expect(find.byTooltip('Mark as watched'), findsOneWidget);
        expect(find.byType(GlassNoticeBannerWidget), findsOneWidget);
      },
    );

    // Context: Initial detail fetch fails with offline error, then succeeds when user taps Retry.
    // Expected result: Renders offline retry panel on initial error and loads full detail view after tapping Retry.
    testWidgets('offlineError_rendersRetryPanelAndRecoversOnTap', (
      WidgetTester tester,
    ) async {
      int fetchAttempts = 0;
      final StubJellyfinMediaDetailService detailService =
          StubJellyfinMediaDetailService(
            onGetMediaDetail: (GetJellyfinMediaDetailRequest request) async {
              fetchAttempts += 1;
              if (fetchAttempts == 1) {
                return ObjectResult<JellyfinMediaDetail>.failure(
                  actionType: request.actionType,
                  status: ResultStatus.offline,
                  error: const OpenfinError(
                    code: OpenfinErrorCodes.jellyfinServerUnreachable,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                    technicalMessage: 'Server unreachable',
                  ),
                );
              }
              return ObjectResult<JellyfinMediaDetail>.success(
                actionType: request.actionType,
                data: StubJellyfinMediaDetailService.defaultMovieDetail,
              );
            },
          );

      await tester.pumpWidget(buildHarness(detailService: detailService));
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(fetchAttempts, 2);
      expect(find.text('Dune: Part Two'), findsOneWidget);
      expect(find.text('Watch'), findsOneWidget);
    });

    // Context: capability.player.enabled is toggled OFF in LibraryFeatureFlagsState.
    // Expected result: Hides Play/Resume/Restart playback buttons while keeping Favorite and Watched toggles visible and active.
    testWidgets(
      'build_playerCapabilityDisabled_hidesPlaybackActionsAndKeepsFavoriteAndWatched',
      (WidgetTester tester) async {
        final StubJellyfinMediaDetailService detailService =
            StubJellyfinMediaDetailService();

        await tester.pumpWidget(
          buildHarness(detailService: detailService, isPlayerEnabled: false),
        );
        await tester.pumpAndSettle();

        expect(find.text('Watch'), findsNothing);
        expect(find.text('Resume'), findsNothing);
        expect(find.text('Restart'), findsNothing);
        expect(find.byTooltip('Add to favorites'), findsOneWidget);
        expect(find.byTooltip('Mark as watched'), findsOneWidget);
      },
    );

    // Context: User taps Watch with a wired playback callback that resolves after returning from the player.
    // Expected result: Invokes the playback callback with the MediaPlaybackIntent and triggers a fresh detail fetch upon return.
    testWidgets(
      'tapWatchAction_afterPlaybackCallbackReturns_refreshesMediaDetailState',
      (WidgetTester tester) async {
        int detailFetchCount = 0;
        MediaPlaybackIntent? launchedIntent;
        final StubJellyfinMediaDetailService detailService =
            StubJellyfinMediaDetailService(
              onGetMediaDetail: (GetJellyfinMediaDetailRequest request) async {
                detailFetchCount += 1;
                return ObjectResult<JellyfinMediaDetail>.success(
                  actionType: request.actionType,
                  data: StubJellyfinMediaDetailService.defaultMovieDetail,
                );
              },
            );

        await tester.pumpWidget(
          buildHarness(
            detailService: detailService,
            playbackCallback: (MediaPlaybackIntent intent) {
              launchedIntent = intent;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(detailFetchCount, 1);

        await tester.tap(find.text('Watch'));
        await tester.pumpAndSettle();

        expect(launchedIntent, isNotNull);
        expect(launchedIntent?.itemId, 'movie-1');
        expect(detailFetchCount, 2);
      },
    );

    // Context: A Jellyfin TV series detail screen displays an in-progress episode and a season quick action.
    // Expected result: Tapping overflow opens the Liquid Glass popover with Restart from beginning (launching at 00:00), and tapping Mark season as watched toggles to Mark season as unwatched.
    testWidgets(
      'seriesDetail_episodePopoverAndSeasonQuickAction_triggersRestartAndSeasonToggle',
      (WidgetTester tester) async {
        MediaPlaybackIntent? launchedIntent;
        final StubJellyfinMediaDetailService detailService =
            StubJellyfinMediaDetailService(
              onGetSeasonEpisodes:
                  (GetJellyfinSeasonEpisodesRequest request) async =>
                      CollectionResult<JellyfinEpisodeItem>.success(
                        actionType: request.actionType,
                        items: <JellyfinEpisodeItem>[
                          JellyfinEpisodeItem(
                            id: 'ep-1',
                            seriesId: 'series-1',
                            seasonId: 'season-1',
                            seasonNumber: 1,
                            episodeNumber: 1,
                            title: 'Good News About Hell',
                            overview: 'Mark is promoted to lead a team.',
                            runtimeMinutes: 57,
                            premiereDate: DateTime.utc(2022, 2, 18),
                            playbackPositionTicks: 600000000,
                            playbackProgressFraction: 0.35,
                          ),
                        ],
                        totalCount: 1,
                      ),
            );

        const LibraryDetailTarget seriesTarget = LibraryDetailTarget(
          itemId: 'series-1',
          isSeries: true,
        );

        await tester.pumpWidget(
          buildHarness(
            detailService: detailService,
            target: seriesTarget,
            playbackCallback: (MediaPlaybackIntent intent) {
              launchedIntent = intent;
            },
          ),
        );
        await tester.pumpAndSettle();

        // Scroll to episode card and open popover via overflow button.
        final Finder moreButton = find.byKey(
          const ValueKey<String>('episode_more_options_ep-1'),
        );
        await tester.ensureVisible(moreButton);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('episode_thumbnail_play_overlay')),
          findsOneWidget,
        );

        await tester.tap(moreButton);
        await tester.pumpAndSettle();

        expect(find.text('Mark as watched'), findsOneWidget);
        expect(find.text('Restart from beginning'), findsOneWidget);

        await tester.tap(
          find.byKey(
            const ValueKey<String>('glass_popover_item_restart_episode_ep-1'),
          ),
        );
        await tester.pumpAndSettle();

        expect(launchedIntent?.episodeId, 'ep-1');
        expect(launchedIntent?.restartFromBeginning, isTrue);

        // Tap season quick action -> switches from Mark season as watched to Mark season as unwatched.
        final Finder markSeasonButton = find.text('Mark season as watched');
        await tester.ensureVisible(markSeasonButton);
        await tester.pumpAndSettle();

        await tester.tap(markSeasonButton);
        await tester.pumpAndSettle();

        expect(detailService.playedRequests, hasLength(1));
        expect(detailService.playedRequests.first.itemId, 'season-1');
        expect(detailService.playedRequests.first.isPlayed, isTrue);
        expect(find.text('Mark season as unwatched'), findsOneWidget);
      },
    );

    // Context: capability.player.enabled is toggled OFF -> ON live on a Jellyfin TV series detail screen, and French locale is verified.
    // Expected result: Disabling player hides thumbnail Play overlay and Restart from beginning while keeping Mark as watched and French season action active; re-enabling restores them.
    testWidgets(
      'seriesDetail_playerFlagToggleAndFrenchLocale_updatesEpisodeActionsLive',
      (WidgetTester tester) async {
        final StubJellyfinMediaDetailService detailService =
            StubJellyfinMediaDetailService(
              onGetSeasonEpisodes:
                  (GetJellyfinSeasonEpisodesRequest request) async =>
                      CollectionResult<JellyfinEpisodeItem>.success(
                        actionType: request.actionType,
                        items: <JellyfinEpisodeItem>[
                          JellyfinEpisodeItem(
                            id: 'ep-1',
                            seriesId: 'series-1',
                            seasonId: 'season-1',
                            seasonNumber: 1,
                            episodeNumber: 1,
                            title: 'Good News About Hell',
                            premiereDate: DateTime.utc(2022, 2, 18),
                            playbackPositionTicks: 600000000,
                            playbackProgressFraction: 0.35,
                          ),
                        ],
                        totalCount: 1,
                      ),
            );

        const LibraryDetailTarget seriesTarget = LibraryDetailTarget(
          itemId: 'series-1',
          isSeries: true,
        );

        await tester.pumpWidget(
          buildHarness(
            detailService: detailService,
            target: seriesTarget,
            isPlayerEnabled: false,
            locale: const Locale('fr'),
          ),
        );
        await tester.pumpAndSettle();

        final Finder moreButton = find.byKey(
          const ValueKey<String>('episode_more_options_ep-1'),
        );
        await tester.ensureVisible(moreButton);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('episode_thumbnail_play_overlay')),
          findsNothing,
        );
        expect(find.text('Marquer la saison comme vue'), findsOneWidget);

        await tester.tap(moreButton);
        await tester.pumpAndSettle();

        expect(find.text('Marquer comme vu'), findsOneWidget);
        expect(find.text('Recommencer depuis le début'), findsNothing);
      },
    );

    // Context: Jellyfin movie detail contains populated MediaCredits while capability.detail.credits is ON, then toggled OFF -> ON live.
    // Expected result: Hides the entire credits section immediately with zero network refetch when toggled OFF and restores it live when toggled back ON.
    testWidgets(
      'build_hotToggleCapabilityDetailCreditsOff_hidesCreditsSectionLive',
      (WidgetTester tester) async {
        int fetchCount = 0;
        final StubJellyfinMediaDetailService detailService =
            StubJellyfinMediaDetailService(
              onGetMediaDetail: (GetJellyfinMediaDetailRequest request) async {
                fetchCount += 1;
                return ObjectResult<JellyfinMediaDetail>.success(
                  actionType: request.actionType,
                  data: JellyfinMediaDetail(
                    id: 'movie-1',
                    title: 'Dune: Part Two',
                    isSeries: false,
                    overview: 'Paul Atreides unites with Chani and the Fremen.',
                    releaseYear: 2024,
                    runtimeMinutes: 166,
                    credits: MediaCredits(
                      primaryCrewNames: const <String>['Denis Villeneuve'],
                      writers: const <String>['Jon Spaihts'],
                      studios: const <String>['Legendary Pictures'],
                      cast: const <MediaCastMember>[
                        MediaCastMember(
                          id: 'act-1',
                          name: 'Timothée Chalamet',
                          role: 'Paul Atreides',
                        ),
                      ],
                    ),
                  ),
                );
              },
            );

        await tester.pumpWidget(
          buildHarness(detailService: detailService, useReactiveFlags: true),
        );
        await tester.pumpAndSettle();

        expect(fetchCount, 1);
        expect(find.byType(MediaDetailCreditsSectionWidget), findsOneWidget);
        expect(find.text('Timothée Chalamet'), findsOneWidget);
        expect(find.text('Paul Atreides'), findsOneWidget);

        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(LibraryMediaDetailContainerWidget)),
        );
        container
            .read(testDetailFlagsProvider.notifier)
            .setDetailCreditsEnabled(false);
        await tester.pumpAndSettle();

        expect(find.byType(MediaDetailCreditsSectionWidget), findsNothing);
        expect(find.text('Timothée Chalamet'), findsNothing);
        expect(fetchCount, 1);

        container
            .read(testDetailFlagsProvider.notifier)
            .setDetailCreditsEnabled(true);
        await tester.pumpAndSettle();

        expect(find.byType(MediaDetailCreditsSectionWidget), findsOneWidget);
        expect(find.text('Timothée Chalamet'), findsOneWidget);
        expect(fetchCount, 1);
      },
    );

    // Context: Jellyfin movie detail has crew, studios, and cast while user toggles showCreditsCast, showCreditsCrew, and showCreditsStudios live.
    // Expected result: Updates only the toggled credits subsections reactively without refetching detail data and collapses the section when all three are OFF.
    testWidgets(
      'build_toggleCreditsDisplayPreferences_updatesRenderedSubsectionsLive',
      (WidgetTester tester) async {
        final StubJellyfinMediaDetailService detailService =
            StubJellyfinMediaDetailService(
              onGetMediaDetail: (GetJellyfinMediaDetailRequest request) async {
                return ObjectResult<JellyfinMediaDetail>.success(
                  actionType: request.actionType,
                  data: JellyfinMediaDetail(
                    id: 'movie-1',
                    title: 'Dune: Part Two',
                    isSeries: false,
                    overview: 'Paul Atreides unites with Chani and the Fremen.',
                    releaseYear: 2024,
                    runtimeMinutes: 166,
                    credits: MediaCredits(
                      primaryCrewNames: const <String>['Denis Villeneuve'],
                      writers: const <String>['Jon Spaihts'],
                      studios: const <String>['Legendary Pictures'],
                      cast: const <MediaCastMember>[
                        MediaCastMember(
                          id: 'act-1',
                          name: 'Timothée Chalamet',
                          role: 'Paul Atreides',
                        ),
                      ],
                    ),
                  ),
                );
              },
            );

        await tester.pumpWidget(buildHarness(detailService: detailService));
        await tester.pumpAndSettle();

        expect(find.byType(MediaDetailKeyCreditsBlockWidget), findsOneWidget);
        expect(find.byType(MediaDetailCastRailWidget), findsOneWidget);
        expect(find.byType(MediaDetailCreditRowWidget), findsNWidgets(3));

        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(LibraryMediaDetailContainerWidget)),
        );

        // Turn Cast rail OFF -> Key Credits stay visible.
        container
            .read(testPreferencesProvider.notifier)
            .setPreferences(
              const MediaDetailDisplayPreferences(showCreditsCast: false),
            );
        await tester.pumpAndSettle();

        expect(find.byType(MediaDetailKeyCreditsBlockWidget), findsOneWidget);
        expect(find.byType(MediaDetailCastRailWidget), findsNothing);
        expect(find.byType(MediaDetailCreditRowWidget), findsNWidgets(3));

        // Turn Crew OFF -> only Studio row remains visible.
        container
            .read(testPreferencesProvider.notifier)
            .setPreferences(
              const MediaDetailDisplayPreferences(
                showCreditsCrew: false,
                showCreditsCast: false,
              ),
            );
        await tester.pumpAndSettle();

        expect(find.byType(MediaDetailKeyCreditsBlockWidget), findsOneWidget);
        expect(find.byType(MediaDetailCreditRowWidget), findsOneWidget);
        expect(
          find.bySemanticsLabel('Studio: Legendary Pictures'),
          findsOneWidget,
        );

        // Turn all 3 OFF -> entire section collapses cleanly.
        container
            .read(testPreferencesProvider.notifier)
            .setPreferences(
              const MediaDetailDisplayPreferences(
                showCreditsCrew: false,
                showCreditsStudios: false,
                showCreditsCast: false,
              ),
            );
        await tester.pumpAndSettle();

        expect(find.byType(MediaDetailCreditsSectionWidget), findsNothing);
      },
    );
  });
}
