import 'package:material_ui/material_ui.dart';

/// Immutable UI entry rendered inside `GlassSlotHostWidget`.
///
/// Decoupled from `openfin_core` so `openfin_design_system` remains a pure UI
/// package while feature shells map active `OpenfinSectionDescriptor`s into
/// [GlassSlotEntry] instances.
@immutable
final class GlassSlotEntry {
  /// Creates a [GlassSlotEntry].
  const GlassSlotEntry({
    required this.id,
    required this.title,
    required this.priority,
    required this.builder,
  });

  /// Stable unique identifier of this slot entry.
  final String id;

  /// Localized display title passed to `ModuleErrorBoundaryWidget` if this
  /// entry throws during build.
  final String title;

  /// Ascending display priority inside the host slot (lower values render
  /// first).
  final int priority;

  /// Builder producing the section widget subtree.
  final WidgetBuilder builder;
}
