import 'package:meta/meta.dart';

import '../detail/media_credits.dart';
import '../trailer/media_trailer_source.dart';
import 'jellyfin_external_ids.dart';
import 'jellyfin_media_source_option.dart';
import 'jellyfin_media_stream_summary.dart';
import 'jellyfin_series_status.dart';

/// Immutable full-detail domain entity representing a Jellyfin Movie or Series
/// returned by `GET Users/{userId}/Items/{itemId}`.
@immutable
final class JellyfinMediaDetail {
  /// Creates an immutable [JellyfinMediaDetail].
  JellyfinMediaDetail({
    required this.id,
    required this.title,
    required this.isSeries,
    this.tagline,
    this.overview,
    this.posterUrl,
    this.backdropUrl,
    this.releaseYear,
    this.endYear,
    this.runtimeMinutes,
    this.averageEpisodeRuntimeMinutes,
    this.seasonCount,
    this.communityRating,
    this.officialRating,
    this.seriesStatus = JellyfinSeriesStatus.unknown,
    Iterable<String> genres = const <String>[],
    Iterable<JellyfinMediaSourceOption> mediaSources =
        const <JellyfinMediaSourceOption>[],
    JellyfinMediaStreamSummary? mediaStreams,
    this.externalIds = JellyfinExternalIds.empty,
    this.isFavorite = false,
    this.isPlayed = false,
    this.unplayedEpisodeCount = 0,
    this.playbackProgressFraction,
    this.playbackPositionTicks = 0,
    this.runtimeTicks = 0,
    this.localTrailerCount = 0,
    Iterable<MediaTrailerSource> remoteTrailers = const <MediaTrailerSource>[],
    this.credits = MediaCredits.empty,
  }) : genres = List<String>.unmodifiable(genres),
       mediaSources = List<JellyfinMediaSourceOption>.unmodifiable(
         mediaSources,
       ),
       mediaStreams = mediaStreams ?? JellyfinMediaStreamSummary.empty,
       remoteTrailers = List<MediaTrailerSource>.unmodifiable(remoteTrailers);

  /// Unique Jellyfin item identifier.
  final String id;

  /// Display title of the movie or series.
  final String title;

  /// Whether this detail item represents a TV series (`true`) or movie (`false`).
  final bool isSeries;

  /// Optional primary tagline (`Taglines[0]`).
  final String? tagline;

  /// Optional full synopsis / overview text.
  final String? overview;

  /// Optional optimized HTTPS `2:3` primary poster URL.
  final String? posterUrl;

  /// Optional optimized HTTPS `16:9` backdrop image URL.
  final String? backdropUrl;

  /// Optional four-digit release or premiere year.
  final int? releaseYear;

  /// Optional four-digit end year for ended series.
  final int? endYear;

  /// Optional runtime in whole minutes (movies).
  final int? runtimeMinutes;

  /// Optional average episode runtime in whole minutes (series).
  final int? averageEpisodeRuntimeMinutes;

  /// Optional number of seasons (`ChildCount` on series items).
  final int? seasonCount;

  /// Optional community rating on a `0.0`–`10.0` scale.
  final double? communityRating;

  /// Optional age certification / content rating (`OfficialRating`, e.g.
  /// `PG-13`, `TV-MA`).
  final String? officialRating;

  /// Normalized broadcast run status for TV series.
  final JellyfinSeriesStatus seriesStatus;

  /// Unmodifiable list of genre names attached to this item.
  final List<String> genres;

  /// Unmodifiable list of physical Jellyfin media sources available for this
  /// item (populated for movies with one or more files/cuts).
  final List<JellyfinMediaSourceOption> mediaSources;

  /// Aggregated video/audio quality and language stream summary.
  final JellyfinMediaStreamSummary mediaStreams;

  /// External provider identifiers (TMDB / IMDb) for cross-module matching.
  final JellyfinExternalIds externalIds;

  /// Whether the authenticated user has marked this item as a favorite.
  final bool isFavorite;

  /// Whether the authenticated user has marked this item as completely played.
  final bool isPlayed;

  /// Number of remaining unplayed episodes (series only).
  final int unplayedEpisodeCount;

  /// Optional normalized playback progress fraction (`0.0 < fraction < 1.0`)
  /// for partially watched movies.
  final double? playbackProgressFraction;

  /// Current resume position in Jellyfin ticks (`10,000,000` ticks = 1 second).
  final int playbackPositionTicks;

  /// Total media runtime in Jellyfin ticks (`10,000,000` ticks = 1 second).
  final int runtimeTicks;

  /// Number of server-hosted Local Trailers reported by Jellyfin
  /// (`LocalTrailerCount`).
  final int localTrailerCount;

  /// Unmodifiable list of remote YouTube trailers reported by Jellyfin
  /// (`RemoteTrailers`).
  final List<MediaTrailerSource> remoteTrailers;

  /// Extended Metadata & Credits (directors/creators, writers, studios, and
  /// actor cast) extracted from Jellyfin `People` and `Studios`.
  final MediaCredits credits;

  /// Returns `true` when this movie is partially watched and has a meaningful
  /// resume position.
  bool get hasResumeProgress =>
      !isSeries &&
      !isPlayed &&
      playbackProgressFraction != null &&
      playbackProgressFraction! > 0.0 &&
      playbackProgressFraction! < 1.0;

  /// Remaining duration in whole minutes for a partially watched movie, or
  /// `null` when unavailable or not in progress.
  int? get remainingMinutes {
    if (!hasResumeProgress || runtimeTicks <= 0) {
      return null;
    }
    final int remainingTicks = runtimeTicks - playbackPositionTicks;
    if (remainingTicks <= 0) {
      return null;
    }
    const int ticksPerMinute = 600000000;
    final int computedMinutes = (remainingTicks / ticksPerMinute).ceil();
    return computedMinutes > 0 ? computedMinutes : 1;
  }

  /// Returns a copy of this detail entity with updated user-mutable fields.
  JellyfinMediaDetail copyWith({
    bool? isFavorite,
    bool? isPlayed,
    int? unplayedEpisodeCount,
    double? playbackProgressFraction,
    bool clearPlaybackProgress = false,
    int? playbackPositionTicks,
  }) {
    return JellyfinMediaDetail(
      id: id,
      title: title,
      isSeries: isSeries,
      tagline: tagline,
      overview: overview,
      posterUrl: posterUrl,
      backdropUrl: backdropUrl,
      releaseYear: releaseYear,
      endYear: endYear,
      runtimeMinutes: runtimeMinutes,
      averageEpisodeRuntimeMinutes: averageEpisodeRuntimeMinutes,
      seasonCount: seasonCount,
      communityRating: communityRating,
      officialRating: officialRating,
      seriesStatus: seriesStatus,
      genres: genres,
      mediaSources: mediaSources,
      mediaStreams: mediaStreams,
      externalIds: externalIds,
      isFavorite: isFavorite ?? this.isFavorite,
      isPlayed: isPlayed ?? this.isPlayed,
      unplayedEpisodeCount: unplayedEpisodeCount ?? this.unplayedEpisodeCount,
      playbackProgressFraction: clearPlaybackProgress
          ? null
          : (playbackProgressFraction ?? this.playbackProgressFraction),
      playbackPositionTicks:
          playbackPositionTicks ?? this.playbackPositionTicks,
      runtimeTicks: runtimeTicks,
      localTrailerCount: localTrailerCount,
      remoteTrailers: remoteTrailers,
      credits: credits,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinMediaDetail &&
        other.id == id &&
        other.title == title &&
        other.isSeries == isSeries &&
        other.tagline == tagline &&
        other.overview == overview &&
        other.posterUrl == posterUrl &&
        other.backdropUrl == backdropUrl &&
        other.releaseYear == releaseYear &&
        other.endYear == endYear &&
        other.runtimeMinutes == runtimeMinutes &&
        other.averageEpisodeRuntimeMinutes == averageEpisodeRuntimeMinutes &&
        other.seasonCount == seasonCount &&
        other.communityRating == communityRating &&
        other.officialRating == officialRating &&
        other.seriesStatus == seriesStatus &&
        _areStringListsEqual(other.genres, genres) &&
        _areMediaSourceListsEqual(other.mediaSources, mediaSources) &&
        other.mediaStreams == mediaStreams &&
        other.externalIds == externalIds &&
        other.isFavorite == isFavorite &&
        other.isPlayed == isPlayed &&
        other.unplayedEpisodeCount == unplayedEpisodeCount &&
        other.playbackProgressFraction == playbackProgressFraction &&
        other.playbackPositionTicks == playbackPositionTicks &&
        other.runtimeTicks == runtimeTicks &&
        other.localTrailerCount == localTrailerCount &&
        _areTrailerListsEqual(other.remoteTrailers, remoteTrailers) &&
        other.credits == credits;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
    id,
    title,
    isSeries,
    tagline,
    overview,
    posterUrl,
    backdropUrl,
    releaseYear,
    endYear,
    runtimeMinutes,
    averageEpisodeRuntimeMinutes,
    seasonCount,
    communityRating,
    officialRating,
    seriesStatus,
    Object.hashAll(genres),
    Object.hashAll(mediaSources),
    mediaStreams,
    externalIds,
    isFavorite,
    isPlayed,
    unplayedEpisodeCount,
    playbackProgressFraction,
    playbackPositionTicks,
    runtimeTicks,
    localTrailerCount,
    Object.hashAll(remoteTrailers),
    credits,
  ]);

  @override
  String toString() {
    return 'JellyfinMediaDetail('
        'id: $id, '
        'title: $title, '
        'isSeries: $isSeries, '
        'isFavorite: $isFavorite, '
        'isPlayed: $isPlayed'
        ')';
  }

  static bool _areStringListsEqual(List<String> first, List<String> second) {
    if (first.length != second.length) {
      return false;
    }
    for (int genreIndex = 0; genreIndex < first.length; genreIndex += 1) {
      if (first[genreIndex] != second[genreIndex]) {
        return false;
      }
    }
    return true;
  }

  static bool _areMediaSourceListsEqual(
    List<JellyfinMediaSourceOption> first,
    List<JellyfinMediaSourceOption> second,
  ) {
    if (first.length != second.length) {
      return false;
    }
    for (int sourceIndex = 0; sourceIndex < first.length; sourceIndex += 1) {
      if (first[sourceIndex] != second[sourceIndex]) {
        return false;
      }
    }
    return true;
  }

  static bool _areTrailerListsEqual(
    List<MediaTrailerSource> first,
    List<MediaTrailerSource> second,
  ) {
    if (first.length != second.length) {
      return false;
    }
    for (int trailerIndex = 0; trailerIndex < first.length; trailerIndex += 1) {
      if (first[trailerIndex] != second[trailerIndex]) {
        return false;
      }
    }
    return true;
  }
}
