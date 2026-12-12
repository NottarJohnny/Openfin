/// Formats playback [Duration] values for the video player timeline scrubber
/// (`MM:SS` under 1 hour, `H:MM:SS` at or above 1 hour) and remaining time
/// (`-MM:SS` / `-H:MM:SS`).
abstract final class PlayerTimeFormatter {
  /// Formats an elapsed [duration] as `MM:SS` or `H:MM:SS`.
  static String formatDuration(Duration duration) {
    final Duration clamped = duration.isNegative ? Duration.zero : duration;
    final int hours = clamped.inHours;
    final int minutes = clamped.inMinutes.remainder(60);
    final int seconds = clamped.inSeconds.remainder(60);
    final String paddedSeconds = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final String paddedMinutes = minutes.toString().padLeft(2, '0');
      return '$hours:$paddedMinutes:$paddedSeconds';
    }
    final String paddedMinutes = minutes.toString().padLeft(2, '0');
    return '$paddedMinutes:$paddedSeconds';
  }

  /// Formats the remaining playback duration between [position] and [duration]
  /// with a leading `-` sign (for example `-14:22`).
  static String formatRemaining({
    required Duration position,
    required Duration duration,
  }) {
    final Duration remaining = duration - position;
    if (remaining <= Duration.zero) {
      return '-00:00';
    }
    return '-${formatDuration(remaining)}';
  }
}
