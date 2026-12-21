import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/library_default_season_resolver.dart';
import '../../domain/library_detail_target.dart';
import '../../domain/library_season_watched_policy.dart';
import 'jellyfin_media_detail_service_provider.dart';
import 'library_feature_flags_provider.dart';
import 'library_jellyfin_session_provider.dart';
import 'library_jellyfin_session_state.dart';
import 'library_media_detail_view_state.dart';
import 'library_notifier.dart';

/// Family Riverpod provider orchestrating full Jellyfin Movie & Series detail
/// loading, season/episode caching, NextUp resolution, and optimistic
/// Favorite/Played mutations for a given [LibraryDetailTarget].
final libraryMediaDetailProvider =
    NotifierProvider.family<
      LibraryMediaDetailNotifier,
      LibraryMediaDetailViewState,
      LibraryDetailTarget
    >(LibraryMediaDetailNotifier.new);

/// Orchestrates Jellyfin detail, season/episode fetching with per-season
/// in-memory caching, and optimistic Favorite / Played / Episode-Played
/// mutations with exact rollback on server failure.
final class LibraryMediaDetailNotifier
    extends Notifier<LibraryMediaDetailViewState> {
  /// Creates a [LibraryMediaDetailNotifier] bound to [target].
  LibraryMediaDetailNotifier(this.target);

  /// Target Jellyfin item (`itemId` + `isSeries`) managed by this notifier.
  final LibraryDetailTarget target;

  int _detailGeneration = 0;
  int _episodesGeneration = 0;
  bool _isDisposed = false;
  LibraryJellyfinSessionState _session =
      LibraryJellyfinSessionState.unconfigured;

  @override
  LibraryMediaDetailViewState build() {
    // WHY: Riverpod invokes `ref.onDispose` before every rebuild; resetting
    // `_isDisposed` here ensures microtasks scheduled after session changes
    // execute normally.
    _isDisposed = false;
    final LibraryJellyfinSessionState session = ref.watch(
      libraryJellyfinSessionProvider,
    );
    ref.watch(jellyfinMediaDetailServiceProvider);

    // Live hot-toggle listener: when `capability.detail.trailers` flips OFF,
    // clear any resolved trailer immediately; when it flips ON while detail is
    // already loaded, resolve trailers without refetching the full detail item.
    ref.listen<bool>(
      libraryFeatureFlagsProvider.select(
        (
          ({
            bool isModuleEnabled,
            bool isFiltersEnabled,
            bool isPlayerEnabled,
            bool isDetailTrailersEnabled,
            bool isBackgroundTrailerAutoplayEnabled,
            bool isDetailCreditsEnabled,
          })
          flags,
        ) => flags.isDetailTrailersEnabled,
      ),
      (bool? previousEnabled, bool nextEnabled) {
        if (_isDisposed) {
          return;
        }
        if (!nextEnabled) {
          state = state.copyWith(clearResolvedTrailer: true);
          return;
        }
        final JellyfinMediaDetail? loadedDetail = state.detail;
        if (loadedDetail != null && state.resolvedTrailer == null) {
          unawaited(
            _resolveTrailerForDetail(
              detail: loadedDetail,
              generation: _detailGeneration,
            ),
          );
        }
      },
    );

    ref.onDispose(() {
      _isDisposed = true;
      _detailGeneration += 1;
      _episodesGeneration += 1;
    });

    _session = session;
    if (session.isRestoring || !session.hasUsableCredentials) {
      return LibraryMediaDetailViewState(isLoadingDetail: session.isRestoring);
    }

    scheduleMicrotask(() {
      if (!_isDisposed && _session.hasUsableCredentials) {
        unawaited(_loadDetail());
      }
    });

    return LibraryMediaDetailViewState.initial;
  }

  /// Retries loading the Jellyfin Movie or Series detail (and seasons/NextUp
  /// for series).
  Future<void> retryLoadDetail() async {
    if (!_session.hasUsableCredentials) {
      return;
    }
    await _loadDetail();
  }

  /// Selects [seasonNumber] for a TV series.
  ///
  /// When episodes for [seasonNumber] are already present in
  /// `state.episodesBySeasonNumber`, switches instantaneously with zero
  /// network round-trips; otherwise displays a skeleton loader while fetching.
  Future<void> selectSeason(int seasonNumber) async {
    if (state.selectedSeasonNumber == seasonNumber &&
        state.episodesError == null) {
      return;
    }

    // Invalidate any previous season episode request so slow responses from a
    // previously tapped season can never overwrite the newly selected season.
    _episodesGeneration += 1;

    if (state.episodesBySeasonNumber.containsKey(seasonNumber)) {
      state = state.copyWith(
        selectedSeasonNumber: seasonNumber,
        isLoadingEpisodes: false,
        clearEpisodesError: true,
      );
      return;
    }

    state = state.copyWith(
      selectedSeasonNumber: seasonNumber,
      isLoadingEpisodes: true,
      clearEpisodesError: true,
    );

    await _loadEpisodesForSeason(seasonNumber);
  }

  /// Retries loading episodes for the currently selected season.
  Future<void> retryLoadActiveSeasonEpisodes() async {
    final int? activeSeasonNumber = state.selectedSeasonNumber;
    if (activeSeasonNumber == null || !_session.hasUsableCredentials) {
      return;
    }
    state = state.copyWith(isLoadingEpisodes: true, clearEpisodesError: true);
    await _loadEpisodesForSeason(activeSeasonNumber);
  }

  /// Optimistically toggles the Favorite state of the loaded Jellyfin item,
  /// rolling back to the exact previous snapshot if the server rejects or fails
  /// the request.
  Future<void> toggleFavorite() async {
    final JellyfinMediaDetail? currentDetail = state.detail;
    if (currentDetail == null ||
        state.isTogglingFavorite ||
        !_session.hasUsableCredentials) {
      return;
    }

    final bool previousFavorite = currentDetail.isFavorite;
    final bool nextFavorite = !previousFavorite;

    // WHY: Optimistic update makes the Favorite heart respond instantaneously
    // while keeping the exact pre-mutation snapshot for deterministic rollback.
    state = state.copyWith(
      detail: currentDetail.copyWith(isFavorite: nextFavorite),
      isTogglingFavorite: true,
      clearMutationError: true,
    );

    final JellyfinMediaDetailService service = ref.read(
      jellyfinMediaDetailServiceProvider,
    );
    final ActionResult result = await service.toggleFavorite(
      ToggleJellyfinFavoriteRequest(
        serverUrl: _session.serverUrl!,
        userId: _session.userId!,
        deviceId: _session.deviceId!,
        accessToken: _session.accessToken!,
        itemId: currentDetail.id,
        isFavorite: nextFavorite,
      ),
    );

    if (_isDisposed) {
      return;
    }

    if (result.isFailure) {
      final JellyfinMediaDetail? latestDetail = state.detail;
      state = state.copyWith(
        detail: latestDetail?.copyWith(isFavorite: previousFavorite),
        isTogglingFavorite: false,
        isAuthExpired:
            state.isAuthExpired || result.status == ResultStatus.unauthorized,
        mutationError:
            result.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage: 'Failed to update Jellyfin favorite state.',
            ),
      );
      return;
    }

    state = state.copyWith(isTogglingFavorite: false, clearMutationError: true);
    ref
        .read(libraryProvider.notifier)
        .applyDetailItemMutation(
          itemId: currentDetail.id,
          isSeries: currentDetail.isSeries,
          isFavorite: nextFavorite,
        );
  }

  /// Optimistically toggles the Played/Watched state of the loaded Jellyfin
  /// movie or series, rolling back to the exact previous snapshot on failure.
  Future<void> togglePlayed() async {
    final JellyfinMediaDetail? currentDetail = state.detail;
    if (currentDetail == null ||
        state.isTogglingPlayed ||
        !_session.hasUsableCredentials) {
      return;
    }

    final JellyfinMediaDetail previousDetail = currentDetail;
    final bool nextPlayed = !currentDetail.isPlayed;

    state = state.copyWith(
      detail: currentDetail.copyWith(
        isPlayed: nextPlayed,
        clearPlaybackProgress: true,
        playbackPositionTicks: 0,
        unplayedEpisodeCount: currentDetail.isSeries && nextPlayed
            ? 0
            : currentDetail.unplayedEpisodeCount,
      ),
      isTogglingPlayed: true,
      clearMutationError: true,
    );

    final JellyfinMediaDetailService service = ref.read(
      jellyfinMediaDetailServiceProvider,
    );
    final ActionResult result = await service.togglePlayed(
      ToggleJellyfinPlayedRequest(
        serverUrl: _session.serverUrl!,
        userId: _session.userId!,
        deviceId: _session.deviceId!,
        accessToken: _session.accessToken!,
        itemId: currentDetail.id,
        isPlayed: nextPlayed,
      ),
    );

    if (_isDisposed) {
      return;
    }

    if (result.isFailure) {
      state = state.copyWith(
        detail: previousDetail,
        isTogglingPlayed: false,
        isAuthExpired:
            state.isAuthExpired || result.status == ResultStatus.unauthorized,
        mutationError:
            result.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage: 'Failed to update Jellyfin played state.',
            ),
      );
      return;
    }

    state = state.copyWith(isTogglingPlayed: false, clearMutationError: true);
    ref
        .read(libraryProvider.notifier)
        .applyDetailItemMutation(
          itemId: currentDetail.id,
          isSeries: currentDetail.isSeries,
          isPlayed: nextPlayed,
        );
  }

  /// Optimistically toggles the Played/Watched state of a single Jellyfin
  /// [episode], updating both the cached season episodes and season/series
  /// watched indicators, and rolling back cleanly on failure.
  Future<void> toggleEpisodePlayed(JellyfinEpisodeItem episode) async {
    if (state.togglingEpisodeIds.contains(episode.id) ||
        !_session.hasUsableCredentials) {
      return;
    }

    final Map<int, List<JellyfinEpisodeItem>> previousEpisodesMap =
        state.episodesBySeasonNumber;
    final List<JellyfinSeasonItem> previousSeasons = state.seasons;
    final bool nextPlayed = !episode.isPlayed;

    final Map<int, List<JellyfinEpisodeItem>> updatedEpisodesMap =
        <int, List<JellyfinEpisodeItem>>{
          for (final MapEntry<int, List<JellyfinEpisodeItem>> entry
              in previousEpisodesMap.entries)
            entry.key: entry.key == episode.seasonNumber
                ? <JellyfinEpisodeItem>[
                    for (final JellyfinEpisodeItem candidate in entry.value)
                      candidate.id == episode.id
                          ? candidate.copyWith(
                              isPlayed: nextPlayed,
                              clearPlaybackProgress: true,
                              playbackPositionTicks: 0,
                            )
                          : candidate,
                  ]
                : entry.value,
        };

    final List<JellyfinEpisodeItem> updatedSeasonEpisodes =
        updatedEpisodesMap[episode.seasonNumber] ??
        const <JellyfinEpisodeItem>[];
    final int remainingUnplayedInSeason =
        LibrarySeasonWatchedPolicy.countUnplayedReleasedEpisodes(
          updatedSeasonEpisodes,
        );
    final bool allReleasedInSeasonWatched =
        LibrarySeasonWatchedPolicy.areAllReleasedEpisodesWatched(
          updatedSeasonEpisodes,
        );
    final List<JellyfinSeasonItem> updatedSeasons = <JellyfinSeasonItem>[
      for (final JellyfinSeasonItem season in previousSeasons)
        season.seasonNumber == episode.seasonNumber
            ? season.copyWith(
                isPlayed: allReleasedInSeasonWatched,
                unplayedEpisodeCount: remainingUnplayedInSeason,
              )
            : season,
    ];

    final Set<String> nextTogglingIds = <String>{
      ...state.togglingEpisodeIds,
      episode.id,
    };

    state = state.copyWith(
      episodesBySeasonNumber: updatedEpisodesMap,
      seasons: updatedSeasons,
      togglingEpisodeIds: nextTogglingIds,
      clearMutationError: true,
    );

    final JellyfinMediaDetailService service = ref.read(
      jellyfinMediaDetailServiceProvider,
    );
    final ActionResult result = await service.togglePlayed(
      ToggleJellyfinPlayedRequest(
        serverUrl: _session.serverUrl!,
        userId: _session.userId!,
        deviceId: _session.deviceId!,
        accessToken: _session.accessToken!,
        itemId: episode.id,
        isPlayed: nextPlayed,
      ),
    );

    if (_isDisposed) {
      return;
    }

    final Set<String> remainingTogglingIds = <String>{
      ...state.togglingEpisodeIds,
    }..remove(episode.id);

    if (result.isFailure) {
      state = state.copyWith(
        episodesBySeasonNumber: previousEpisodesMap,
        seasons: previousSeasons,
        togglingEpisodeIds: remainingTogglingIds,
        isAuthExpired:
            state.isAuthExpired || result.status == ResultStatus.unauthorized,
        mutationError:
            result.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage: 'Failed to update episode watched state.',
            ),
      );
      return;
    }

    state = state.copyWith(
      togglingEpisodeIds: remainingTogglingIds,
      clearMutationError: true,
    );

    if (target.isSeries) {
      await _refreshSeriesSummaryAfterMutation();
    }
  }

  /// Optimistically marks all released episodes of [season] as watched or
  /// unwatched via Jellyfin's season-level `PlayedItems/{seasonId}` endpoint,
  /// updating the season pill checkmark, cached season episodes (leaving
  /// unreleased episodes untouched), and refreshing series summary, NextUp,
  /// and Library grid indicators on confirmation.
  ///
  /// Rolls back to the exact pre-mutation snapshot if Jellyfin fails, times
  /// out, or returns `401 Unauthorized`.
  Future<void> toggleSeasonPlayed(JellyfinSeasonItem season) async {
    if (state.togglingSeasonIds.contains(season.id) ||
        !_session.hasUsableCredentials) {
      return;
    }

    final List<JellyfinEpisodeItem>? cachedSeasonEpisodes =
        state.episodesBySeasonNumber[season.seasonNumber];
    final bool? targetPlayed =
        LibrarySeasonWatchedPolicy.resolveTargetPlayedState(
          cachedEpisodes: cachedSeasonEpisodes,
        );
    if (targetPlayed == null || cachedSeasonEpisodes == null) {
      return;
    }

    final JellyfinMediaDetail? previousDetail = state.detail;
    final List<JellyfinSeasonItem> previousSeasons = state.seasons;
    final Map<int, List<JellyfinEpisodeItem>> previousEpisodesMap =
        state.episodesBySeasonNumber;

    // WHY: Only released episodes are mutated optimistically so unreleased /
    // upcoming episodes keep their unwatched/upcoming status intact, matching
    // Jellyfin's server-side behavior for season-level `PlayedItems`.
    final List<JellyfinEpisodeItem> updatedSeasonEpisodes =
        <JellyfinEpisodeItem>[
          for (final JellyfinEpisodeItem episode in cachedSeasonEpisodes)
            episode.isUnreleased()
                ? episode
                : episode.copyWith(
                    isPlayed: targetPlayed,
                    clearPlaybackProgress: true,
                    playbackPositionTicks: 0,
                  ),
        ];

    final Map<int, List<JellyfinEpisodeItem>> updatedEpisodesMap =
        <int, List<JellyfinEpisodeItem>>{
          ...previousEpisodesMap,
          season.seasonNumber: updatedSeasonEpisodes,
        };

    final int updatedSeasonUnplayedCount =
        LibrarySeasonWatchedPolicy.countUnplayedReleasedEpisodes(
          updatedSeasonEpisodes,
        );
    final List<JellyfinSeasonItem> updatedSeasons = <JellyfinSeasonItem>[
      for (final JellyfinSeasonItem candidateSeason in previousSeasons)
        candidateSeason.id == season.id
            ? candidateSeason.copyWith(
                isPlayed: targetPlayed,
                unplayedEpisodeCount: updatedSeasonUnplayedCount,
              )
            : candidateSeason,
    ];

    final Set<String> nextTogglingSeasonIds = <String>{
      ...state.togglingSeasonIds,
      season.id,
    };

    state = state.copyWith(
      seasons: updatedSeasons,
      episodesBySeasonNumber: updatedEpisodesMap,
      togglingSeasonIds: nextTogglingSeasonIds,
      clearMutationError: true,
    );

    final JellyfinMediaDetailService service = ref.read(
      jellyfinMediaDetailServiceProvider,
    );
    final ActionResult result = await service.togglePlayed(
      ToggleJellyfinPlayedRequest(
        serverUrl: _session.serverUrl!,
        userId: _session.userId!,
        deviceId: _session.deviceId!,
        accessToken: _session.accessToken!,
        itemId: season.id,
        isPlayed: targetPlayed,
      ),
    );

    if (_isDisposed) {
      return;
    }

    final Set<String> remainingTogglingSeasonIds = <String>{
      ...state.togglingSeasonIds,
    }..remove(season.id);

    if (result.isFailure) {
      state = state.copyWith(
        detail: previousDetail,
        seasons: previousSeasons,
        episodesBySeasonNumber: previousEpisodesMap,
        togglingSeasonIds: remainingTogglingSeasonIds,
        isAuthExpired:
            state.isAuthExpired || result.status == ResultStatus.unauthorized,
        mutationError:
            result.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage: 'Failed to update season watched state.',
            ),
      );
      return;
    }

    state = state.copyWith(
      togglingSeasonIds: remainingTogglingSeasonIds,
      clearMutationError: true,
    );

    await _refreshSeriesSummaryAfterMutation();
  }

  /// Refreshes series-level detail metadata and NextUp playback target after
  /// an episode or season watched mutation succeeds, keeping the header
  /// unplayed badge, primary Watch/Resume CTA, and Library grid synchronized.
  Future<void> _refreshSeriesSummaryAfterMutation() async {
    if (_isDisposed || !target.isSeries || !_session.hasUsableCredentials) {
      return;
    }
    final int generation = _detailGeneration;
    final JellyfinMediaDetailService service = ref.read(
      jellyfinMediaDetailServiceProvider,
    );

    final Future<ObjectResult<JellyfinMediaDetail>> detailFuture = service
        .getMediaDetail(
          GetJellyfinMediaDetailRequest(
            serverUrl: _session.serverUrl!,
            userId: _session.userId!,
            deviceId: _session.deviceId!,
            accessToken: _session.accessToken!,
            itemId: target.itemId,
          ),
        );
    final Future<ObjectResult<JellyfinEpisodeItem?>> nextUpFuture = service
        .getNextUpEpisode(
          GetJellyfinNextUpRequest(
            serverUrl: _session.serverUrl!,
            userId: _session.userId!,
            deviceId: _session.deviceId!,
            accessToken: _session.accessToken!,
            seriesId: target.itemId,
          ),
        );

    final ObjectResult<JellyfinMediaDetail> detailResult = await detailFuture;
    final ObjectResult<JellyfinEpisodeItem?> nextUpResult = await nextUpFuture;

    if (_isDisposed || generation != _detailGeneration) {
      return;
    }

    final JellyfinMediaDetail? refreshedDetail = detailResult.isSuccess
        ? detailResult.data
        : null;
    final bool hasNextUpResponse = nextUpResult.isSuccess;
    final JellyfinEpisodeItem? refreshedNextUp = hasNextUpResponse
        ? nextUpResult.data
        : null;

    if (refreshedDetail != null || hasNextUpResponse) {
      state = state.copyWith(
        detail: refreshedDetail ?? state.detail,
        nextUpEpisode: hasNextUpResponse
            ? refreshedNextUp
            : state.nextUpEpisode,
        clearNextUpEpisode: hasNextUpResponse && refreshedNextUp == null,
      );
    }

    if (refreshedDetail != null) {
      ref
          .read(libraryProvider.notifier)
          .applyDetailItemMutation(
            itemId: refreshedDetail.id,
            isSeries: true,
            isPlayed: refreshedDetail.isPlayed,
            unplayedEpisodeCount: refreshedDetail.unplayedEpisodeCount,
          );
    }
  }

  /// Dismisses any active non-blocking mutation error banner.
  void dismissMutationError() {
    state = state.copyWith(clearMutationError: true);
  }

  /// Records the user's pre-launch physical version selection ([mediaSourceId])
  /// for a movie or episode identified by [itemId].
  void selectMediaSource({
    required String itemId,
    required String mediaSourceId,
  }) {
    final String trimmedItemId = itemId.trim();
    final String trimmedSourceId = mediaSourceId.trim();
    if (trimmedItemId.isEmpty || trimmedSourceId.isEmpty) {
      return;
    }
    if (state.selectedMediaSourceIdByItemId[trimmedItemId] == trimmedSourceId) {
      return;
    }
    state = state.copyWith(
      selectedMediaSourceIdByItemId: <String, String>{
        ...state.selectedMediaSourceIdByItemId,
        trimmedItemId: trimmedSourceId,
      },
    );
  }

  Future<void> _loadDetail() async {
    // WHY: Incrementing `_detailGeneration` before every fetch guarantees
    // stale async responses from rapid item switching or retries are ignored.
    final int generation = ++_detailGeneration;
    _episodesGeneration += 1;

    state = state.copyWith(
      isLoadingDetail: true,
      clearDetailError: true,
      isAuthExpired: false,
      clearMutationError: true,
    );

    final JellyfinMediaDetailService service = ref.read(
      jellyfinMediaDetailServiceProvider,
    );
    final Future<ObjectResult<JellyfinMediaDetail>> detailFuture = service
        .getMediaDetail(
          GetJellyfinMediaDetailRequest(
            serverUrl: _session.serverUrl!,
            userId: _session.userId!,
            deviceId: _session.deviceId!,
            accessToken: _session.accessToken!,
            itemId: target.itemId,
          ),
        );

    if (!target.isSeries) {
      final ObjectResult<JellyfinMediaDetail> detailResult = await detailFuture;
      if (_isDisposed || generation != _detailGeneration) {
        return;
      }
      if (detailResult.isFailure || detailResult.data == null) {
        state = state.copyWith(
          isLoadingDetail: false,
          detailError:
              detailResult.error ??
              const OpenfinError(
                code: OpenfinErrorCodes.jellyfinItemNotFound,
                localizationKey:
                    OpenfinErrorLocalizationKeys.jellyfinItemNotFound,
                technicalMessage: 'Jellyfin returned an empty detail payload.',
              ),
          isAuthExpired: detailResult.status == ResultStatus.unauthorized,
        );
        return;
      }

      final JellyfinMediaDetail loadedDetail = detailResult.data!;
      final Map<String, String> prunedSelections = _pruneSelectionForItem(
        currentSelections: state.selectedMediaSourceIdByItemId,
        itemId: loadedDetail.id,
        availableSources: loadedDetail.mediaSources,
      );

      state = state.copyWith(
        detail: loadedDetail,
        selectedMediaSourceIdByItemId: prunedSelections,
        isLoadingDetail: false,
        clearDetailError: true,
        isAuthExpired: false,
        clearResolvedTrailer: true,
      );
      unawaited(
        _resolveTrailerForDetail(detail: loadedDetail, generation: generation),
      );
      return;
    }

    // For TV series, fetch detail, seasons, and NextUp in parallel so the
    // smart default season is ready in a single network wave.
    final Future<CollectionResult<JellyfinSeasonItem>> seasonsFuture = service
        .getSeriesSeasons(
          GetJellyfinSeriesSeasonsRequest(
            serverUrl: _session.serverUrl!,
            userId: _session.userId!,
            deviceId: _session.deviceId!,
            accessToken: _session.accessToken!,
            seriesId: target.itemId,
          ),
        );
    final Future<ObjectResult<JellyfinEpisodeItem?>> nextUpFuture = service
        .getNextUpEpisode(
          GetJellyfinNextUpRequest(
            serverUrl: _session.serverUrl!,
            userId: _session.userId!,
            deviceId: _session.deviceId!,
            accessToken: _session.accessToken!,
            seriesId: target.itemId,
          ),
        );

    final ObjectResult<JellyfinMediaDetail> detailResult = await detailFuture;
    final CollectionResult<JellyfinSeasonItem> seasonsResult =
        await seasonsFuture;
    final ObjectResult<JellyfinEpisodeItem?> nextUpResult = await nextUpFuture;

    if (_isDisposed || generation != _detailGeneration) {
      return;
    }

    if (detailResult.isFailure || detailResult.data == null) {
      state = state.copyWith(
        isLoadingDetail: false,
        detailError:
            detailResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.jellyfinItemNotFound,
              localizationKey:
                  OpenfinErrorLocalizationKeys.jellyfinItemNotFound,
              technicalMessage: 'Jellyfin returned an empty series detail.',
            ),
        isAuthExpired: detailResult.status == ResultStatus.unauthorized,
      );
      return;
    }

    final List<JellyfinSeasonItem> orderedSeasons = seasonsResult.isSuccess
        ? LibraryDefaultSeasonResolver.sortSeasons(seasonsResult.items)
        : const <JellyfinSeasonItem>[];
    final JellyfinEpisodeItem? nextUpEpisode = nextUpResult.isSuccess
        ? nextUpResult.data
        : null;
    final int? defaultSeasonNumber =
        LibraryDefaultSeasonResolver.resolveDefaultSeasonNumber(
          seasons: orderedSeasons,
          nextUpEpisode: nextUpEpisode,
        );

    state = state.copyWith(
      detail: detailResult.data,
      seasons: orderedSeasons,
      selectedSeasonNumber: defaultSeasonNumber,
      clearSelectedSeasonNumber: defaultSeasonNumber == null,
      nextUpEpisode: nextUpEpisode,
      clearNextUpEpisode: nextUpEpisode == null,
      isLoadingDetail: false,
      clearDetailError: true,
      isAuthExpired: false,
      isLoadingEpisodes: defaultSeasonNumber != null,
      clearEpisodesError: true,
      clearResolvedTrailer: true,
    );

    unawaited(
      _resolveTrailerForDetail(
        detail: detailResult.data!,
        generation: generation,
      ),
    );

    if (defaultSeasonNumber != null) {
      await _loadEpisodesForSeason(defaultSeasonNumber);
    }
  }

  /// Resolves the primary Jellyfin trailer for [detail] without ever blocking
  /// detail rendering:
  /// 1. Skips all network work when `capability.detail.trailers` is disabled.
  /// 2. Queries `getLocalTrailers` when `localTrailerCount > 0` and picks the
  ///    first server-hosted Local Trailer.
  /// 3. Falls back silently to `detail.remoteTrailers.first` when no Local
  ///    Trailers exist or the Local Trailers request fails.
  Future<void> _resolveTrailerForDetail({
    required JellyfinMediaDetail detail,
    required int generation,
  }) async {
    final bool isTrailersEnabled = ref
        .read(libraryFeatureFlagsProvider)
        .isDetailTrailersEnabled;
    if (_isDisposed || !isTrailersEnabled || !_session.hasUsableCredentials) {
      return;
    }

    MediaTrailerSource? candidateTrailer;
    if (detail.localTrailerCount > 0) {
      final JellyfinMediaDetailService service = ref.read(
        jellyfinMediaDetailServiceProvider,
      );
      final CollectionResult<MediaTrailerSource> localTrailersResult =
          await service.getLocalTrailers(
            GetJellyfinLocalTrailersRequest(
              serverUrl: _session.serverUrl!,
              userId: _session.userId!,
              deviceId: _session.deviceId!,
              accessToken: _session.accessToken!,
              itemId: detail.id,
            ),
          );
      if (_isDisposed || generation != _detailGeneration) {
        return;
      }
      if (localTrailersResult.isSuccess &&
          localTrailersResult.items.isNotEmpty) {
        candidateTrailer = localTrailersResult.items.first;
      }
    }

    candidateTrailer ??= detail.remoteTrailers.isNotEmpty
        ? detail.remoteTrailers.first
        : null;

    if (_isDisposed || generation != _detailGeneration) {
      return;
    }
    if (!ref.read(libraryFeatureFlagsProvider).isDetailTrailersEnabled) {
      state = state.copyWith(clearResolvedTrailer: true);
      return;
    }

    state = state.copyWith(
      resolvedTrailer: candidateTrailer,
      clearResolvedTrailer: candidateTrailer == null,
    );
  }

  Future<void> _loadEpisodesForSeason(int seasonNumber) async {
    final int generation = ++_episodesGeneration;
    JellyfinSeasonItem? matchingSeason;
    for (final JellyfinSeasonItem season in state.seasons) {
      if (season.seasonNumber == seasonNumber) {
        matchingSeason = season;
        break;
      }
    }
    if (matchingSeason == null) {
      state = state.copyWith(isLoadingEpisodes: false);
      return;
    }

    final JellyfinMediaDetailService service = ref.read(
      jellyfinMediaDetailServiceProvider,
    );
    final CollectionResult<JellyfinEpisodeItem> result = await service
        .getSeasonEpisodes(
          GetJellyfinSeasonEpisodesRequest(
            serverUrl: _session.serverUrl!,
            userId: _session.userId!,
            deviceId: _session.deviceId!,
            accessToken: _session.accessToken!,
            seriesId: target.itemId,
            seasonId: matchingSeason.id,
          ),
        );

    if (_isDisposed || generation != _episodesGeneration) {
      return;
    }

    if (result.isFailure) {
      state = state.copyWith(
        isLoadingEpisodes: false,
        episodesError:
            result.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage: 'Failed to load Jellyfin season episodes.',
            ),
        isAuthExpired:
            state.isAuthExpired || result.status == ResultStatus.unauthorized,
      );
      return;
    }

    final Map<int, List<JellyfinEpisodeItem>> updatedCache =
        <int, List<JellyfinEpisodeItem>>{
          ...state.episodesBySeasonNumber,
          seasonNumber: result.items,
        };
    Map<String, String> prunedSelections = state.selectedMediaSourceIdByItemId;
    for (final JellyfinEpisodeItem episode in result.items) {
      prunedSelections = _pruneSelectionForItem(
        currentSelections: prunedSelections,
        itemId: episode.id,
        availableSources: episode.mediaSources,
      );
    }

    state = state.copyWith(
      episodesBySeasonNumber: updatedCache,
      selectedMediaSourceIdByItemId: prunedSelections,
      isLoadingEpisodes: false,
      clearEpisodesError: true,
    );
  }

  Map<String, String> _pruneSelectionForItem({
    required Map<String, String> currentSelections,
    required String itemId,
    required List<JellyfinMediaSourceOption> availableSources,
  }) {
    final String? chosenId = currentSelections[itemId];
    if (chosenId == null) {
      return currentSelections;
    }
    final bool stillAvailable = availableSources.any(
      (JellyfinMediaSourceOption option) => option.id == chosenId,
    );
    if (stillAvailable) {
      return currentSelections;
    }
    final Map<String, String> nextSelections = Map<String, String>.from(
      currentSelections,
    )..remove(itemId);
    return nextSelections;
  }
}
