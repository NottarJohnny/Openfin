import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single media entry returned by Seerr discovery,
/// trending, or search endpoints.
@immutable
final class SeerrCatalogueItemDto {
  /// Creates a [SeerrCatalogueItemDto].
  const SeerrCatalogueItemDto({
    required this.id,
    this.mediaType,
    this.title,
    this.name,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.voteAverage,
    this.voteCount,
    this.releaseDate,
    this.firstAirDate,
    this.genreIds = const <int>[],
    this.originalLanguage,
    this.mediaInfoStatus,
  });

  /// Parses a single JSON object into a [SeerrCatalogueItemDto].
  ///
  /// Throws a [FormatException] when [rawJson] is not a JSON map or lacks a
  /// valid numeric `id`.
  factory SeerrCatalogueItemDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Expected a JSON object for Seerr catalogue item.',
      );
    }

    final Object? rawId = rawJson['id'];
    if (rawId is! int) {
      throw const FormatException(
        'Seerr catalogue item is missing an integer id field.',
      );
    }

    final List<int> parsedGenreIds = <int>[];
    final Object? rawGenres = rawJson['genreIds'];
    if (rawGenres is List<Object?>) {
      for (final Object? entry in rawGenres) {
        if (entry is int) {
          parsedGenreIds.add(entry);
        }
      }
    }

    int? parsedMediaInfoStatus;
    final Object? rawMediaInfo = rawJson['mediaInfo'];
    if (rawMediaInfo is Map<Object?, Object?>) {
      final Object? rawStatus = rawMediaInfo['status'];
      if (rawStatus is int) {
        parsedMediaInfoStatus = rawStatus;
      }
    }

    return SeerrCatalogueItemDto(
      id: rawId,
      mediaType: _readString(rawJson['mediaType']),
      title: _readString(rawJson['title']),
      name: _readString(rawJson['name']),
      overview: _readString(rawJson['overview']),
      posterPath: _readString(rawJson['posterPath']),
      backdropPath: _readString(rawJson['backdropPath']),
      voteAverage: _readDouble(rawJson['voteAverage']),
      voteCount: _readInt(rawJson['voteCount']),
      releaseDate: _readString(rawJson['releaseDate']),
      firstAirDate: _readString(rawJson['firstAirDate']),
      genreIds: List<int>.unmodifiable(parsedGenreIds),
      originalLanguage: _readString(rawJson['originalLanguage']),
      mediaInfoStatus: parsedMediaInfoStatus,
    );
  }

  /// Numeric TMDB identifier.
  final int id;

  /// Optional media type tag (`movie`, `tv`, `person`).
  final String? mediaType;

  /// Movie title field.
  final String? title;

  /// TV series title field.
  final String? name;

  /// Optional synopsis text.
  final String? overview;

  /// Optional TMDB relative poster path or full HTTPS URL.
  final String? posterPath;

  /// Optional TMDB relative backdrop path or full HTTPS URL.
  final String? backdropPath;

  /// Optional TMDB average user score (`0.0`–`10.0`).
  final double? voteAverage;

  /// Optional TMDB rating vote count.
  final int? voteCount;

  /// Optional movie release date string (`YYYY-MM-DD`).
  final String? releaseDate;

  /// Optional TV first-air date string (`YYYY-MM-DD`).
  final String? firstAirDate;

  /// Numeric TMDB genre identifiers associated with this item.
  final List<int> genreIds;

  /// Optional ISO 639-1 original language code.
  final String? originalLanguage;

  /// Optional Seerr `mediaInfo.status` integer code (`1`–`5`).
  final int? mediaInfoStatus;

  static String? _readString(Object? value) {
    if (value is String) {
      final String trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return null;
  }

  static double? _readDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return null;
  }

  static int? _readInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return null;
  }
}
