import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single TV episode from Seerr's
/// `GET api/v1/tv/{id}/season/{seasonNumber}` `episodes[]` array.
@immutable
final class SeerrEpisodeItemDto {
  /// Creates a [SeerrEpisodeItemDto].
  const SeerrEpisodeItemDto({
    required this.seasonNumber,
    required this.episodeNumber,
    required this.name,
    this.overview,
    this.runtime,
    this.airDate,
    this.stillPath,
  });

  /// Parses a single Seerr episode JSON object, returning `null` when
  /// malformed or missing a numeric `episodeNumber`.
  static SeerrEpisodeItemDto? tryFromJson(
    Object? rawJson, {
    int? fallbackSeasonNumber,
  }) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawEpisodeNumber = rawJson['episodeNumber'];
    if (rawEpisodeNumber is! num) {
      return null;
    }
    final int episodeNumber = rawEpisodeNumber.toInt();

    final Object? rawSeasonNumber = rawJson['seasonNumber'];
    final int seasonNumber = rawSeasonNumber is num
        ? rawSeasonNumber.toInt()
        : (fallbackSeasonNumber ?? 0);

    final Object? rawName = rawJson['name'];
    final String name = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : 'Episode $episodeNumber';

    final Object? rawRuntime = rawJson['runtime'];
    final int? runtime = rawRuntime is num && rawRuntime > 0
        ? rawRuntime.toInt()
        : null;

    return SeerrEpisodeItemDto(
      seasonNumber: seasonNumber,
      episodeNumber: episodeNumber,
      name: name,
      overview: _readOptionalString(rawJson['overview']),
      runtime: runtime,
      airDate: _readOptionalString(rawJson['airDate']),
      stillPath: _readOptionalString(rawJson['stillPath']),
    );
  }

  /// Numeric season number (`seasonNumber`).
  final int seasonNumber;

  /// Numeric episode number within the season (`episodeNumber`).
  final int episodeNumber;

  /// Episode display title (`name`).
  final String name;

  /// Optional episode synopsis (`overview`).
  final String? overview;

  /// Optional episode runtime in minutes (`runtime`).
  final int? runtime;

  /// Optional ISO air date string (`airDate`, `YYYY-MM-DD`).
  final String? airDate;

  /// Optional TMDB relative still image path (`stillPath`).
  final String? stillPath;

  static String? _readOptionalString(Object? rawValue) {
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    return null;
  }
}
