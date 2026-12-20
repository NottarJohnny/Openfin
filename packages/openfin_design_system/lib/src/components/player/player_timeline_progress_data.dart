import 'package:material_ui/material_ui.dart';

/// Immutable timeline scrubber snapshot pushed through a
/// `ValueListenable<PlayerTimelineProgressData>` to update
/// `PlayerTimelineScrubberWidget` independently of full video player page
/// rebuilds.
///
/// Decouples high-frequency playback position and buffer ticks from parent
/// Riverpod state so steady playback causes zero full-HUD or full-page
/// rebuilds.
@immutable
final class PlayerTimelineProgressData {
  /// Creates an immutable [PlayerTimelineProgressData].
  const PlayerTimelineProgressData({
    required this.progressFraction,
    required this.bufferedFraction,
    required this.elapsedLabel,
    required this.remainingLabel,
  });

  /// Zeroed initial timeline snapshot displayed before playback metrics arrive.
  static const PlayerTimelineProgressData zero = PlayerTimelineProgressData(
    progressFraction: 0.0,
    bufferedFraction: 0.0,
    elapsedLabel: '00:00',
    remainingLabel: '-00:00',
  );

  /// Normalized playback position (`0.0`–`1.0`).
  final double progressFraction;

  /// Normalized buffered range (`0.0`–`1.0`).
  final double bufferedFraction;

  /// Formatted elapsed timestamp (for example `12:34` or `1:02:15`).
  final String elapsedLabel;

  /// Formatted remaining timestamp (for example `-45:12`).
  final String remainingLabel;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PlayerTimelineProgressData &&
        other.progressFraction == progressFraction &&
        other.bufferedFraction == bufferedFraction &&
        other.elapsedLabel == elapsedLabel &&
        other.remainingLabel == remainingLabel;
  }

  @override
  int get hashCode => Object.hash(
    progressFraction,
    bufferedFraction,
    elapsedLabel,
    remainingLabel,
  );
}
