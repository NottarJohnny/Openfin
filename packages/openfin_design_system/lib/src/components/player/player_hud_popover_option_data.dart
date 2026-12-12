import 'package:material_ui/material_ui.dart';

/// Pure-UI immutable option row descriptor rendered inside
/// `PlayerAnchoredPopoverMenuWidget`.
@immutable
final class PlayerHudPopoverOptionData {
  /// Creates a [PlayerHudPopoverOptionData].
  const PlayerHudPopoverOptionData({
    required this.id,
    required this.label,
    required this.isSelected,
    this.subtitle,
    this.sectionHeader,
    this.onSelected,
  });

  /// Stable option identifier used for selection and testing.
  final String id;

  /// Primary localized display label for this option.
  final String label;

  /// Whether this option is currently active.
  final bool isSelected;

  /// Optional secondary metadata label (for example codec, channels, or
  /// Default/Forced/External badges).
  final String? subtitle;

  /// Optional section heading rendered directly above this row (used in the
  /// `More` popover to separate Aspect Ratio and Playback Speed groups).
  final String? sectionHeader;

  /// Callback invoked when the user taps this option (`null` for read-only
  /// informational rows such as `Auto (Direct Play)` in `#24`).
  final VoidCallback? onSelected;
}
