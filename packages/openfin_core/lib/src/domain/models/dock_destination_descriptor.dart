import 'package:meta/meta.dart';

/// Pure-Dart, serializable Floating Glass Dock destination metadata attached to
/// a Level-1 `OpenfinModuleDescriptor`.
///
/// Decoupled from Flutter `IconData` via [iconKey] so `openfin_core` stays 100%
/// pure Dart while app shells map [iconKey] to platform-appropriate icons.
@immutable
final class DockDestinationDescriptor {
  /// Creates a [DockDestinationDescriptor].
  const DockDestinationDescriptor({
    required this.iconKey,
    required this.labelKey,
    required this.displayOrder,
  });

  /// Symbolic icon identifier resolved by the host app shell (for example,
  /// `catalogue`, `movies`, `series`, `settings`).
  final String iconKey;

  /// Localization key for the dock destination's visible label.
  final String labelKey;

  /// Canonical ascending display order in the Floating Glass Dock (lower values
  /// appear further left).
  final int displayOrder;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is DockDestinationDescriptor &&
        other.iconKey == iconKey &&
        other.labelKey == labelKey &&
        other.displayOrder == displayOrder;
  }

  @override
  int get hashCode => Object.hash(iconKey, labelKey, displayOrder);

  @override
  String toString() {
    return 'DockDestinationDescriptor('
        'iconKey: $iconKey, '
        'labelKey: $labelKey, '
        'displayOrder: $displayOrder'
        ')';
  }
}
