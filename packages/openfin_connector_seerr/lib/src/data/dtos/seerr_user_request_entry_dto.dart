import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single `MediaRequest` row returned by Seerr's
/// user-scoped `GET api/v1/user/{userId}/requests` endpoint.
@immutable
final class SeerrUserRequestEntryDto {
  /// Creates a [SeerrUserRequestEntryDto].
  const SeerrUserRequestEntryDto({
    required this.requestId,
    required this.tmdbId,
    required this.mediaType,
    this.requestStatus,
    this.mediaStatus,
    this.title,
    this.posterPath,
    this.backdropPath,
  });

  /// Attempts to parse a single `MediaRequest` JSON object, returning `null`
  /// when the nested `media` object lacks a valid positive `tmdbId` or
  /// `mediaType`.
  static SeerrUserRequestEntryDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawMedia = rawJson['media'];
    if (rawMedia is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawTmdbId = rawMedia['tmdbId'];
    if (rawTmdbId is! num || rawTmdbId.toInt() <= 0) {
      return null;
    }

    final String? mediaType = _readOptionalString(
      rawJson['type'] ?? rawMedia['mediaType'],
    );
    if (mediaType == null) {
      return null;
    }

    final int requestId = rawJson['id'] is num
        ? (rawJson['id']! as num).toInt()
        : 0;
    final int? requestStatus = rawJson['status'] is num
        ? (rawJson['status']! as num).toInt()
        : null;
    final int? mediaStatus = rawMedia['status'] is num
        ? (rawMedia['status']! as num).toInt()
        : null;

    return SeerrUserRequestEntryDto(
      requestId: requestId,
      tmdbId: rawTmdbId.toInt(),
      mediaType: mediaType.toLowerCase(),
      requestStatus: requestStatus,
      mediaStatus: mediaStatus,
      title: _readOptionalString(rawMedia['title'] ?? rawMedia['name']),
      posterPath: _readOptionalString(rawMedia['posterPath']),
      backdropPath: _readOptionalString(rawMedia['backdropPath']),
    );
  }

  /// Numeric Seerr request identifier (`id`).
  final int requestId;

  /// Positive numeric TMDB identifier from nested `media.tmdbId`.
  final int tmdbId;

  /// Lowercase media type (`movie` or `tv`).
  final String mediaType;

  /// Seerr `MediaRequest.status` integer (`1` = pending, `2` = approved).
  final int? requestStatus;

  /// Seerr nested `media.status` integer (`2`..`5`).
  final int? mediaStatus;

  /// Optional title if present on `media` (often omitted by Seerr).
  final String? title;

  /// Optional relative TMDB poster path if present on `media`.
  final String? posterPath;

  /// Optional relative TMDB backdrop path if present on `media`.
  final String? backdropPath;

  static String? _readOptionalString(Object? rawValue) {
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    return null;
  }
}
