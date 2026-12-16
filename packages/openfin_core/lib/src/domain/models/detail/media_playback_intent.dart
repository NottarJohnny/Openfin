import 'package:meta/meta.dart';

/// Typed playback handoff intent emitted when the user activates Watch, Resume,
/// or Restart on a Jellyfin movie, series, or episode.
///
/// Decouples Media Detail UI actions from the downstream video player package
/// (`openfin_player`, tracked in #24) so the composition root can either show
/// localized placeholder feedback or launch the active player adapter.
@immutable
final class MediaPlaybackIntent {
  /// Creates an immutable [MediaPlaybackIntent].
  const MediaPlaybackIntent({
    required this.itemId,
    required this.title,
    required this.isSeries,
    this.episodeId,
    this.seasonNumber,
    this.episodeNumber,
    this.resumePositionTicks = 0,
    this.restartFromBeginning = false,
    this.mediaSourceId,
    this.backdropUrl,
  });

  /// Primary Jellyfin item identifier (movie ID or series ID).
  final String itemId;

  /// Human-readable display title of the movie, series, or episode being played.
  final String title;

  /// Whether this playback intent originates from a TV series / episode.
  final bool isSeries;

  /// Optional specific Jellyfin episode identifier when playing a TV episode.
  final String? episodeId;

  /// Optional season number associated with [episodeId].
  final int? seasonNumber;

  /// Optional episode number associated with [episodeId].
  final int? episodeNumber;

  /// Resume position in Jellyfin ticks (`10,000,000` ticks = 1 second).
  ///
  /// Ignored when [restartFromBeginning] is `true`.
  final int resumePositionTicks;

  /// Whether playback should start from `0` even if a resume position exists.
  final bool restartFromBeginning;

  /// Optional physical Jellyfin `MediaSource` identifier pre-selected by the
  /// user on the Media Detail screen before launching playback.
  final String? mediaSourceId;

  /// Optional pre-resolved HTTPS horizontal backdrop URL already displayed by
  /// the calling surface (for example Media Detail), allowing the player
  /// launch overlay to reuse Flutter's warm image cache immediately.
  final String? backdropUrl;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MediaPlaybackIntent &&
        other.itemId == itemId &&
        other.title == title &&
        other.isSeries == isSeries &&
        other.episodeId == episodeId &&
        other.seasonNumber == seasonNumber &&
        other.episodeNumber == episodeNumber &&
        other.resumePositionTicks == resumePositionTicks &&
        other.restartFromBeginning == restartFromBeginning &&
        other.mediaSourceId == mediaSourceId &&
        other.backdropUrl == backdropUrl;
  }

  @override
  int get hashCode => Object.hash(
    itemId,
    title,
    isSeries,
    episodeId,
    seasonNumber,
    episodeNumber,
    resumePositionTicks,
    restartFromBeginning,
    mediaSourceId,
    backdropUrl,
  );

  @override
  String toString() {
    return 'MediaPlaybackIntent('
        'itemId: $itemId, '
        'title: $title, '
        'isSeries: $isSeries, '
        'episodeId: $episodeId, '
        'seasonNumber: $seasonNumber, '
        'episodeNumber: $episodeNumber, '
        'resumePositionTicks: $resumePositionTicks, '
        'restartFromBeginning: $restartFromBeginning, '
        'mediaSourceId: $mediaSourceId, '
        'backdropUrl: $backdropUrl'
        ')';
  }
}
