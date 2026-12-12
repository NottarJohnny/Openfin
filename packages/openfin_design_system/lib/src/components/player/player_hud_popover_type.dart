/// Identifies which anchored popover menu is currently open from the video
/// player's bottom-right control cluster.
enum PlayerHudPopoverType {
  /// Stream quality / delivery mode popover (`Auto (Direct Play)` / `Auto (HLS)`).
  quality,

  /// Audio track selector popover.
  audio,

  /// Subtitle track selector popover (`Off` + embedded/external tracks).
  subtitles,

  /// More (`⋮`) popover exposing Aspect Ratio / Video Fit and Playback Speed.
  more,
}
