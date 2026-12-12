import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_status_tone.dart';

/// Pure-UI descriptor for a single selectable action rendered inside
/// `GlassPopoverMenuTileWidget` and `GlassPopoverMenuSurfaceWidget`.
@immutable
final class GlassPopoverMenuItemData {
  /// Creates an immutable [GlassPopoverMenuItemData].
  const GlassPopoverMenuItemData({
    required this.id,
    required this.label,
    this.icon,
    this.subtitle,
    this.sectionHeader,
    this.isSelected = false,
    this.isLoading = false,
    this.isEnabled = true,
    this.tone,
    this.onSelected,
  });

  /// Stable identifier used for widget keys and deterministic testing.
  final String id;

  /// Localized primary label displayed on the menu row.
  final String label;

  /// Optional leading icon displayed before [label].
  final IconData? icon;

  /// Optional secondary metadata line rendered below [label].
  final String? subtitle;

  /// Optional section header rendered immediately above this row.
  final String? sectionHeader;

  /// Highlights the row with the primary accent and trailing checkmark when
  /// `true`.
  final bool isSelected;

  /// Renders a compact inline spinner and blocks taps while `true`.
  final bool isLoading;

  /// Whether this row can currently be activated.
  final bool isEnabled;

  /// Optional semantic status tone tinting the leading icon and label.
  final GlassStatusTone? tone;

  /// Callback invoked when the user activates this menu row, or `null` when
  /// non-interactive.
  final VoidCallback? onSelected;
}
