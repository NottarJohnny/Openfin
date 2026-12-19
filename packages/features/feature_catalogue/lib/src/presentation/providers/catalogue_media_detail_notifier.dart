import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/catalogue_default_season_resolver.dart';
import '../../domain/catalogue_detail_target.dart';
import '../../domain/catalogue_feature_flags_state.dart';
import '../../domain/catalogue_for_you_rail_id.dart';
import 'catalogue_feature_flags_provider.dart';
import 'catalogue_jellyfin_cross_link_resolver_provider.dart';
import 'catalogue_media_detail_view_state.dart';
import 'catalogue_seerr_session_provider.dart';
import 'catalogue_seerr_session_state.dart';
import 'for_you/catalogue_for_you_rail_notifier.dart';
import 'for_you/catalogue_for_you_rail_state.dart';
import 'seerr_catalogue_service_provider.dart';
import 'seerr_media_detail_service_provider.dart';

/// Family Riverpod provider orchestrating full Seerr Movie & TV Series detail
/// loading, per-season episode caching, live Jellyfin cross-link resolution,
/// Arr server/profile loading, and Request/Cancel/Adaptive-Removal mutations.
final catalogueMediaDetailProvider =
    NotifierProvider.family<
      CatalogueMediaDetailNotifier,
      CatalogueMediaDetailViewState,
      CatalogueDetailTarget
    >(CatalogueMediaDetailNotifier.new);

/// Orchestrates Seerr Catalogue detail fetching, season caching, live
/// `section.detail.jellyfin_cross_link` reactivity, and Seerr request /
/// adaptive removal workflows.
final class CatalogueMediaDetailNotifier
    extends Notifier<CatalogueMediaDetailViewState> {
  /// Creates a [CatalogueMediaDetailNotifier] bound to [target].
  CatalogueMediaDetailNotifier(this.target);

  /// Target Seerr item (`tmdbId` + `mediaType`).
  final CatalogueDetailTarget target;

  int _detailGeneration = 0;
  int _episodesGeneration = 0;
  int _crossLinkGeneration = 0;
  bool _isDisposed = false;
  bool _hasInitializedOnce = false;
  CatalogueSeerrSessionState _session = CatalogueSeerrSessionState.unconfigured;
  bool _isCrossLinkEnabled = true;
  CatalogueJellyfinCrossLinkResolver? _crossLinkResolver;

  @override
  CatalogueMediaDetailViewState build() {
    // WHY: Riverpod invokes `ref.onDispose` before every rebuild; resetting
    // `_isDisposed` ensures microtasks scheduled after flag or session
    // changes run normally.
    _isDisposed = false;
    final CatalogueSeerrSessionState session = ref.watch(
      catalogueSeerrSessionProvider,
    );
    // WHY: Selecting strictly module + Jellyfin cross-link flags ensures
    // toggling unrelated Catalogue rail, filter, or trailer flags never
    // rebuilds or cancels in-flight Media Detail or episode fetches.
    final ({bool isModuleEnabled, bool isJellyfinCrossLinkEnabled}) flags = ref
        .watch(
          catalogueFeatureFlagsProvider.select(
            (CatalogueFeatureFlagsState flagsState) => (
              isModuleEnabled: flagsState.isModuleEnabled,
              isJellyfinCrossLinkEnabled: flagsState.isJellyfinCrossLinkEnabled,
            ),
          ),
        );
    final CatalogueJellyfinCrossLinkResolver? crossLinkResolver = ref.watch(
      catalogueJellyfinCrossLinkResolverProvider,
    );
    ref.watch(seerrMediaDetailServiceProvider);

    ref.onDispose(() {
      _isDisposed = true;
      _detailGeneration += 1;
      _episodesGeneration += 1;
      _crossLinkGeneration += 1;
    });

    final bool sessionChanged = !_hasInitializedOnce || _session != session;
    final bool crossLinkConfigChanged =
        _hasInitializedOnce &&
        (_isCrossLinkEnabled != flags.isJellyfinCrossLinkEnabled ||
            _crossLinkResolver != crossLinkResolver);

    _session = session;
    _isCrossLinkEnabled = flags.isJellyfinCrossLinkEnabled;
    _crossLinkResolver = crossLinkResolver;

    if (!flags.isModuleEnabled ||
        session.isRestoring ||
        !session.hasUsableCredentials) {
      _hasInitializedOnce = false;
      return CatalogueMediaDetailViewState(
        isLoadingDetail: session.isRestoring,
      );
    }

    if (sessionChanged) {
      _hasInitializedOnce = true;
      scheduleMicrotask(() {
        if (!_isDisposed && _session.hasUsableCredentials) {
          unawaited(_loadDetail(preserveSeasonSelection: false));
        }
      });
      return CatalogueMediaDetailViewState.initial;
    }

    // WHY: Toggling `section.detail.jellyfin_cross_link` live in Settings must
    // immediately hide or restore the Jellyfin badge and Open on Jellyfin
    // action WITHOUT reloading the Seerr detail payload or losing scroll state.
    if (crossLinkConfigChanged) {
      final CatalogueMediaDetailViewState preservedState = state;
      if (!_isCrossLinkEnabled || _crossLinkResolver == null) {
        _crossLinkGeneration += 1;
        return preservedState.copyWith(clearJellyfinCrossLinkMatch: true);
      }
      final SeerrMediaDetail? loadedDetail = preservedState.detail;
      if (loadedDetail != null) {
        scheduleMicrotask(() {
          if (!_isDisposed && _isCrossLinkEnabled) {
            unawaited(_resolveJellyfinCrossLink(loadedDetail));
          }
        });
      }
      return preservedState;
    }

    return state;
  }

  /// Retries loading the Seerr Movie or TV Series detail.
  Future<void> retryLoadDetail() async {
    if (!_session.hasUsableCredentials) {
      return;
    }
    await _loadDetail(preserveSeasonSelection: true);
  }

  /// Selects [seasonNumber] for a TV series, serving cached episodes
  /// immediately or fetching uncached seasons with a skeleton state.
  Future<void> selectSeason(int seasonNumber) async {
    if (state.selectedSeasonNumber == seasonNumber &&
        state.episodesError == null) {
      return;
    }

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

  /// Loads Radarr (movies) or Sonarr (TV) server configurations and quality
  /// profiles for the Glass Request modal.
  ///
  /// When Seerr responds with `403 Forbidden`, returns a structured
  /// `ResultStatus.unauthorized` result so the Request modal degrades
  /// gracefully to the default server profile flow without showing an error.
  Future<CollectionResult<SeerrArrServerConfig>> fetchArrServers() async {
    if (!_session.hasUsableCredentials) {
      return CollectionResult<SeerrArrServerConfig>.failure(
        status: ResultStatus.offline,
        actionType: ResultActionType.fetch,
        error: const OpenfinError(
          code: OpenfinErrorCodes.seerrConnectorNotConfigured,
          localizationKey:
              OpenfinErrorLocalizationKeys.seerrConnectorNotConfigured,
          technicalMessage: 'Seerr session is not configured.',
        ),
      );
    }

    final SeerrMediaDetailService service = ref.read(
      seerrMediaDetailServiceProvider,
    );
    return service.getArrServers(
      GetSeerrArrServersRequest(
        serverUrl: _session.serverUrl!,
        sessionCredential: _session.sessionCredential!,
        serverType: target.isSeries
            ? SeerrArrServerType.sonarr
            : SeerrArrServerType.radarr,
      ),
    );
  }

  /// Submits a Seerr media request (`POST /api/v1/request`) and refreshes the
  /// detail record on success.
  Future<bool> submitMediaRequest({
    required bool is4k,
    int? serverId,
    int? profileId,
    String? rootFolder,
    List<int>? seasons,
  }) async {
    if (!_session.hasUsableCredentials || state.isSubmittingAction) {
      return false;
    }

    state = state.copyWith(
      isSubmittingAction: true,
      clearActionError: true,
      clearActionSuccessKey: true,
    );

    final SeerrMediaDetailService service = ref.read(
      seerrMediaDetailServiceProvider,
    );
    final ObjectResult<SeerrMediaRequestSummary> result = await service
        .createMediaRequest(
          CreateSeerrMediaRequest(
            serverUrl: _session.serverUrl!,
            sessionCredential: _session.sessionCredential!,
            mediaType: target.mediaType,
            tmdbId: target.tmdbId,
            is4k: is4k,
            arrServerId: serverId,
            profileId: profileId,
            rootFolder: rootFolder,
            seasons: seasons,
          ),
        );

    if (_isDisposed) {
      return false;
    }

    if (result.isFailure) {
      state = state.copyWith(
        isSubmittingAction: false,
        isAuthExpired:
            state.isAuthExpired || result.status == ResultStatus.unauthorized,
        actionError:
            result.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage: 'Failed to submit Seerr media request.',
            ),
      );
      return false;
    }

    state = state.copyWith(
      isSubmittingAction: false,
      actionSuccessKey: 'request',
      clearActionError: true,
    );
    _refreshRecentRequestsRail();
    await _loadDetail(preserveSeasonSelection: true);
    return true;
  }

  /// Cancels a pending Seerr request (`DELETE /api/v1/request/{requestId}`)
  /// and refreshes the detail record on success.
  Future<bool> cancelPendingRequest(int requestId) async {
    if (!_session.hasUsableCredentials || state.isSubmittingAction) {
      return false;
    }

    state = state.copyWith(
      isSubmittingAction: true,
      clearActionError: true,
      clearActionSuccessKey: true,
    );

    final SeerrMediaDetailService service = ref.read(
      seerrMediaDetailServiceProvider,
    );
    final ActionResult result = await service.cancelMediaRequest(
      CancelSeerrMediaRequest(
        serverUrl: _session.serverUrl!,
        sessionCredential: _session.sessionCredential!,
        requestId: requestId,
      ),
    );

    if (_isDisposed) {
      return false;
    }

    if (result.isFailure) {
      state = state.copyWith(
        isSubmittingAction: false,
        isAuthExpired:
            state.isAuthExpired || result.status == ResultStatus.unauthorized,
        actionError:
            result.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage: 'Failed to cancel Seerr media request.',
            ),
      );
      return false;
    }

    state = state.copyWith(
      isSubmittingAction: false,
      actionSuccessKey: 'cancel',
      clearActionError: true,
    );
    _refreshRecentRequestsRail();
    await _loadDetail(preserveSeasonSelection: true);
    return true;
  }

  /// Executes Admin/Manage direct media removal (`DELETE /api/v1/media/{id}`,
  /// optionally deleting Radarr/Sonarr files first when [deleteFiles] is
  /// `true`) and refreshes the detail record on success.
  Future<bool> deleteMedia({required bool deleteFiles}) async {
    final int? mediaInfoId = state.detail?.mediaInfoId;
    if (mediaInfoId == null ||
        !_session.hasUsableCredentials ||
        state.isSubmittingAction) {
      return false;
    }

    state = state.copyWith(
      isSubmittingAction: true,
      clearActionError: true,
      clearActionSuccessKey: true,
    );

    final SeerrMediaDetailService service = ref.read(
      seerrMediaDetailServiceProvider,
    );
    final ActionResult result = await service.deleteMedia(
      DeleteSeerrMediaRequest(
        serverUrl: _session.serverUrl!,
        sessionCredential: _session.sessionCredential!,
        mediaId: mediaInfoId,
        deleteFiles: deleteFiles,
      ),
    );

    if (_isDisposed) {
      return false;
    }

    if (result.isFailure) {
      state = state.copyWith(
        isSubmittingAction: false,
        isAuthExpired:
            state.isAuthExpired || result.status == ResultStatus.unauthorized,
        actionError:
            result.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage: 'Failed to delete Seerr media record.',
            ),
      );
      return false;
    }

    state = state.copyWith(
      isSubmittingAction: false,
      actionSuccessKey: 'admin_remove',
      clearActionError: true,
    );
    _refreshRecentRequestsRail();
    await _loadDetail(preserveSeasonSelection: true);
    return true;
  }

  /// Submits a standard user's pre-filled removal-request issue to Seerr
  /// (`POST /api/v1/issue`, `issueType: 4`).
  Future<bool> submitRemovalIssue({required String message}) async {
    final int? mediaInfoId = state.detail?.mediaInfoId;
    if (mediaInfoId == null ||
        !_session.hasUsableCredentials ||
        state.isSubmittingAction) {
      return false;
    }

    state = state.copyWith(
      isSubmittingAction: true,
      clearActionError: true,
      clearActionSuccessKey: true,
    );

    final SeerrMediaDetailService service = ref.read(
      seerrMediaDetailServiceProvider,
    );
    final ActionResult result = await service.createIssue(
      CreateSeerrIssueRequest(
        serverUrl: _session.serverUrl!,
        sessionCredential: _session.sessionCredential!,
        mediaId: mediaInfoId,
        message: message,
      ),
    );

    if (_isDisposed) {
      return false;
    }

    if (result.isFailure) {
      state = state.copyWith(
        isSubmittingAction: false,
        isAuthExpired:
            state.isAuthExpired || result.status == ResultStatus.unauthorized,
        actionError:
            result.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage: 'Failed to submit Seerr removal request issue.',
            ),
      );
      return false;
    }

    state = state.copyWith(
      isSubmittingAction: false,
      actionSuccessKey: 'user_removal',
      clearActionError: true,
    );
    return true;
  }

  /// Toggles the active title's membership on the signed-in user's native Seerr
  /// Watchlist (`POST /api/v1/watchlist` or `DELETE /api/v1/watchlist/{id}`).
  ///
  /// // WHY: Applies an optimistic toggle guarded by `isTogglingWatchlist` for
  /// // responsive UI feedback, synchronizes `My Wishlist` live via
  /// // `catalogueForYouRailProvider(CatalogueForYouRailId.watchlist)` on
  /// // success (making the rail appear on first add or collapse cleanly when
  /// // removing the last item), and rolls back `isOnWatchlist` cleanly with a
  /// // structured error notice if the Seerr API call fails or returns 401/403.
  Future<bool> toggleWatchlist() async {
    final SeerrMediaDetail? detail = state.detail;
    if (detail == null ||
        !_session.hasUsableCredentials ||
        state.isTogglingWatchlist) {
      return false;
    }

    final bool wasOnWatchlist = state.isOnWatchlist;
    final bool nextIsOnWatchlist = !wasOnWatchlist;

    state = state.copyWith(
      isOnWatchlist: nextIsOnWatchlist,
      isTogglingWatchlist: true,
      clearActionError: true,
      clearActionSuccessKey: true,
    );

    final SeerrCatalogueService catalogueService = ref.read(
      seerrCatalogueServiceProvider,
    );
    final ActionResult result = nextIsOnWatchlist
        ? await catalogueService.addToWatchlist(
            AddSeerrWatchlistItemRequest(
              serverUrl: _session.serverUrl!,
              sessionCredential: _session.sessionCredential!,
              tmdbId: detail.tmdbId,
              mediaType: detail.mediaType,
              title: detail.title,
            ),
          )
        : await catalogueService.removeFromWatchlist(
            RemoveSeerrWatchlistItemRequest(
              serverUrl: _session.serverUrl!,
              sessionCredential: _session.sessionCredential!,
              tmdbId: detail.tmdbId,
              mediaType: detail.mediaType,
            ),
          );

    if (_isDisposed) {
      return false;
    }

    if (result.isFailure) {
      state = state.copyWith(
        isOnWatchlist: wasOnWatchlist,
        isTogglingWatchlist: false,
        isAuthExpired:
            state.isAuthExpired || result.status == ResultStatus.unauthorized,
        actionError:
            result.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage: 'Failed to update Seerr watchlist membership.',
            ),
      );
      return false;
    }

    state = state.copyWith(
      isOnWatchlist: nextIsOnWatchlist,
      isTogglingWatchlist: false,
      actionSuccessKey: nextIsOnWatchlist
          ? 'watchlist_added'
          : 'watchlist_removed',
      clearActionError: true,
    );

    final CatalogueForYouRailNotifier watchlistRailNotifier = ref.read(
      catalogueForYouRailProvider(CatalogueForYouRailId.watchlist).notifier,
    );
    if (nextIsOnWatchlist) {
      watchlistRailNotifier.applyWatchlistItemAdded(
        SeerrCatalogueItem(
          tmdbId: detail.tmdbId,
          mediaType: detail.mediaType,
          title: detail.title,
          overview: detail.overview,
          posterUrl: detail.posterUrl,
          backdropUrl: detail.backdropUrl,
          voteAverage: detail.voteAverage,
          releaseYear: detail.releaseYear,
          availabilityStatus: detail.availabilityStatus,
        ),
      );
    } else {
      watchlistRailNotifier.applyWatchlistItemRemoved(
        tmdbId: detail.tmdbId,
        mediaType: detail.mediaType,
      );
    }

    return true;
  }

  /// Dismisses any active non-blocking success or error notice banner.
  void dismissFeedbackNotice() {
    state = state.copyWith(clearActionError: true, clearActionSuccessKey: true);
  }

  /// Refreshes the user-scoped `My Recent Requests` discovery rail in the
  /// background after a request creation, cancellation, or media deletion so
  /// the `For You` hub immediately reflects the latest Seerr request state.
  void _refreshRecentRequestsRail() {
    if (_isDisposed || !ref.mounted) {
      return;
    }
    unawaited(
      ref
          .read(
            catalogueForYouRailProvider(
              CatalogueForYouRailId.recentRequests,
            ).notifier,
          )
          .refresh(),
    );
  }

  Future<void> _loadDetail({required bool preserveSeasonSelection}) async {
    final int generation = ++_detailGeneration;
    _episodesGeneration += 1;

    if (!preserveSeasonSelection) {
      state = state.copyWith(
        isLoadingDetail: true,
        clearDetailError: true,
        isAuthExpired: false,
      );
    }

    final SeerrMediaDetailService service = ref.read(
      seerrMediaDetailServiceProvider,
    );
    final ObjectResult<SeerrMediaDetail> detailResult = target.isSeries
        ? await service.getTvDetail(
            GetSeerrTvDetailRequest(
              serverUrl: _session.serverUrl!,
              sessionCredential: _session.sessionCredential!,
              tmdbId: target.tmdbId,
              languageCode: _session.languageCode,
            ),
          )
        : await service.getMovieDetail(
            GetSeerrMovieDetailRequest(
              serverUrl: _session.serverUrl!,
              sessionCredential: _session.sessionCredential!,
              tmdbId: target.tmdbId,
              languageCode: _session.languageCode,
            ),
          );

    if (_isDisposed || generation != _detailGeneration) {
      return;
    }

    if (detailResult.isFailure || detailResult.data == null) {
      state = state.copyWith(
        isLoadingDetail: false,
        detailError:
            detailResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.seerrMediaNotFound,
              localizationKey: OpenfinErrorLocalizationKeys.seerrMediaNotFound,
              technicalMessage: 'Seerr returned an empty detail payload.',
            ),
        isAuthExpired: detailResult.status == ResultStatus.unauthorized,
      );
      return;
    }

    final SeerrMediaDetail loadedDetail = detailResult.data!;
    final List<SeerrSeasonSummary> orderedSeasons =
        CatalogueDefaultSeasonResolver.sortSeasons(loadedDetail.seasons);
    final int? nextSeasonNumber;
    if (preserveSeasonSelection &&
        state.selectedSeasonNumber != null &&
        orderedSeasons.any(
          (SeerrSeasonSummary s) =>
              s.seasonNumber == state.selectedSeasonNumber,
        )) {
      nextSeasonNumber = state.selectedSeasonNumber;
    } else {
      nextSeasonNumber =
          CatalogueDefaultSeasonResolver.resolveDefaultSeasonNumber(
            orderedSeasons,
          );
    }

    final bool shouldLoadEpisodes =
        loadedDetail.isSeries &&
        nextSeasonNumber != null &&
        !state.episodesBySeasonNumber.containsKey(nextSeasonNumber);
    final CatalogueForYouRailState watchlistRailState = ref.read(
      catalogueForYouRailProvider(CatalogueForYouRailId.watchlist),
    );
    final bool resolvedIsOnWatchlist =
        loadedDetail.isOnUserWatchlist ||
        watchlistRailState.containsMedia(
          tmdbId: loadedDetail.tmdbId,
          mediaType: loadedDetail.mediaType,
        );

    state = state.copyWith(
      detail: loadedDetail,
      selectedSeasonNumber: nextSeasonNumber,
      clearSelectedSeasonNumber: nextSeasonNumber == null,
      isLoadingDetail: false,
      clearDetailError: true,
      isAuthExpired: false,
      isLoadingEpisodes: shouldLoadEpisodes,
      clearEpisodesError: true,
      isOnWatchlist: resolvedIsOnWatchlist,
    );

    if (_isCrossLinkEnabled && _crossLinkResolver != null) {
      unawaited(_resolveJellyfinCrossLink(loadedDetail));
    }

    if (shouldLoadEpisodes) {
      await _loadEpisodesForSeason(nextSeasonNumber);
    }
  }

  Future<void> _loadEpisodesForSeason(int seasonNumber) async {
    final int generation = ++_episodesGeneration;
    final SeerrMediaDetailService service = ref.read(
      seerrMediaDetailServiceProvider,
    );
    final CollectionResult<SeerrEpisodeItem> result = await service
        .getTvSeasonEpisodes(
          GetSeerrTvSeasonEpisodesRequest(
            serverUrl: _session.serverUrl!,
            sessionCredential: _session.sessionCredential!,
            tmdbId: target.tmdbId,
            seasonNumber: seasonNumber,
            languageCode: _session.languageCode,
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
              technicalMessage: 'Failed to load Seerr season episodes.',
            ),
        isAuthExpired:
            state.isAuthExpired || result.status == ResultStatus.unauthorized,
      );
      return;
    }

    final Map<int, List<SeerrEpisodeItem>> updatedCache =
        <int, List<SeerrEpisodeItem>>{
          ...state.episodesBySeasonNumber,
          seasonNumber: result.items,
        };

    state = state.copyWith(
      episodesBySeasonNumber: updatedCache,
      isLoadingEpisodes: false,
      clearEpisodesError: true,
    );
  }

  Future<void> _resolveJellyfinCrossLink(SeerrMediaDetail detail) async {
    final CatalogueJellyfinCrossLinkResolver? resolver = _crossLinkResolver;
    if (!_isCrossLinkEnabled || resolver == null) {
      return;
    }
    final int generation = ++_crossLinkGeneration;
    final ObjectResult<JellyfinCrossLinkMatch?> result = await resolver(
      mediaType: detail.mediaType,
      tmdbId: detail.tmdbId,
      imdbId: detail.imdbId,
    );

    if (_isDisposed ||
        generation != _crossLinkGeneration ||
        !_isCrossLinkEnabled) {
      return;
    }

    if (result.isSuccess && result.data != null) {
      state = state.copyWith(jellyfinCrossLinkMatch: result.data);
    } else {
      state = state.copyWith(clearJellyfinCrossLinkMatch: true);
    }
  }
}
