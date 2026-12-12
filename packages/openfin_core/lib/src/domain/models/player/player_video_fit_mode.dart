/// Video surface aspect-ratio / scaling modes supported by Openfin's video
/// player.
enum PlayerVideoFitMode {
  /// Preserves the video's native aspect ratio inside the viewport with
  /// letterboxing/pillarboxing as needed.
  contain,

  /// Scales the video proportionally to fill the entire viewport, cropping
  /// overhanging edges (toggled by pinch-out).
  cover,

  /// Stretches the video to match the exact viewport width and height without
  /// preserving aspect ratio.
  stretch,
}
