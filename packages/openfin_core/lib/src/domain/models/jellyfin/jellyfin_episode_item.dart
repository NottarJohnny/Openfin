import 'package:meta/meta.dart';

import 'jellyfin_media_source_option.dart';

/// Immutable domain entity representing a single Jellyfin TV episode returned
/// by `GET Shows/{seriesId}/Episodes` or `GET Shows/NextUp`.
@immutable
final class JellyfinEpisodeItem {
  /// Creates an immutable [JellyfinEpisodeItem].
  JellyfinEpisodeItem({
    required this.id,
    required this.seriesId,
    required this.seasonNumber,
    required this.episodeNumber,
    required this.title,
    this.seasonId,
    this.overview,
    this.runtimeMinutes,
    this.premiereDate,
    this.thumbnailUrl,
    this.isPlayed = false,
    this.playbackProgressFraction,
    this.playbackPositionTicks = 0,
    Iterable<JellyfinMediaSourceOption> mediaSources =
        const <JellyfinMediaSourceOption>[],
  }) : mediaSources = List<JellyfinMediaSourceOption>.unmodifiable(
         mediaSources,
       );

  /// Unique Jellyfin episode item identifier.
  final String id;

  /// Parent Jellyfin series identifier.
  final String seriesId;

  /// Optional parent Jellyfin season identifier.
  final String? seasonId;

  /// Numeric season number (`0` denotes `Specials`).
  final int seasonNumber;

  /// Numeric episode index within the season (`1`-based).
  final int episodeNumber;

  /// Episode display title.
  final String title;

  /// Optional episode plot description / overview.
  final String? overview;

  /// Optional episode duration rounded to whole minutes.
  final int? runtimeMinutes;

  /// Optional air / premiere timestamp reported by Jellyfin.
  final DateTime? premiereDate;

  /// Optional optimized HTTPS `16:9` episode still thumbnail URL.
  final String? thumbnailUrl;

  /// Whether the authenticated user has marked this episode as watched.
  final bool isPlayed;

  /// Optional playback resume progress fraction (`0.0 < fraction < 1.0`) when
  /// partially watched and not yet marked [isPlayed].
  final double? playbackProgressFraction;

  /// Current resume position in Jellyfin ticks (`10,000,000` ticks = 1 second).
  final int playbackPositionTicks;

  /// Unmodifiable list of physical Jellyfin media sources available for this
  /// episode (used to show a pre-launch version selector when `length > 1`).
  final List<JellyfinMediaSourceOption> mediaSources;

  /// Returns `true` when this episode is partially watched.
  bool get hasResumeProgress =>
      !isPlayed &&
      playbackProgressFraction != null &&
      playbackProgressFraction! > 0.0 &&
      playbackProgressFraction! < 1.0;

  /// Returns `true` when [premiereDate] is strictly in the future relative to
  /// [referenceTime] (defaults to `DateTime.now().toUtc()`).
  bool isUnreleased({DateTime? referenceTime}) {
    final DateTime? airDate = premiereDate;
    if (airDate == null) {
      return false;
    }
    final DateTime nowUtc = (referenceTime ?? DateTime.now()).toUtc();
    return airDate.toUtc().isAfter(nowUtc);
  }

  /// Returns a copy of this episode with updated playback / watched state.
  JellyfinEpisodeItem copyWith({
    bool? isPlayed,
    double? playbackProgressFraction,
    bool clearPlaybackProgress = false,
    int? playbackPositionTicks,
  }) {
    return JellyfinEpisodeItem(
      id: id,
      seriesId: seriesId,
      seasonId: seasonId,
      seasonNumber: seasonNumber,
      episodeNumber: episodeNumber,
      title: title,
      overview: overview,
      runtimeMinutes: runtimeMinutes,
      premiereDate: premiereDate,
      thumbnailUrl: thumbnailUrl,
      isPlayed: isPlayed ?? this.isPlayed,
      playbackProgressFraction: clearPlaybackProgress
          ? null
          : (playbackProgressFraction ?? this.playbackProgressFraction),
      playbackPositionTicks:
          playbackPositionTicks ?? this.playbackPositionTicks,
      mediaSources: mediaSources,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinEpisodeItem &&
        other.id == id &&
        other.seriesId == seriesId &&
        other.seasonId == seasonId &&
        other.seasonNumber == seasonNumber &&
        other.episodeNumber == episodeNumber &&
        other.title == title &&
        other.overview == overview &&
        other.runtimeMinutes == runtimeMinutes &&
        other.premiereDate == premiereDate &&
        other.thumbnailUrl == thumbnailUrl &&
        other.isPlayed == isPlayed &&
        other.playbackProgressFraction == playbackProgressFraction &&
        other.playbackPositionTicks == playbackPositionTicks &&
        _areMediaSourceListsEqual(other.mediaSources, mediaSources);
  }

  @override
  int get hashCode => Object.hash(
    id,
    seriesId,
    seasonId,
    seasonNumber,
    episodeNumber,
    title,
    overview,
    runtimeMinutes,
    premiereDate,
    thumbnailUrl,
    isPlayed,
    playbackProgressFraction,
    playbackPositionTicks,
    Object.hashAll(mediaSources),
  );

  @override
  String toString() {
    return 'JellyfinEpisodeItem('
        'id: $id, '
        'seasonNumber: $seasonNumber, '
        'episodeNumber: $episodeNumber, '
        'title: $title, '
        'isPlayed: $isPlayed'
        ')';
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
}
