import 'package:meta/meta.dart';

import '../detail/media_credits.dart';
import '../trailer/media_trailer_source.dart';
import 'seerr_media_availability_status.dart';
import 'seerr_media_request_summary.dart';
import 'seerr_media_type.dart';
import 'seerr_season_summary.dart';

/// Immutable full-detail domain entity representing a Seerr Movie or TV Series
/// returned by `GET /api/v1/movie/{id}` or `GET /api/v1/tv/{id}`.
@immutable
final class SeerrMediaDetail {
  /// Creates an immutable [SeerrMediaDetail].
  SeerrMediaDetail({
    required this.tmdbId,
    required this.mediaType,
    required this.title,
    this.imdbId,
    this.mediaInfoId,
    this.tagline,
    this.overview,
    this.posterUrl,
    this.backdropUrl,
    this.releaseYear,
    this.endYear,
    this.runtimeMinutes,
    this.averageEpisodeRuntimeMinutes,
    this.seasonCount,
    this.voteAverage,
    this.contentRating,
    this.seriesStatus,
    Iterable<String> genres = const <String>[],
    Iterable<String> spokenLanguages = const <String>[],
    this.availabilityStatus = SeerrMediaAvailabilityStatus.unknown,
    this.isOnUserWatchlist = false,
    Iterable<SeerrMediaRequestSummary> requests =
        const <SeerrMediaRequestSummary>[],
    Iterable<SeerrSeasonSummary> seasons = const <SeerrSeasonSummary>[],
    Iterable<MediaTrailerSource> trailers = const <MediaTrailerSource>[],
    this.credits = MediaCredits.empty,
  }) : genres = List<String>.unmodifiable(genres),
       spokenLanguages = List<String>.unmodifiable(spokenLanguages),
       requests = List<SeerrMediaRequestSummary>.unmodifiable(requests),
       seasons = List<SeerrSeasonSummary>.unmodifiable(seasons),
       trailers = List<MediaTrailerSource>.unmodifiable(trailers);

  /// Stable numeric TMDB identifier for this title.
  final int tmdbId;

  /// Optional IMDb identifier (`externalIds.imdbId`, for example `tt1375666`).
  final String? imdbId;

  /// Optional Seerr internal `mediaInfo.id` required for direct deletion
  /// (`DELETE /api/v1/media/{mediaId}`) and issue creation
  /// (`POST /api/v1/issue`).
  final int? mediaInfoId;

  /// Whether this detail record represents a movie or TV series.
  final SeerrMediaType mediaType;

  /// Localized display title.
  final String title;

  /// Optional tagline.
  final String? tagline;

  /// Optional plot synopsis / overview text.
  final String? overview;

  /// Optional absolute HTTPS `2:3` poster image URL.
  final String? posterUrl;

  /// Optional absolute HTTPS `16:9` backdrop image URL.
  final String? backdropUrl;

  /// Optional four-digit release or first-air year.
  final int? releaseYear;

  /// Optional four-digit last-air year (for ended TV series).
  final int? endYear;

  /// Optional movie runtime in minutes.
  final int? runtimeMinutes;

  /// Optional average episode runtime in minutes (TV series).
  final int? averageEpisodeRuntimeMinutes;

  /// Optional total number of non-special seasons (TV series).
  final int? seasonCount;

  /// Optional TMDB vote average on a `0.0`–`10.0` scale.
  final double? voteAverage;

  /// Optional age certification / content rating (for example `PG-13`, `TV-MA`).
  final String? contentRating;

  /// Optional raw series broadcast status reported by TMDB/Seerr (for example
  /// `Returning Series`, `Ended`, `Canceled`).
  final String? seriesStatus;

  /// Unmodifiable list of localized genre display names.
  final List<String> genres;

  /// Unmodifiable deduplicated list of ISO 639-1 spoken/original language
  /// codes (for example `en`, `fr`, `ja`).
  final List<String> spokenLanguages;

  /// Overall Seerr request/library availability status.
  final SeerrMediaAvailabilityStatus availabilityStatus;

  /// Whether the signed-in Seerr user currently has this title on their native
  /// Seerr Watchlist (`onUserWatchlist`).
  final bool isOnUserWatchlist;

  /// Unmodifiable list of Seerr requests associated with this media record.
  final List<SeerrMediaRequestSummary> requests;

  /// Unmodifiable ordered list of TV series seasons (`Specials` / `0` sorted
  /// last).
  final List<SeerrSeasonSummary> seasons;

  /// Unmodifiable list of filtered YouTube `Trailer` and `Teaser` candidates
  /// extracted from Seerr `relatedVideos`.
  final List<MediaTrailerSource> trailers;

  /// Extended Metadata & Credits (directors/creators, writers,
  /// studios/networks, and ordered cast) extracted from Seerr detail payloads.
  final MediaCredits credits;

  /// Returns `true` when this detail record represents a TV series.
  bool get isSeries => mediaType == SeerrMediaType.tv;

  /// Returns non-special season numbers that are currently unrequested.
  List<int> get unrequestedSeasonNumbers => List<int>.unmodifiable(
    seasons
        .where(
          (SeerrSeasonSummary season) =>
              !season.isSpecials && season.isUnrequested,
        )
        .map((SeerrSeasonSummary season) => season.seasonNumber),
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrMediaDetail &&
        other.tmdbId == tmdbId &&
        other.imdbId == imdbId &&
        other.mediaInfoId == mediaInfoId &&
        other.mediaType == mediaType &&
        other.title == title &&
        other.tagline == tagline &&
        other.overview == overview &&
        other.posterUrl == posterUrl &&
        other.backdropUrl == backdropUrl &&
        other.releaseYear == releaseYear &&
        other.endYear == endYear &&
        other.runtimeMinutes == runtimeMinutes &&
        other.averageEpisodeRuntimeMinutes == averageEpisodeRuntimeMinutes &&
        other.seasonCount == seasonCount &&
        other.voteAverage == voteAverage &&
        other.contentRating == contentRating &&
        other.seriesStatus == seriesStatus &&
        _areListsEqual<String>(other.genres, genres) &&
        _areListsEqual<String>(other.spokenLanguages, spokenLanguages) &&
        other.availabilityStatus == availabilityStatus &&
        other.isOnUserWatchlist == isOnUserWatchlist &&
        _areListsEqual<SeerrMediaRequestSummary>(other.requests, requests) &&
        _areListsEqual<SeerrSeasonSummary>(other.seasons, seasons) &&
        _areListsEqual<MediaTrailerSource>(other.trailers, trailers) &&
        other.credits == credits;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
    tmdbId,
    imdbId,
    mediaInfoId,
    mediaType,
    title,
    tagline,
    overview,
    posterUrl,
    backdropUrl,
    releaseYear,
    endYear,
    runtimeMinutes,
    averageEpisodeRuntimeMinutes,
    seasonCount,
    voteAverage,
    contentRating,
    seriesStatus,
    Object.hashAll(genres),
    Object.hashAll(spokenLanguages),
    availabilityStatus,
    isOnUserWatchlist,
    Object.hashAll(requests),
    Object.hashAll(seasons),
    Object.hashAll(trailers),
    credits,
  ]);

  @override
  String toString() {
    return 'SeerrMediaDetail('
        'tmdbId: $tmdbId, '
        'mediaType: $mediaType, '
        'title: $title, '
        'availabilityStatus: $availabilityStatus, '
        'isOnUserWatchlist: $isOnUserWatchlist, '
        'seasonsCount: ${seasons.length}'
        ')';
  }

  static bool _areListsEqual<T>(List<T> first, List<T> second) {
    if (first.length != second.length) {
      return false;
    }
    for (int itemIndex = 0; itemIndex < first.length; itemIndex += 1) {
      if (first[itemIndex] != second[itemIndex]) {
        return false;
      }
    }
    return true;
  }
}
