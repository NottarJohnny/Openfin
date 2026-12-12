import 'package:feature_library/feature_library.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../support/stub_jellyfin_media_detail_service.dart';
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

    Widget buildHarness({
      required StubJellyfinMediaDetailService detailService,
      LibraryDetailTarget target = movieTarget,
      bool isPlayerEnabled = true,
      ValueChanged<MediaPlaybackIntent>? playbackCallback,
    }) {
      return ProviderScope(
        overrides: [
          jellyfinMediaDetailServiceProvider.overrideWithValue(detailService),
          libraryJellyfinSessionProvider.overrideWithValue(configuredSession),
          libraryFeatureFlagsProvider.overrideWithValue((
            isModuleEnabled: true,
            isFiltersEnabled: true,
            isPlayerEnabled: isPlayerEnabled,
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
          locale: const Locale('en'),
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
  });
}
