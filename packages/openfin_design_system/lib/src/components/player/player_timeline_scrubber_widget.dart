import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';

/// Interactive video player timeline scrubber displaying elapsed timestamp,
/// buffered progress track, active playback progress, and remaining timestamp.
final class PlayerTimelineScrubberWidget extends StatelessWidget {
  /// Creates a [PlayerTimelineScrubberWidget].
  const PlayerTimelineScrubberWidget({
    required this.progressFraction,
    required this.bufferedFraction,
    required this.elapsedLabel,
    required this.remainingLabel,
    required this.onScrubStart,
    required this.onScrubUpdate,
    required this.onScrubEnd,
    super.key,
  });

  /// Scrubber track thickness (`4dp`) balancing visibility and refined chrome.
  static const double _trackHeight = 4.0;

  /// Scrubber circular thumb radius (`7dp`).
  static const double _thumbRadius = 7.0;

  /// Opacity applied to the inactive track rail behind the buffered range.
  static const double _inactiveTrackAlpha = 0.24;

  /// Primary accent halo opacity around the scrubber thumb during drag.
  static const double _thumbOverlayAlpha = 0.20;

  /// Opacity applied to the buffered track segment ahead of the playhead.
  static const double _bufferedTrackAlpha = 0.45;

  /// Normalized playback position (`0.0`–`1.0`).
  final double progressFraction;

  /// Normalized buffered range (`0.0`–`1.0`).
  final double bufferedFraction;

  /// Formatted elapsed playback timestamp (for example `12:34`).
  final String elapsedLabel;

  /// Formatted remaining playback timestamp (for example `-45:12`).
  final String remainingLabel;

  /// Invoked when the user starts dragging the scrubber thumb.
  final VoidCallback onScrubStart;

  /// Invoked continuously with the normalized target position (`0.0`–`1.0`).
  final ValueChanged<double> onScrubUpdate;

  /// Invoked when the user releases the scrubber thumb with the final position.
  final ValueChanged<double> onScrubEnd;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final double clampedProgress = progressFraction.clamp(0.0, 1.0);
    final double clampedBuffered = bufferedFraction.clamp(0.0, 1.0);

    final TextStyle? timeStyle = textTheme.labelMedium?.copyWith(
      color: colorScheme.onSurface,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      fontWeight: FontWeight.w600,
    );

    return Row(
      children: <Widget>[
        Text(elapsedLabel, style: timeStyle),
        const SizedBox(width: OpenfinSpacing.small),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: _trackHeight,
              activeTrackColor: colorScheme.primary,
              secondaryActiveTrackColor: colorScheme.onSurface.withValues(
                alpha: _bufferedTrackAlpha,
              ),
              inactiveTrackColor: colorScheme.onSurface.withValues(
                alpha: _inactiveTrackAlpha,
              ),
              thumbColor: colorScheme.primary,
              overlayColor: colorScheme.primary.withValues(
                alpha: _thumbOverlayAlpha,
              ),
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: _thumbRadius,
              ),
            ),
            child: Slider(
              value: clampedProgress,
              secondaryTrackValue: clampedBuffered,
              onChangeStart: (_) => onScrubStart(),
              onChanged: onScrubUpdate,
              onChangeEnd: onScrubEnd,
            ),
          ),
        ),
        const SizedBox(width: OpenfinSpacing.small),
        Text(remainingLabel, style: timeStyle),
      ],
    );
  }
}
