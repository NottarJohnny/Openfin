import 'package:meta/meta.dart';

/// Immutable domain entity representing a single TV episode returned by Seerr
/// (`GET /api/v1/tv/{id}/season/{seasonNumber}`).
@immutable
final class SeerrEpisodeItem {
  /// Creates an immutable [SeerrEpisodeItem].
  const SeerrEpisodeItem({
    required this.seasonNumber,
    required this.episodeNumber,
    required this.title,
    this.overview,
    this.runtimeMinutes,
    this.airDate,
    this.stillUrl,
  });

  /// Numeric season number (`0` denotes `Specials`).
  final int seasonNumber;

  /// Numeric episode index within the season (`1`-based).
  final int episodeNumber;

  /// Episode display title.
  final String title;

  /// Optional episode plot description / overview.
  final String? overview;

  /// Optional episode runtime in minutes (frequently omitted by Seerr/TMDB).
  final int? runtimeMinutes;

  /// Optional parsed episode air date.
  final DateTime? airDate;

  /// Optional absolute HTTPS `16:9` episode still image URL.
  final String? stillUrl;

  /// Returns `true` when [airDate] is strictly in the future relative to
  /// [referenceTime] (defaults to `DateTime.now().toUtc()`).
  bool isUnreleased({DateTime? referenceTime}) {
    final DateTime? parsedAirDate = airDate;
    if (parsedAirDate == null) {
      return false;
    }
    final DateTime nowUtc = (referenceTime ?? DateTime.now()).toUtc();
    return parsedAirDate.toUtc().isAfter(nowUtc);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrEpisodeItem &&
        other.seasonNumber == seasonNumber &&
        other.episodeNumber == episodeNumber &&
        other.title == title &&
        other.overview == overview &&
        other.runtimeMinutes == runtimeMinutes &&
        other.airDate == airDate &&
        other.stillUrl == stillUrl;
  }

  @override
  int get hashCode => Object.hash(
    seasonNumber,
    episodeNumber,
    title,
    overview,
    runtimeMinutes,
    airDate,
    stillUrl,
  );

  @override
  String toString() {
    return 'SeerrEpisodeItem('
        'seasonNumber: $seasonNumber, '
        'episodeNumber: $episodeNumber, '
        'title: $title'
        ')';
  }
}
