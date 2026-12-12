import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single row returned by Seerr's native user
/// watchlist endpoint (`GET api/v1/user/{userId}/watchlist`).
@immutable
final class SeerrWatchlistItemDto {
  /// Creates a [SeerrWatchlistItemDto].
  const SeerrWatchlistItemDto({
    required this.tmdbId,
    required this.mediaType,
    this.title,
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    this.firstAirDate,
    this.voteAverage,
    this.mediaInfoStatus,
  });

  /// Attempts to parse a single raw watchlist JSON entry, returning `null` if
  /// the entry lacks a positive numeric `tmdbId` or a valid `mediaType`.
  static SeerrWatchlistItemDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawTmdbId = rawJson['tmdbId'] ?? rawJson['id'];
    if (rawTmdbId is! num || rawTmdbId.toInt() <= 0) {
      return null;
    }

    final String? mediaType = _readOptionalString(rawJson['mediaType']);
    if (mediaType == null) {
      return null;
    }

    int? mediaInfoStatus;
    final Object? rawMediaInfo = rawJson['mediaInfo'];
    if (rawMediaInfo is Map<Object?, Object?>) {
      final Object? rawStatus = rawMediaInfo['status'];
      if (rawStatus is num) {
        mediaInfoStatus = rawStatus.toInt();
      }
    }

    return SeerrWatchlistItemDto(
      tmdbId: rawTmdbId.toInt(),
      mediaType: mediaType.toLowerCase(),
      title: _readOptionalString(rawJson['title'] ?? rawJson['name']),
      posterPath: _readOptionalString(rawJson['posterPath']),
      backdropPath: _readOptionalString(rawJson['backdropPath']),
      releaseDate: _readOptionalString(rawJson['releaseDate']),
      firstAirDate: _readOptionalString(rawJson['firstAirDate']),
      voteAverage: rawJson['voteAverage'] is num
          ? (rawJson['voteAverage']! as num).toDouble()
          : null,
      mediaInfoStatus: mediaInfoStatus,
    );
  }

  /// Positive numeric TMDB identifier (`tmdbId`).
  final int tmdbId;

  /// Raw lowercase media type string (`movie` or `tv`).
  final String mediaType;

  /// Optional display title (`title` or `name`).
  final String? title;

  /// Optional TMDB relative poster path (`posterPath`).
  final String? posterPath;

  /// Optional TMDB relative backdrop path (`backdropPath`).
  final String? backdropPath;

  /// Optional movie release date (`releaseDate`).
  final String? releaseDate;

  /// Optional TV first-air date (`firstAirDate`).
  final String? firstAirDate;

  /// Optional TMDB vote average (`voteAverage`).
  final double? voteAverage;

  /// Optional Seerr `mediaInfo.status` code.
  final int? mediaInfoStatus;

  static String? _readOptionalString(Object? rawValue) {
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    return null;
  }
}
