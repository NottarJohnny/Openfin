import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable presentation state for a Jellyfin Movie or Series detail view
/// managed by `LibraryMediaDetailNotifier`.
@immutable
final class LibraryMediaDetailViewState {
  /// Creates an immutable [LibraryMediaDetailViewState].
  LibraryMediaDetailViewState({
    this.detail,
    Iterable<JellyfinSeasonItem> seasons = const <JellyfinSeasonItem>[],
    this.selectedSeasonNumber,
    Map<int, List<JellyfinEpisodeItem>> episodesBySeasonNumber =
        const <int, List<JellyfinEpisodeItem>>{},
    this.nextUpEpisode,
    this.isLoadingDetail = false,
    this.detailError,
    this.isAuthExpired = false,
    this.isLoadingEpisodes = false,
    this.episodesError,
    this.isTogglingFavorite = false,
    this.isTogglingPlayed = false,
    Iterable<String> togglingEpisodeIds = const <String>[],
    Iterable<String> togglingSeasonIds = const <String>[],
    this.mutationError,
    Map<String, String> selectedMediaSourceIdByItemId =
        const <String, String>{},
    this.resolvedTrailer,
  }) : seasons = List<JellyfinSeasonItem>.unmodifiable(seasons),
       episodesBySeasonNumber =
           Map<int, List<JellyfinEpisodeItem>>.unmodifiable(
             <int, List<JellyfinEpisodeItem>>{
               for (final MapEntry<int, List<JellyfinEpisodeItem>> entry
                   in episodesBySeasonNumber.entries)
                 entry.key: List<JellyfinEpisodeItem>.unmodifiable(entry.value),
             },
           ),
       togglingEpisodeIds = Set<String>.unmodifiable(togglingEpisodeIds),
       togglingSeasonIds = Set<String>.unmodifiable(togglingSeasonIds),
       selectedMediaSourceIdByItemId = Map<String, String>.unmodifiable(
         selectedMediaSourceIdByItemId,
       );

  /// Initial loading state prior to the first Jellyfin detail response.
  static final LibraryMediaDetailViewState initial =
      LibraryMediaDetailViewState(isLoadingDetail: true);

  /// Loaded full Jellyfin Movie or Series detail entity, or `null` before load.
  final JellyfinMediaDetail? detail;

  /// Ordered TV series seasons (`Specials` / `0` placed last).
  final List<JellyfinSeasonItem> seasons;

  /// Currently selected season number (`0` for Specials), or `null`.
  final int? selectedSeasonNumber;

  /// In-memory per-season episode cache keyed by `seasonNumber`.
  final Map<int, List<JellyfinEpisodeItem>> episodesBySeasonNumber;

  /// Optional Jellyfin NextUp episode used for smart default season selection
  /// and primary `Resume SxxExx` / `Watch SxxExx` CTA resolution.
  final JellyfinEpisodeItem? nextUpEpisode;

  /// `true` while the initial or retried detail fetch is in flight.
  final bool isLoadingDetail;

  /// Structured error emitted when the detail fetch failed.
  final OpenfinError? detailError;

  /// `true` when Jellyfin rejected the request with `401 Unauthorized`.
  final bool isAuthExpired;

  /// `true` while fetching episodes for an uncached season.
  final bool isLoadingEpisodes;

  /// Structured error emitted when fetching episodes for the active season
  /// failed.
  final OpenfinError? episodesError;

  /// `true` while a Favorite mutation is in flight.
  final bool isTogglingFavorite;

  /// `true` while a Movie/Series Played mutation is in flight.
  final bool isTogglingPlayed;

  /// Set of episode IDs currently undergoing a Played/Unplayed mutation.
  final Set<String> togglingEpisodeIds;

  /// Set of season IDs currently undergoing a season-level Played/Unplayed
  /// mutation.
  final Set<String> togglingSeasonIds;

  /// Optional non-blocking structured error from a failed Favorite or Played
  /// mutation (surfaced via an inline `GlassNoticeBannerWidget`).
  final OpenfinError? mutationError;

  /// Pre-launch selected Jellyfin `MediaSource.Id` keyed by movie or episode
  /// item ID.
  final Map<String, String> selectedMediaSourceIdByItemId;

  /// Resolved primary trailer candidate for this Jellyfin item (server-hosted
  /// Local Trailer prioritized over Remote YouTube Trailer), or `null` when
  /// unavailable or when `capability.detail.trailers` is disabled.
  final MediaTrailerSource? resolvedTrailer;

  /// Resolves the active `MediaSource.Id` for [itemId] against
  /// [availableSources], falling back to the first source when no explicit
  /// selection exists or when the previously selected ID is no longer present.
  ///
  /// Returns `null` when [availableSources] is empty.
  String? selectedMediaSourceIdFor(
    String itemId,
    List<JellyfinMediaSourceOption> availableSources,
  ) {
    if (availableSources.isEmpty) {
      return null;
    }
    final String? chosenId = selectedMediaSourceIdByItemId[itemId];
    if (chosenId != null) {
      for (final JellyfinMediaSourceOption option in availableSources) {
        if (option.id == chosenId) {
          return chosenId;
        }
      }
    }
    return availableSources.first.id;
  }

  /// Cached episodes for [selectedSeasonNumber], or empty when not yet loaded.
  List<JellyfinEpisodeItem> get activeSeasonEpisodes {
    final int? activeSeason = selectedSeasonNumber;
    if (activeSeason == null) {
      return const <JellyfinEpisodeItem>[];
    }
    return episodesBySeasonNumber[activeSeason] ??
        const <JellyfinEpisodeItem>[];
  }

  /// Returns a copy of this view state with updated fields.
  LibraryMediaDetailViewState copyWith({
    JellyfinMediaDetail? detail,
    bool clearDetail = false,
    Iterable<JellyfinSeasonItem>? seasons,
    int? selectedSeasonNumber,
    bool clearSelectedSeasonNumber = false,
    Map<int, List<JellyfinEpisodeItem>>? episodesBySeasonNumber,
    JellyfinEpisodeItem? nextUpEpisode,
    bool clearNextUpEpisode = false,
    bool? isLoadingDetail,
    OpenfinError? detailError,
    bool clearDetailError = false,
    bool? isAuthExpired,
    bool? isLoadingEpisodes,
    OpenfinError? episodesError,
    bool clearEpisodesError = false,
    bool? isTogglingFavorite,
    bool? isTogglingPlayed,
    Iterable<String>? togglingEpisodeIds,
    Iterable<String>? togglingSeasonIds,
    OpenfinError? mutationError,
    bool clearMutationError = false,
    Map<String, String>? selectedMediaSourceIdByItemId,
    MediaTrailerSource? resolvedTrailer,
    bool clearResolvedTrailer = false,
  }) {
    return LibraryMediaDetailViewState(
      detail: clearDetail ? null : (detail ?? this.detail),
      seasons: seasons ?? this.seasons,
      selectedSeasonNumber: clearSelectedSeasonNumber
          ? null
          : (selectedSeasonNumber ?? this.selectedSeasonNumber),
      episodesBySeasonNumber:
          episodesBySeasonNumber ?? this.episodesBySeasonNumber,
      nextUpEpisode: clearNextUpEpisode
          ? null
          : (nextUpEpisode ?? this.nextUpEpisode),
      isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
      detailError: clearDetailError ? null : (detailError ?? this.detailError),
      isAuthExpired: isAuthExpired ?? this.isAuthExpired,
      isLoadingEpisodes: isLoadingEpisodes ?? this.isLoadingEpisodes,
      episodesError: clearEpisodesError
          ? null
          : (episodesError ?? this.episodesError),
      isTogglingFavorite: isTogglingFavorite ?? this.isTogglingFavorite,
      isTogglingPlayed: isTogglingPlayed ?? this.isTogglingPlayed,
      togglingEpisodeIds: togglingEpisodeIds ?? this.togglingEpisodeIds,
      togglingSeasonIds: togglingSeasonIds ?? this.togglingSeasonIds,
      mutationError: clearMutationError
          ? null
          : (mutationError ?? this.mutationError),
      selectedMediaSourceIdByItemId:
          selectedMediaSourceIdByItemId ?? this.selectedMediaSourceIdByItemId,
      resolvedTrailer: clearResolvedTrailer
          ? null
          : (resolvedTrailer ?? this.resolvedTrailer),
    );
  }
}
