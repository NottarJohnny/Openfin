import 'package:material_ui/material_ui.dart';

/// Pure-UI immutable payload driving `PlayerGestureLevelIndicatorWidget`
/// during vertical brightness (left) or volume (right) swipe gestures.
@immutable
final class PlayerHudGestureIndicatorData {
  /// Creates a [PlayerHudGestureIndicatorData].
  const PlayerHudGestureIndicatorData({
    required this.isBrightness,
    required this.normalizedLevel,
    required this.semanticsLabel,
  });

  /// When `true`, renders the brightness indicator on the left side; when
  /// `false`, renders the volume indicator on the right side.
  final bool isBrightness;

  /// Normalized fill level (`0.0`–`1.0`).
  final double normalizedLevel;

  /// Localized accessibility label describing the active adjustment.
  final String semanticsLabel;
}
