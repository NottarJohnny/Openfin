/// Semantic `EventName` values reported to Jellyfin's
/// `POST Sessions/Playing/Progress` endpoint.
enum JellyfinPlaybackProgressEvent {
  /// Periodic throttled playback heartbeat (every 30 seconds).
  timeUpdate('timeupdate'),

  /// Immediate notification sent when playback is paused.
  pause('pause'),

  /// Immediate notification sent when playback resumes from pause.
  unpause('unpause'),

  /// Immediate notification sent when the user seeks or skips a segment.
  seek('timeupdate'),

  /// Immediate notification sent when the active audio track changes.
  audioTrackChange('audiotrackchange'),

  /// Immediate notification sent when the active subtitle track changes.
  subtitleTrackChange('subtitletrackchange');

  /// Creates a [JellyfinPlaybackProgressEvent] paired with its Jellyfin wire
  /// value ([apiValue]).
  const JellyfinPlaybackProgressEvent(this.apiValue);

  /// Exact `EventName` string accepted by Jellyfin `Sessions/Playing/Progress`.
  final String apiValue;
}
