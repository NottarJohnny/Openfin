import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';
import 'player_hud_gesture_indicator_data.dart';

/// Vertical Liquid Glass level bar with a brightness or volume icon rendered
/// underneath, positioned on the left (brightness) or right (volume) with a
/// medium horizontal margin from the screen edge so it avoids curved edges,
/// camera cutouts, and OS back-gesture zones.
final class PlayerGestureLevelIndicatorWidget extends StatelessWidget {
  /// Creates a [PlayerGestureLevelIndicatorWidget].
  const PlayerGestureLevelIndicatorWidget({required this.data, super.key});

  /// Medium horizontal margin (`24dp`) keeping the indicator clear of curved
  /// edges and system gesture zones.
  static const double horizontalEdgeMargin = OpenfinSpacing.extraLarge;

  /// Vertical height of the level track (`132dp`).
  static const double _barTrackHeight = 132.0;

  /// Width of the inner level fill track (`8dp`).
  static const double _barTrackWidth = 8.0;

  /// Opacity of the unfilled background portion of the vertical track.
  static const double _unfilledTrackAlpha = 0.24;

  /// Immutable gesture payload specifying brightness vs volume and fill level.
  final PlayerHudGestureIndicatorData data;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final double clampedLevel = data.normalizedLevel.clamp(0.0, 1.0);
    final IconData iconData = _resolveIcon(
      isBrightness: data.isBrightness,
      level: clampedLevel,
    );

    return Align(
      alignment: data.isBrightness
          ? Alignment.centerLeft
          : Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: horizontalEdgeMargin),
        child: Semantics(
          label: data.semanticsLabel,
          value: '${(clampedLevel * 100).round()}%',
          child: GlassSurfaceWidget(
            level: GlassSurfaceLevel.elevated,
            borderRadius: OpenfinRadius.pill,
            padding: const EdgeInsets.symmetric(
              horizontal: OpenfinSpacing.small,
              vertical: OpenfinSpacing.medium,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: _barTrackWidth,
                  height: _barTrackHeight,
                  child: ClipRRect(
                    borderRadius: OpenfinRadius.pill,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colorScheme.onSurface.withValues(
                          alpha: _unfilledTrackAlpha,
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: clampedLevel,
                          widthFactor: 1.0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: OpenfinRadius.pill,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: OpenfinSpacing.small),
                Icon(
                  iconData,
                  size: OpenfinSpacing.standardIconSize,
                  color: colorScheme.onSurface,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static IconData _resolveIcon({
    required bool isBrightness,
    required double level,
  }) {
    if (isBrightness) {
      if (level <= 0.33) {
        return Icons.brightness_low_rounded;
      }
      if (level <= 0.66) {
        return Icons.brightness_medium_rounded;
      }
      return Icons.brightness_high_rounded;
    }
    if (level <= 0.01) {
      return Icons.volume_off_rounded;
    }
    if (level <= 0.5) {
      return Icons.volume_down_rounded;
    }
    return Icons.volume_up_rounded;
  }
}
