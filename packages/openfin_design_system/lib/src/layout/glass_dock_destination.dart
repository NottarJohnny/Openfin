import 'package:material_ui/material_ui.dart';

/// Generic, immutable destination descriptor rendered inside
/// `FloatingGlassDockWidget`.
///
/// Designed to stay decoupled from `openfin_core` so either static showcase
/// tabs or future runtime `ModuleRegistry` destinations can drive the dock
/// without refactoring.
@immutable
final class GlassDockDestination {
  /// Creates a [GlassDockDestination].
  const GlassDockDestination({
    required this.id,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.semanticsLabel,
  });

  /// Stable destination identifier (for example, `catalogue`, `movies`,
  /// `series`, or `settings`).
  final String id;

  /// Icon displayed when this destination is inactive.
  final IconData icon;

  /// Icon displayed when this destination is active.
  final IconData selectedIcon;

  /// Localized label smoothly expanded beside [selectedIcon] ONLY when this
  /// destination is active.
  final String label;

  /// Optional explicit accessibility label; defaults to [label] when omitted.
  final String? semanticsLabel;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GlassDockDestination &&
        other.id == id &&
        other.icon == icon &&
        other.selectedIcon == selectedIcon &&
        other.label == label &&
        other.semanticsLabel == semanticsLabel;
  }

  @override
  int get hashCode =>
      Object.hash(id, icon, selectedIcon, label, semanticsLabel);
}
