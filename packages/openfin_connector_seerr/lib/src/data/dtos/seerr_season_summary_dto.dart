import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single TV series season from Seerr's
/// `GET api/v1/tv/{id}` `seasons[]` array, optionally enriched with its
/// matched `mediaInfo.seasons[].status` integer code.
@immutable
final class SeerrSeasonSummaryDto {
  /// Creates a [SeerrSeasonSummaryDto].
  const SeerrSeasonSummaryDto({
    required this.seasonNumber,
    required this.name,
    this.episodeCount = 0,
    this.airDate,
    this.mediaInfoStatus,
  });

  /// Parses a single Seerr TV season JSON object, returning `null` when
  /// malformed or missing a numeric `seasonNumber`.
  static SeerrSeasonSummaryDto? tryFromJson(
    Object? rawJson, {
    int? mediaInfoStatus,
  }) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawSeasonNumber = rawJson['seasonNumber'];
    if (rawSeasonNumber is! num) {
      return null;
    }
    final int seasonNumber = rawSeasonNumber.toInt();

    final Object? rawName = rawJson['name'];
    final String resolvedName = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : (seasonNumber == 0 ? 'Specials' : 'Season $seasonNumber');

    final Object? rawEpisodeCount = rawJson['episodeCount'];
    final int episodeCount = rawEpisodeCount is num && rawEpisodeCount > 0
        ? rawEpisodeCount.toInt()
        : 0;

    final Object? rawAirDate = rawJson['airDate'];
    final String? airDate = rawAirDate is String && rawAirDate.trim().isNotEmpty
        ? rawAirDate.trim()
        : null;

    return SeerrSeasonSummaryDto(
      seasonNumber: seasonNumber,
      name: resolvedName,
      episodeCount: episodeCount,
      airDate: airDate,
      mediaInfoStatus: mediaInfoStatus,
    );
  }

  /// Numeric season number (`seasonNumber`; `0` denotes `Specials`).
  final int seasonNumber;

  /// Display season name (`name`).
  final String name;

  /// Total episode count (`episodeCount`).
  final int episodeCount;

  /// Optional ISO premiere date (`airDate`, `YYYY-MM-DD`).
  final String? airDate;

  /// Optional Seerr `mediaInfo.seasons[].status` integer code merged by
  /// [seasonNumber].
  final int? mediaInfoStatus;
}
