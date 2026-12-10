import 'package:material_ui/material_ui.dart';

/// Immutable option descriptor displayed inside
/// `GlassSegmentedControlWidget<T>`.
@immutable
final class GlassSegmentedOption<T> {
  /// Creates a [GlassSegmentedOption].
  const GlassSegmentedOption({
    required this.value,
    required this.label,
    this.icon,
    this.selectedIcon,
    this.itemKey,
  });

  /// Strongly typed value associated with this segment.
  final T value;

  /// Localized visible label displayed on this segment.
  final String label;

  /// Optional leading icon accompanying [label] when inactive (and when active
  /// if [selectedIcon] is omitted).
  final IconData? icon;

  /// Optional active icon displayed when this segment is selected.
  ///
  /// Falls back to [icon] when omitted.
  final IconData? selectedIcon;

  /// Optional stable key attached to the interactive segment widget.
  ///
  /// Useful for deterministic widget testing and identity preservation when
  /// inactive segment labels are collapsed to icon-only pills.
  final Key? itemKey;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GlassSegmentedOption<T> &&
        other.value == value &&
        other.label == label &&
        other.icon == icon &&
        other.selectedIcon == selectedIcon &&
        other.itemKey == itemKey;
  }

  @override
  int get hashCode => Object.hash(value, label, icon, selectedIcon, itemKey);
}
