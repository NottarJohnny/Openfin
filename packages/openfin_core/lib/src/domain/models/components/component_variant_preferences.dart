import 'package:meta/meta.dart';

/// Immutable pure-Dart value object storing user-selected UI component variant
/// identifiers keyed by component slot identifier (`slotId -> variantId`).
///
/// Only explicit user overrides are stored; slots omitted from
/// [selectedVariantsBySlot] resolve to their registered default variant in
/// `ComponentRegistry`.
@immutable
final class ComponentVariantPreferences {
  /// Creates an immutable [ComponentVariantPreferences] from
  /// [selectedVariantsBySlot].
  ComponentVariantPreferences({
    required Map<String, String> selectedVariantsBySlot,
  }) : selectedVariantsBySlot = Map<String, String>.unmodifiable(
         selectedVariantsBySlot,
       );

  /// Empty preferences instance with zero custom overrides (every slot uses its
  /// registered default variant).
  const ComponentVariantPreferences._empty()
    : selectedVariantsBySlot = const <String, String>{};

  /// Canonical empty preferences constant.
  static const ComponentVariantPreferences empty =
      ComponentVariantPreferences._empty();

  /// Unmodifiable map of persisted `slotId -> variantId` user overrides.
  final Map<String, String> selectedVariantsBySlot;

  /// Returns `true` when no custom component variant overrides are persisted.
  bool get isEmpty => selectedVariantsBySlot.isEmpty;

  /// Returns the persisted variant identifier for [slotId], or `null` when no
  /// custom override is saved for that slot.
  String? selectedVariantIdForSlot(String slotId) {
    return selectedVariantsBySlot[slotId];
  }

  /// Returns a new [ComponentVariantPreferences] with [slotId] mapped to
  /// [variantId], preserving all other slot overrides.
  ComponentVariantPreferences withSlotSelection({
    required String slotId,
    required String variantId,
  }) {
    final Map<String, String> updatedSelections = Map<String, String>.of(
      selectedVariantsBySlot,
    )..[slotId] = variantId;
    return ComponentVariantPreferences(
      selectedVariantsBySlot: updatedSelections,
    );
  }

  /// Returns a new [ComponentVariantPreferences] with any override for [slotId]
  /// removed, preserving all other slot overrides.
  ComponentVariantPreferences withoutSlotSelection(String slotId) {
    if (!selectedVariantsBySlot.containsKey(slotId)) {
      return this;
    }
    final Map<String, String> updatedSelections = Map<String, String>.of(
      selectedVariantsBySlot,
    )..remove(slotId);
    if (updatedSelections.isEmpty) {
      return empty;
    }
    return ComponentVariantPreferences(
      selectedVariantsBySlot: updatedSelections,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! ComponentVariantPreferences ||
        other.selectedVariantsBySlot.length != selectedVariantsBySlot.length) {
      return false;
    }
    for (final MapEntry<String, String> selectionEntry
        in selectedVariantsBySlot.entries) {
      if (other.selectedVariantsBySlot[selectionEntry.key] !=
          selectionEntry.value) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode {
    final List<String> sortedSlotIds = selectedVariantsBySlot.keys.toList()
      ..sort();
    return Object.hashAll(
      sortedSlotIds.map(
        (String slotId) => Object.hash(slotId, selectedVariantsBySlot[slotId]),
      ),
    );
  }

  @override
  String toString() {
    return 'ComponentVariantPreferences('
        'selectedVariantsBySlot: $selectedVariantsBySlot'
        ')';
  }
}
