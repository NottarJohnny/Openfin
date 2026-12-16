import 'package:feature_library/feature_library.dart';
import 'package:feature_library/src/l10n/generated/feature_library_localizations_en.dart';
import 'package:feature_library/src/l10n/generated/feature_library_localizations_fr.dart';
import 'package:feature_library/src/presentation/widgets/detail/library_media_detail_contract_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('LibraryMediaDetailContractMapperTest', () {
    final FeatureLibraryLocalizations en = FeatureLibraryLocalizationsEn();
    final FeatureLibraryLocalizations fr = FeatureLibraryLocalizationsFr();
    const MediaDetailDisplayPreferences defaultPrefs =
        MediaDetailDisplayPreferences();

    final JellyfinMediaDetail seriesDetail = JellyfinMediaDetail(
      id: 'series-1',
      title: 'Severance',
      isSeries: true,
      seasonCount: 1,
    );

    const JellyfinSeasonItem seasonOne = JellyfinSeasonItem(
      id: 'season-1',
      seasonNumber: 1,
      name: 'Season 1',
      episodeCount: 2,
      unplayedEpisodeCount: 1,
    );

    final JellyfinEpisodeItem inProgressEpisode = JellyfinEpisodeItem(
      id: 'ep-101',
      seriesId: 'series-1',
      seasonId: 'season-1',
      seasonNumber: 1,
      episodeNumber: 1,
      title: 'Good News About Hell',
      premiereDate: DateTime.utc(2022, 2, 18),
      playbackPositionTicks: 900000000,
      playbackProgressFraction: 0.45,
      overview: 'Mark leads a team.',
    );

    final JellyfinEpisodeItem unreleasedEpisode = JellyfinEpisodeItem(
      id: 'ep-102',
      seriesId: 'series-1',
      seasonId: 'season-1',
      seasonNumber: 1,
      episodeNumber: 2,
      title: 'Future Episode',
      premiereDate: DateTime.utc(2099, 12, 31),
    );

    const JellyfinMediaSourceOption source4k = JellyfinMediaSourceOption(
      id: 'src-4k',
      name: '4K Remux',
      resolutionLabel: '4K',
      dynamicRangeLabel: 'HDR10',
      videoCodecLabel: 'HEVC',
      container: 'mkv',
      bitrate: 58000000,
      sizeBytes: 52000000000,
    );

    const JellyfinMediaSourceOption source1080p = JellyfinMediaSourceOption(
      id: 'src-1080p',
      name: '1080p Web-DL',
      resolutionLabel: '1080p',
      videoCodecLabel: 'H.264',
      container: 'mp4',
      bitrate: 9000000,
      sizeBytes: 7500000000,
    );

    // Context: A Jellyfin series has an in-progress released episode and an unreleased upcoming episode with player capability enabled.
    // Expected result: Released in-progress episode exposes thumbnail Resume play overlay, Mark as watched, and Restart from beginning (emitting restartFromBeginning=true); unreleased episode omits Play overlay and Restart.
    test(
      'mapToContract_releasedAndUnreleasedEpisodes_mapsPlayOverlayAndPopoverActionsAccurately',
      () {
        MediaPlaybackIntent? triggeredIntent;
        JellyfinEpisodeItem? toggledEpisode;

        final LibraryMediaDetailViewState state = LibraryMediaDetailViewState(
          detail: seriesDetail,
          seasons: const <JellyfinSeasonItem>[seasonOne],
          selectedSeasonNumber: 1,
          episodesBySeasonNumber: <int, List<JellyfinEpisodeItem>>{
            1: <JellyfinEpisodeItem>[inProgressEpisode, unreleasedEpisode],
          },
        );

        final MediaDetailContract contract =
            LibraryMediaDetailContractMapper.mapToContract(
              state: state,
              preferences: defaultPrefs,
              localizations: en,
              onTriggerPlayback: (MediaPlaybackIntent intent) {
                triggeredIntent = intent;
              },
              onToggleFavorite: () {},
              onTogglePlayed: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
              onToggleEpisodePlayed: (JellyfinEpisodeItem episode) {
                toggledEpisode = episode;
              },
              onToggleSeasonPlayed: (_) {},
            );

        final List<MediaDetailEpisodeData> episodes =
            contract.episodesSection!.episodes;
        expect(episodes, hasLength(2));

        final MediaDetailEpisodeData first = episodes[0];
        expect(first.canWatch, isTrue);
        expect(first.watchTooltip, en.libraryDetailTooltipResumeEpisode);
        expect(
          first.moreActionsTooltip,
          en.libraryDetailTooltipEpisodeMoreOptions,
        );
        expect(first.menuActions.map((a) => a.id).toList(), <String>[
          'toggle_watched_ep-101',
          'restart_episode_ep-101',
        ]);

        // Invoking Restart from beginning emits restartFromBeginning=true.
        first.menuActions[1].onSelected!();
        expect(triggeredIntent?.episodeId, 'ep-101');
        expect(triggeredIntent?.restartFromBeginning, isTrue);

        // Invoking Mark as watched forwards the episode.
        first.menuActions[0].onSelected!();
        expect(toggledEpisode?.id, 'ep-101');

        final MediaDetailEpisodeData second = episodes[1];
        expect(second.canWatch, isFalse);
        expect(second.onWatchPressed, isNull);
        expect(second.upcomingBadgeLabel, en.libraryDetailUpcomingBadge);
        expect(second.menuActions.map((a) => a.id).toList(), <String>[
          'toggle_watched_ep-102',
        ]);
      },
    );

    // Context: capability.player.enabled is OFF on a Jellyfin series with an in-progress episode.
    // Expected result: Omits thumbnail Play overlay and Restart from beginning while keeping Mark as watched and season quick action active.
    test(
      'mapToContract_playerCapabilityDisabled_hidesPlayAndRestartWhileKeepingWatchedAndSeasonAction',
      () {
        final LibraryMediaDetailViewState state = LibraryMediaDetailViewState(
          detail: seriesDetail,
          seasons: const <JellyfinSeasonItem>[seasonOne],
          selectedSeasonNumber: 1,
          episodesBySeasonNumber: <int, List<JellyfinEpisodeItem>>{
            1: <JellyfinEpisodeItem>[inProgressEpisode],
          },
        );

        final MediaDetailContract contract =
            LibraryMediaDetailContractMapper.mapToContract(
              state: state,
              preferences: defaultPrefs,
              localizations: en,
              onTriggerPlayback: (_) {},
              onToggleFavorite: () {},
              onTogglePlayed: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
              onToggleEpisodePlayed: (_) {},
              onToggleSeasonPlayed: (_) {},
              isPlayerEnabled: false,
            );

        final MediaDetailEpisodeData ep =
            contract.episodesSection!.episodes.single;
        expect(ep.canWatch, isFalse);
        expect(ep.onWatchPressed, isNull);
        expect(ep.menuActions.map((a) => a.id).toList(), <String>[
          'toggle_watched_ep-101',
        ]);
        expect(
          contract.episodesSection!.selectedSeasonQuickAction?.label,
          en.libraryDetailActionMarkSeasonWatched,
        );
      },
    );

    // Context: Season quick action is mapped for unwatched, all-watched, and unreleased-only seasons in French locale.
    // Expected result: Renders French Mark season as watched / Mark season as unwatched labels and hides the action when only unreleased episodes exist.
    test(
      'mapToContract_seasonQuickAction_mapsLocalizedFrenchLabelsAndHidesUnreleasedOnly',
      () {
        final LibraryMediaDetailViewState allWatchedState =
            LibraryMediaDetailViewState(
              detail: seriesDetail,
              seasons: const <JellyfinSeasonItem>[seasonOne],
              selectedSeasonNumber: 1,
              episodesBySeasonNumber: <int, List<JellyfinEpisodeItem>>{
                1: <JellyfinEpisodeItem>[
                  inProgressEpisode.copyWith(isPlayed: true),
                  unreleasedEpisode,
                ],
              },
            );

        final MediaDetailContract frContract =
            LibraryMediaDetailContractMapper.mapToContract(
              state: allWatchedState,
              preferences: defaultPrefs,
              localizations: fr,
              onTriggerPlayback: (_) {},
              onToggleFavorite: () {},
              onTogglePlayed: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
              onToggleEpisodePlayed: (_) {},
              onToggleSeasonPlayed: (_) {},
            );

        expect(
          frContract.episodesSection!.selectedSeasonQuickAction?.label,
          fr.libraryDetailActionMarkSeasonUnwatched,
        );
        expect(
          frContract.episodesSection!.episodes.first.moreActionsTooltip,
          fr.libraryDetailTooltipEpisodeMoreOptions,
        );

        final LibraryMediaDetailViewState unreleasedOnlyState =
            LibraryMediaDetailViewState(
              detail: seriesDetail,
              seasons: const <JellyfinSeasonItem>[seasonOne],
              selectedSeasonNumber: 1,
              episodesBySeasonNumber: <int, List<JellyfinEpisodeItem>>{
                1: <JellyfinEpisodeItem>[unreleasedEpisode],
              },
            );

        final MediaDetailContract hiddenActionContract =
            LibraryMediaDetailContractMapper.mapToContract(
              state: unreleasedOnlyState,
              preferences: defaultPrefs,
              localizations: fr,
              onTriggerPlayback: (_) {},
              onToggleFavorite: () {},
              onTogglePlayed: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
              onToggleEpisodePlayed: (_) {},
              onToggleSeasonPlayed: (_) {},
            );

        expect(
          hiddenActionContract.episodesSection!.selectedSeasonQuickAction,
          isNull,
        );
      },
    );

    // Context: A Jellyfin movie has only a single physical MediaSource.
    // Expected result: mapToContract omits mediaVersionSelector (null) while still exposing the primary watch action.
    test('mapToContract_singleVersionMovie_hidesVersionSelector', () {
      final JellyfinMediaDetail movie = JellyfinMediaDetail(
        id: 'movie-single',
        title: 'Arrival',
        isSeries: false,
        mediaSources: <JellyfinMediaSourceOption>[source1080p],
      );

      final MediaDetailContract contract =
          LibraryMediaDetailContractMapper.mapToContract(
            state: LibraryMediaDetailViewState(detail: movie),
            preferences: defaultPrefs,
            localizations: en,
            onTriggerPlayback: (_) {},
            onToggleFavorite: () {},
            onTogglePlayed: () {},
            onSelectSeason: (_) {},
            onRetryEpisodes: () {},
            onToggleEpisodePlayed: (_) {},
          );

      expect(contract.mediaVersionSelector, isNull);
      expect(contract.primaryAction, isNotNull);
    });

    // Context: A Jellyfin movie has two MediaSources and the user preselects the second version (src-1080p).
    // Expected result: mapToContract exposes mediaVersionSelector with both formatted options, forwards selection callbacks, and passes selected mediaSourceId into both Watch/Resume and Restart intents.
    test(
      'mapToContract_multiVersionMovie_exposesVersionSelectorAndPassesSelectedMediaSourceId',
      () {
        final JellyfinMediaDetail movie = JellyfinMediaDetail(
          id: 'movie-multi',
          title: 'Dune: Part Two',
          isSeries: false,
          runtimeTicks: 90000000000,
          playbackPositionTicks: 18000000000,
          playbackProgressFraction: 0.2,
          mediaSources: <JellyfinMediaSourceOption>[source4k, source1080p],
        );

        final List<MediaPlaybackIntent> triggeredIntents =
            <MediaPlaybackIntent>[];
        String? selectedItemId;
        String? selectedSourceId;

        final MediaDetailContract contract =
            LibraryMediaDetailContractMapper.mapToContract(
              state: LibraryMediaDetailViewState(
                detail: movie,
                selectedMediaSourceIdByItemId: const <String, String>{
                  'movie-multi': 'src-1080p',
                },
              ),
              preferences: defaultPrefs,
              localizations: en,
              onTriggerPlayback: triggeredIntents.add,
              onToggleFavorite: () {},
              onTogglePlayed: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
              onToggleEpisodePlayed: (_) {},
              onSelectMediaSource: (String itemId, String sourceId) {
                selectedItemId = itemId;
                selectedSourceId = sourceId;
              },
            );

        final MediaDetailVersionSelectorData? selector =
            contract.mediaVersionSelector;
        expect(selector, isNotNull);
        expect(selector!.selectedOptionId, 'src-1080p');
        expect(selector.options, hasLength(2));
        expect(selector.options[0].id, 'src-4k');
        expect(selector.options[0].label, '4K Remux');
        expect(selector.options[1].id, 'src-1080p');

        selector.onSelected('src-4k');
        expect(selectedItemId, 'movie-multi');
        expect(selectedSourceId, 'src-4k');

        // Primary Resume action passes selected mediaSourceId.
        contract.primaryAction!.onPressed!();
        expect(triggeredIntents, hasLength(1));
        expect(triggeredIntents.first.mediaSourceId, 'src-1080p');
        expect(triggeredIntents.first.restartFromBeginning, isFalse);

        // Restart secondary action also passes selected mediaSourceId.
        final MediaDetailSecondaryActionData restartAction =
            contract.secondaryActions.last;
        restartAction.onPressed!();
        expect(triggeredIntents, hasLength(2));
        expect(triggeredIntents.last.mediaSourceId, 'src-1080p');
        expect(triggeredIntents.last.restartFromBeginning, isTrue);
      },
    );

    // Context: The player capability flag is disabled (isPlayerEnabled: false) for both a multi-version movie and a series with a multi-version episode.
    // Expected result: mapToContract hides both movie mediaVersionSelector and episode versionSelector, and hides primaryAction.
    test(
      'mapToContract_playerCapabilityDisabled_hidesMovieAndEpisodeVersionSelectors',
      () {
        final JellyfinMediaDetail multiMovie = JellyfinMediaDetail(
          id: 'movie-disabled',
          title: 'Disabled Player Movie',
          isSeries: false,
          mediaSources: <JellyfinMediaSourceOption>[source4k, source1080p],
        );

        final MediaDetailContract movieContract =
            LibraryMediaDetailContractMapper.mapToContract(
              state: LibraryMediaDetailViewState(detail: multiMovie),
              preferences: defaultPrefs,
              localizations: en,
              onTriggerPlayback: (_) {},
              onToggleFavorite: () {},
              onTogglePlayed: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
              onToggleEpisodePlayed: (_) {},
              isPlayerEnabled: false,
            );

        expect(movieContract.primaryAction, isNull);
        expect(movieContract.mediaVersionSelector, isNull);

        final JellyfinMediaDetail series = JellyfinMediaDetail(
          id: 'series-disabled',
          title: 'Disabled Player Series',
          isSeries: true,
        );
        final JellyfinEpisodeItem multiEpisode = JellyfinEpisodeItem(
          id: 'ep-1',
          seriesId: 'series-disabled',
          seasonId: 'season-1',
          seasonNumber: 1,
          episodeNumber: 1,
          title: 'Pilot',
          mediaSources: <JellyfinMediaSourceOption>[source4k, source1080p],
        );

        final MediaDetailContract seriesContract =
            LibraryMediaDetailContractMapper.mapToContract(
              state: LibraryMediaDetailViewState(
                detail: series,
                selectedSeasonNumber: 1,
                episodesBySeasonNumber: <int, List<JellyfinEpisodeItem>>{
                  1: <JellyfinEpisodeItem>[multiEpisode],
                },
              ),
              preferences: defaultPrefs,
              localizations: en,
              onTriggerPlayback: (_) {},
              onToggleFavorite: () {},
              onTogglePlayed: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
              onToggleEpisodePlayed: (_) {},
              isPlayerEnabled: false,
            );

        expect(seriesContract.primaryAction, isNull);
        expect(
          seriesContract.episodesSection!.episodes.single.versionSelector,
          isNull,
        );
        expect(
          seriesContract.episodesSection!.episodes.single.onWatchPressed,
          isNull,
        );
      },
    );

    // Context: A series episode has two MediaSources and the user selects the second version (src-1080p).
    // Expected result: mapToContract exposes episode.versionSelector, wires selection callback with episodeId, and passes selected mediaSourceId when watching the episode or clicking series primary CTA.
    test(
      'mapToContract_multiVersionEpisode_exposesEpisodeVersionSelectorAndPassesMediaSourceId',
      () {
        final JellyfinMediaDetail series = JellyfinMediaDetail(
          id: 'series-1',
          title: 'Severance',
          isSeries: true,
        );
        final JellyfinEpisodeItem episode = JellyfinEpisodeItem(
          id: 'ep-101',
          seriesId: 'series-1',
          seasonId: 'season-1',
          seasonNumber: 1,
          episodeNumber: 1,
          title: 'Good News About Hell',
          mediaSources: <JellyfinMediaSourceOption>[source4k, source1080p],
        );

        final List<MediaPlaybackIntent> triggeredIntents =
            <MediaPlaybackIntent>[];
        String? selectedItemId;
        String? selectedSourceId;

        final MediaDetailContract contract =
            LibraryMediaDetailContractMapper.mapToContract(
              state: LibraryMediaDetailViewState(
                detail: series,
                seasons: const <JellyfinSeasonItem>[
                  JellyfinSeasonItem(
                    id: 'season-1',
                    name: 'Season 1',
                    seasonNumber: 1,
                  ),
                ],
                selectedSeasonNumber: 1,
                episodesBySeasonNumber: <int, List<JellyfinEpisodeItem>>{
                  1: <JellyfinEpisodeItem>[episode],
                },
                selectedMediaSourceIdByItemId: const <String, String>{
                  'ep-101': 'src-1080p',
                },
              ),
              preferences: defaultPrefs,
              localizations: en,
              onTriggerPlayback: triggeredIntents.add,
              onToggleFavorite: () {},
              onTogglePlayed: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
              onToggleEpisodePlayed: (_) {},
              onSelectMediaSource: (String itemId, String sourceId) {
                selectedItemId = itemId;
                selectedSourceId = sourceId;
              },
            );

        expect(contract.mediaVersionSelector, isNull);
        final MediaDetailEpisodeData episodeData =
            contract.episodesSection!.episodes.single;
        final MediaDetailVersionSelectorData? episodeSelector =
            episodeData.versionSelector;
        expect(episodeSelector, isNotNull);
        expect(episodeSelector!.selectedOptionId, 'src-1080p');
        expect(episodeSelector.options, hasLength(2));

        episodeSelector.onSelected('src-4k');
        expect(selectedItemId, 'ep-101');
        expect(selectedSourceId, 'src-4k');

        episodeData.onWatchPressed!();
        expect(triggeredIntents, hasLength(1));
        expect(triggeredIntents.first.episodeId, 'ep-101');
        expect(triggeredIntents.first.mediaSourceId, 'src-1080p');

        // Series primary CTA targeting the same episode also forwards mediaSourceId.
        contract.primaryAction!.onPressed!();
        expect(triggeredIntents, hasLength(2));
        expect(triggeredIntents.last.episodeId, 'ep-101');
        expect(triggeredIntents.last.mediaSourceId, 'src-1080p');
      },
    );

    // Context: Movie and TV Series details include a pre-resolved HTTPS
    // backdropUrl and expose Watch, Resume, Restart, and Episode playback CTAs.
    // Expected result: Every emitted MediaPlaybackIntent carries detail.backdropUrl
    // so the fullscreen player launch overlay can paint from Flutter's warm cache.
    test(
      'mapToContract_watchResumeRestartAndEpisodeIntents_carryDetailBackdropUrl',
      () {
        const String movieBackdrop =
            'https://media.example.com/jellyfin/Items/movie-bg/Images/Backdrop/0';
        const String seriesBackdrop =
            'https://media.example.com/jellyfin/Items/series-bg/Images/Backdrop/0';

        // 1. Unwatched movie -> Watch action carries backdropUrl.
        final JellyfinMediaDetail unwatchedMovie = JellyfinMediaDetail(
          id: 'movie-bg',
          title: 'Blade Runner 2049',
          isSeries: false,
          backdropUrl: movieBackdrop,
        );
        final List<MediaPlaybackIntent> movieWatchIntents =
            <MediaPlaybackIntent>[];
        final MediaDetailContract unwatchedContract =
            LibraryMediaDetailContractMapper.mapToContract(
              state: LibraryMediaDetailViewState(detail: unwatchedMovie),
              preferences: defaultPrefs,
              localizations: en,
              onTriggerPlayback: movieWatchIntents.add,
              onToggleFavorite: () {},
              onTogglePlayed: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
              onToggleEpisodePlayed: (_) {},
            );
        unwatchedContract.primaryAction!.onPressed!();
        expect(movieWatchIntents, hasLength(1));
        expect(movieWatchIntents.single.backdropUrl, movieBackdrop);

        // 2. In-progress movie -> Resume and Restart both carry backdropUrl.
        final JellyfinMediaDetail inProgressMovie = JellyfinMediaDetail(
          id: 'movie-bg',
          title: 'Blade Runner 2049',
          isSeries: false,
          backdropUrl: movieBackdrop,
          runtimeTicks: 90000000000,
          playbackPositionTicks: 18000000000,
          playbackProgressFraction: 0.2,
        );
        final List<MediaPlaybackIntent> resumeAndRestartIntents =
            <MediaPlaybackIntent>[];
        final MediaDetailContract inProgressContract =
            LibraryMediaDetailContractMapper.mapToContract(
              state: LibraryMediaDetailViewState(detail: inProgressMovie),
              preferences: defaultPrefs,
              localizations: en,
              onTriggerPlayback: resumeAndRestartIntents.add,
              onToggleFavorite: () {},
              onTogglePlayed: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
              onToggleEpisodePlayed: (_) {},
            );
        inProgressContract.primaryAction!.onPressed!();
        inProgressContract.secondaryActions.last.onPressed!();
        expect(resumeAndRestartIntents, hasLength(2));
        expect(resumeAndRestartIntents[0].backdropUrl, movieBackdrop);
        expect(resumeAndRestartIntents[0].restartFromBeginning, isFalse);
        expect(resumeAndRestartIntents[1].backdropUrl, movieBackdrop);
        expect(resumeAndRestartIntents[1].restartFromBeginning, isTrue);

        // 3. Series -> Primary CTA, Episode Watch, and Episode Restart all carry
        // the parent series backdropUrl.
        final JellyfinMediaDetail seriesWithBackdrop = JellyfinMediaDetail(
          id: 'series-bg',
          title: 'Severance',
          isSeries: true,
          backdropUrl: seriesBackdrop,
          seasonCount: 1,
        );
        final List<MediaPlaybackIntent> seriesIntents = <MediaPlaybackIntent>[];
        final MediaDetailContract seriesContract =
            LibraryMediaDetailContractMapper.mapToContract(
              state: LibraryMediaDetailViewState(
                detail: seriesWithBackdrop,
                seasons: const <JellyfinSeasonItem>[seasonOne],
                selectedSeasonNumber: 1,
                episodesBySeasonNumber: <int, List<JellyfinEpisodeItem>>{
                  1: <JellyfinEpisodeItem>[inProgressEpisode],
                },
              ),
              preferences: defaultPrefs,
              localizations: en,
              onTriggerPlayback: seriesIntents.add,
              onToggleFavorite: () {},
              onTogglePlayed: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
              onToggleEpisodePlayed: (_) {},
            );

        seriesContract.primaryAction!.onPressed!();
        final MediaDetailEpisodeData episodeData =
            seriesContract.episodesSection!.episodes.single;
        episodeData.onWatchPressed!();
        episodeData.menuActions[1].onSelected!();

        expect(seriesIntents, hasLength(3));
        for (final MediaPlaybackIntent intent in seriesIntents) {
          expect(intent.backdropUrl, seriesBackdrop);
        }
      },
    );
  });
}
