import 'package:material_ui/material_ui.dart';

/// Pure-UI immutable payload driving `PlayerFeedbackPillWidget` for transient
/// gesture feedback (accumulating double-tap seek or pinch-to-zoom fit mode).
@immutable
final class PlayerHudFeedbackPillData {
  /// Creates a [PlayerHudFeedbackPillData].
  const PlayerHudFeedbackPillData({
    required this.label,
    required this.icon,
    required this.alignment,
  });

  /// Localized feedback text (for example `-20s`, `+30s`, `Cover / Fill`).
  final String label;

  /// Leading icon illustrating the feedback action.
  final IconData icon;

  /// Alignment inside the player viewport (left/right for double-tap seek,
  /// top-center or center for pinch-to-zoom confirmation).
  final Alignment alignment;
}
