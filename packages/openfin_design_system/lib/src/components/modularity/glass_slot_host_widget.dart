import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import 'glass_slot_entry.dart';
import 'module_error_boundary_widget.dart';

/// Domain-agnostic host widget rendering an extensible list of
/// [GlassSlotEntry] sections in ascending `priority` order, isolating every
/// entry inside its own [ModuleErrorBoundaryWidget].
///
/// When [entries] is empty, renders [emptyState] if provided or
/// `SizedBox.shrink()` otherwise.
final class GlassSlotHostWidget extends StatelessWidget {
  /// Creates a [GlassSlotHostWidget].
  const GlassSlotHostWidget({
    required this.slotId,
    required this.entries,
    required this.errorFallbackTitle,
    required this.errorFallbackMessage,
    required this.errorRetryLabel,
    this.emptyState,
    this.spacing = OpenfinSpacing.medium,
    this.onEntryError,
    super.key,
  });

  /// Machine-readable slot identifier (used for widget keys and diagnostics).
  final String slotId;

  /// Active entries to render inside this slot.
  final List<GlassSlotEntry> entries;

  /// Optional widget rendered when [entries] is empty.
  final Widget? emptyState;

  /// Vertical spacing inserted between consecutive slot entries.
  final double spacing;

  /// Localized error boundary heading for any failing slot entry.
  final String errorFallbackTitle;

  /// Localized error boundary body copy for any failing slot entry.
  final String errorFallbackMessage;

  /// Localized Retry button label for any failing slot entry.
  final String errorRetryLabel;

  /// Optional error observer forwarded to each entry's
  /// [ModuleErrorBoundaryWidget].
  final void Function(String moduleId, Object error, StackTrace stackTrace)?
  onEntryError;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return emptyState ?? const SizedBox.shrink();
    }

    // Sort defensively by ascending priority with deterministic id tie-breaking
    // so callers cannot accidentally render out-of-order sections.
    final List<GlassSlotEntry> sortedEntries = List<GlassSlotEntry>.of(entries)
      ..sort((GlassSlotEntry firstEntry, GlassSlotEntry secondEntry) {
        final int priorityComparison = firstEntry.priority.compareTo(
          secondEntry.priority,
        );
        if (priorityComparison != 0) {
          return priorityComparison;
        }
        return firstEntry.id.compareTo(secondEntry.id);
      });

    return Column(
      key: ValueKey<String>('glass_slot_host_$slotId'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int index = 0; index < sortedEntries.length; index++) ...<Widget>[
          if (index > 0) SizedBox(height: spacing),
          ModuleErrorBoundaryWidget(
            key: ValueKey<String>('slot_entry_${sortedEntries[index].id}'),
            moduleId: sortedEntries[index].id,
            moduleName: sortedEntries[index].title,
            fallbackTitle: errorFallbackTitle,
            fallbackMessage: errorFallbackMessage,
            retryLabel: errorRetryLabel,
            onError: onEntryError,
            builder: sortedEntries[index].builder,
          ),
        ],
      ],
    );
  }
}
