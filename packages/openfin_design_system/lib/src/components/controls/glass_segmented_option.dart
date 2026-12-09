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
  });

  /// Strongly typed value associated with this segment.
  final T value;

  /// Localized visible label displayed on this segment.
  final String label;

  /// Optional leading icon accompanying [label].
  final IconData? icon;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GlassSegmentedOption<T> &&
        other.value == value &&
        other.label == label &&
        other.icon == icon;
  }

  @override
  int get hashCode => Object.hash(value, label, icon);
}
