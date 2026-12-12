import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable presentation state for a Seerr Catalogue Movie or TV Series
/// detail view managed by `CatalogueMediaDetailNotifier`.
@immutable
final class CatalogueMediaDetailViewState {
  /// Creates an immutable [CatalogueMediaDetailViewState].
  CatalogueMediaDetailViewState({
    this.detail,
    this.selectedSeasonNumber,
    Map<int, List<SeerrEpisodeItem>> episodesBySeasonNumber =
        const <int, List<SeerrEpisodeItem>>{},
    this.jellyfinCrossLinkMatch,
    this.isLoadingDetail = false,
    this.detailError,
    this.isAuthExpired = false,
    this.isLoadingEpisodes = false,
    this.episodesError,
    this.isSubmittingAction = false,
    this.isOnWatchlist = false,
    this.isTogglingWatchlist = false,
    this.actionError,
    this.actionSuccessKey,
  }) : episodesBySeasonNumber = Map<int, List<SeerrEpisodeItem>>.unmodifiable(
         <int, List<SeerrEpisodeItem>>{
           for (final MapEntry<int, List<SeerrEpisodeItem>> entry
               in episodesBySeasonNumber.entries)
             entry.key: List<SeerrEpisodeItem>.unmodifiable(entry.value),
         },
       );

  /// Initial loading state prior to the first Seerr detail response.
  static final CatalogueMediaDetailViewState initial =
      CatalogueMediaDetailViewState(isLoadingDetail: true);

  /// Loaded full Seerr Movie or TV Series detail entity.
  final SeerrMediaDetail? detail;

  /// Currently selected TV season number (`0` for Specials), or `null`.
  final int? selectedSeasonNumber;

  /// In-memory per-season episode cache keyed by `seasonNumber`.
  final Map<int, List<SeerrEpisodeItem>> episodesBySeasonNumber;

  /// Optional cross-module Jellyfin match resolved via TMDB/IMDb ID when both
  /// servers are connected and `section.detail.jellyfin_cross_link` is enabled.
  final JellyfinCrossLinkMatch? jellyfinCrossLinkMatch;

  /// `true` while fetching initial or refreshed Seerr detail metadata.
  final bool isLoadingDetail;

  /// Structured error emitted when the detail fetch failed.
  final OpenfinError? detailError;

  /// `true` when Seerr rejected a request with `401 Unauthorized`.
  final bool isAuthExpired;

  /// `true` while fetching episodes for an uncached TV season.
  final bool isLoadingEpisodes;

  /// Structured error emitted when fetching episodes for the active season
  /// failed.
  final OpenfinError? episodesError;

  /// `true` while a Request, Cancel, Delete, or Removal Issue mutation is in
  /// flight.
  final bool isSubmittingAction;

  /// `true` when this title is currently on the signed-in user's native Seerr
  /// Watchlist.
  final bool isOnWatchlist;

  /// `true` while a Watchlist add/remove mutation is in flight.
  final bool isTogglingWatchlist;

  /// Optional non-blocking structured error from a failed Seerr mutation.
  final OpenfinError? actionError;

  /// Optional semantic key identifying a non-blocking success notice
  /// (`'request'`, `'cancel'`, `'admin_remove'`, `'user_removal'`).
  final String? actionSuccessKey;

  /// Cached episodes for [selectedSeasonNumber], or empty when not yet loaded.
  List<SeerrEpisodeItem> get activeSeasonEpisodes {
    final int? activeSeason = selectedSeasonNumber;
    if (activeSeason == null) {
      return const <SeerrEpisodeItem>[];
    }
    return episodesBySeasonNumber[activeSeason] ?? const <SeerrEpisodeItem>[];
  }

  /// Returns a copy of this view state with updated fields.
  CatalogueMediaDetailViewState copyWith({
    SeerrMediaDetail? detail,
    bool clearDetail = false,
    int? selectedSeasonNumber,
    bool clearSelectedSeasonNumber = false,
    Map<int, List<SeerrEpisodeItem>>? episodesBySeasonNumber,
    JellyfinCrossLinkMatch? jellyfinCrossLinkMatch,
    bool clearJellyfinCrossLinkMatch = false,
    bool? isLoadingDetail,
    OpenfinError? detailError,
    bool clearDetailError = false,
    bool? isAuthExpired,
    bool? isLoadingEpisodes,
    OpenfinError? episodesError,
    bool clearEpisodesError = false,
    bool? isSubmittingAction,
    bool? isOnWatchlist,
    bool? isTogglingWatchlist,
    OpenfinError? actionError,
    bool clearActionError = false,
    String? actionSuccessKey,
    bool clearActionSuccessKey = false,
  }) {
    return CatalogueMediaDetailViewState(
      detail: clearDetail ? null : (detail ?? this.detail),
      selectedSeasonNumber: clearSelectedSeasonNumber
          ? null
          : (selectedSeasonNumber ?? this.selectedSeasonNumber),
      episodesBySeasonNumber:
          episodesBySeasonNumber ?? this.episodesBySeasonNumber,
      jellyfinCrossLinkMatch: clearJellyfinCrossLinkMatch
          ? null
          : (jellyfinCrossLinkMatch ?? this.jellyfinCrossLinkMatch),
      isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
      detailError: clearDetailError ? null : (detailError ?? this.detailError),
      isAuthExpired: isAuthExpired ?? this.isAuthExpired,
      isLoadingEpisodes: isLoadingEpisodes ?? this.isLoadingEpisodes,
      episodesError: clearEpisodesError
          ? null
          : (episodesError ?? this.episodesError),
      isSubmittingAction: isSubmittingAction ?? this.isSubmittingAction,
      isOnWatchlist: isOnWatchlist ?? this.isOnWatchlist,
      isTogglingWatchlist: isTogglingWatchlist ?? this.isTogglingWatchlist,
      actionError: clearActionError ? null : (actionError ?? this.actionError),
      actionSuccessKey: clearActionSuccessKey
          ? null
          : (actionSuccessKey ?? this.actionSuccessKey),
    );
  }
}
