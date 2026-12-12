/// Lifecycle state of the ambient background trailer header.
enum AmbientTrailerPlaybackStatus {
  /// No ambient playback is active (autoplay disabled, no trailer, or Reduced
  /// Motion active). Static `16:9` backdrop is displayed.
  idle,

  /// Waiting for the settle delay (`900 ms`) after opening or switching items
  /// before resolving the trailer stream.
  settling,

  /// Resolving direct stream URL(s) and opening the video engine while keeping
  /// the static backdrop visible until playback starts.
  resolving,

  /// Ambient video is actively playing in a loop and crossfaded over the
  /// static backdrop.
  playing,

  /// Ambient playback is paused (for example scrolled out of viewport, Dock tab
  /// switched, app backgrounded, or fullscreen playback active).
  paused,

  /// Stream resolution or playback failed; controller silently reverts to the
  /// static `16:9` backdrop with zero error UI.
  failed,
}
