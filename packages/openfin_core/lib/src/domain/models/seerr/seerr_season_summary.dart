import 'package:meta/meta.dart';

import 'seerr_media_availability_status.dart';

/// Immutable summary of a TV series season returned inside Seerr's TV detail
/// payload, enriched with per-season Seerr availability status.
@immutable
final class SeerrSeasonSummary {
  /// Creates an immutable [SeerrSeasonSummary].
  const SeerrSeasonSummary({
    required this.seasonNumber,
    required this.name,
    this.episodeCount = 0,
    this.airDate,
    this.availabilityStatus = SeerrMediaAvailabilityStatus.unknown,
  });

  /// Numeric season number (`0` denotes `Specials`).
  final int seasonNumber;

  /// Display name reported by Seerr/TMDB (for example `Season 1`, `Specials`).
  final String name;

  /// Total episode count reported for this season.
  final int episodeCount;

  /// Optional ISO premiere date (`YYYY-MM-DD`).
  final String? airDate;

  /// Seerr request/library availability status for this season.
  final SeerrMediaAvailabilityStatus availabilityStatus;

  /// Returns `true` when this season represents Specials (`seasonNumber == 0`).
  bool get isSpecials => seasonNumber == 0;

  /// Returns `true` when this season has not yet been requested or fulfilled
  /// in Seerr.
  bool get isUnrequested =>
      availabilityStatus == SeerrMediaAvailabilityStatus.unknown;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrSeasonSummary &&
        other.seasonNumber == seasonNumber &&
        other.name == name &&
        other.episodeCount == episodeCount &&
        other.airDate == airDate &&
        other.availabilityStatus == availabilityStatus;
  }

  @override
  int get hashCode => Object.hash(
    seasonNumber,
    name,
    episodeCount,
    airDate,
    availabilityStatus,
  );

  @override
  String toString() {
    return 'SeerrSeasonSummary('
        'seasonNumber: $seasonNumber, '
        'name: $name, '
        'episodeCount: $episodeCount, '
        'availabilityStatus: $availabilityStatus'
        ')';
  }
}
