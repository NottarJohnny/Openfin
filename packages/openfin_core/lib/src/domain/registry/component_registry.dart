import 'package:meta/meta.dart';

import '../constants/feature_flag_ids.dart';
import '../models/components/component_slot_descriptor.dart';
import '../models/components/component_variant_descriptor.dart';
import '../models/components/component_variant_preferences.dart';

/// Immutable pure-Dart registry indexing all customizable UI component slots
/// (`ComponentSlotDescriptor`) and their selectable visual variants
/// (`ComponentVariantDescriptor`).
///
/// ### Architectural Invariants
/// - **Fail-Fast Composition Validation**: Duplicate slot IDs, duplicate
///   variant IDs, variants targeting unregistered slots, missing or multiple
///   default variants per slot, and feature-flag-gated default variants all
///   throw [ArgumentError] at construction time so misconfigured catalogs fail
///   fast during app bootstrap.
/// - **Guaranteed Non-Failing Resolution**: Every registered slot owns exactly
///   one unconditional default variant (`isDefault: true`,
///   `featureFlagId: null`). Runtime resolution always returns a valid
///   [ComponentVariantDescriptor] even when persisted storage contains unknown
///   identifiers or when feature flags are toggled OFF live.
/// - **Non-Destructive Fallback**: Temporary feature-flag disables resolve to
///   the default variant without mutating or clearing the user's persisted
///   [ComponentVariantPreferences], so toggling a flag back ON immediately
///   restores the user's prior choice.
@immutable
final class ComponentRegistry {
  /// Creates a validated [ComponentRegistry] from [slots] and [variants].
  ///
  /// Throws [ArgumentError] if any registration invariant is violated.
  ComponentRegistry({
    required Iterable<ComponentSlotDescriptor> slots,
    required Iterable<ComponentVariantDescriptor> variants,
  }) : _slots = _sortSlots(slots),
       _slotsById = _indexSlotsById(slots),
       _variantsBySlot = _indexVariantsBySlot(slots: slots, variants: variants),
       _defaultVariantsBySlot = _indexDefaultVariantsBySlot(
         slots: slots,
         variants: variants,
       );

  final List<ComponentSlotDescriptor> _slots;
  final Map<String, ComponentSlotDescriptor> _slotsById;
  final Map<String, List<ComponentVariantDescriptor>> _variantsBySlot;
  final Map<String, ComponentVariantDescriptor> _defaultVariantsBySlot;

  /// All registered customizable component slots sorted by ascending
  /// `displayOrder` (with stable tie-breaking on `slotId`).
  List<ComponentSlotDescriptor> get registeredSlots => _slots;

  /// Looks up a registered component slot by [slotId], or returns `null`.
  ComponentSlotDescriptor? findSlotById(String slotId) {
    return _slotsById[slotId];
  }

  /// Returns all registered variants for [slotId] sorted by ascending
  /// `displayOrder` (with stable tie-breaking on `variantId`).
  ///
  /// Returns an empty unmodifiable list when [slotId] is not registered.
  List<ComponentVariantDescriptor> variantsForSlot(String slotId) {
    return _variantsBySlot[slotId] ?? const <ComponentVariantDescriptor>[];
  }

  /// Returns the guaranteed default variant for [slotId].
  ///
  /// Throws [ArgumentError] when [slotId] is not registered in this registry.
  ComponentVariantDescriptor defaultVariantForSlot(String slotId) {
    final ComponentVariantDescriptor? defaultVariant =
        _defaultVariantsBySlot[slotId];
    if (defaultVariant == null) {
      throw ArgumentError.value(
        slotId,
        'slotId',
        'Component slot "$slotId" is not registered in ComponentRegistry.',
      );
    }
    return defaultVariant;
  }

  /// Returns the currently available variants for [slotId] filtered by
  /// [effectiveFlags].
  ///
  /// Default variants (`isDefault: true`) are always available. Non-default
  /// variants gated by a `featureFlagId` are included only when both the master
  /// customization flag (`FeatureFlagIds.settingsSectionComponentVariants`) and
  /// the variant's own flag evaluate to `true`.
  List<ComponentVariantDescriptor> resolveAvailableVariants({
    required String slotId,
    required Map<String, bool> effectiveFlags,
  }) {
    final List<ComponentVariantDescriptor>? slotVariants =
        _variantsBySlot[slotId];
    if (slotVariants == null || slotVariants.isEmpty) {
      return const <ComponentVariantDescriptor>[];
    }

    final bool isCustomizationEnabled =
        effectiveFlags[FeatureFlagIds.settingsSectionComponentVariants] ?? true;

    final List<ComponentVariantDescriptor> availableVariants = slotVariants
        .where((ComponentVariantDescriptor variant) {
          if (variant.isDefault) {
            return true;
          }
          if (!isCustomizationEnabled) {
            return false;
          }
          final String? variantFlagId = variant.featureFlagId;
          if (variantFlagId == null) {
            return true;
          }
          return effectiveFlags[variantFlagId] ?? false;
        })
        .toList(growable: false);

    return List<ComponentVariantDescriptor>.unmodifiable(availableVariants);
  }

  /// Resolves the active [ComponentVariantDescriptor] for [slotId] given
  /// persisted [preferences] and live [effectiveFlags].
  ///
  /// ### Fallback Precedence
  /// 1. If `FeatureFlagIds.settingsSectionComponentVariants` is explicitly
  ///    `false`, immediately returns the slot's default variant while leaving
  ///    [preferences] untouched.
  /// 2. If [preferences] has no selection for [slotId], returns the default
  ///    variant.
  /// 3. If the persisted variant ID is unknown or belongs to a different slot,
  ///    silently falls back to the default variant (zero crash or error).
  /// 4. If the persisted variant declares a `featureFlagId` whose effective
  ///    value is `false`, silently falls back to the default variant without
  ///    erasing the persisted selection.
  /// 5. Otherwise returns the matched persisted variant.
  ///
  /// Throws [ArgumentError] if [slotId] itself is not registered.
  ComponentVariantDescriptor resolveActiveVariant({
    required String slotId,
    required ComponentVariantPreferences preferences,
    required Map<String, bool> effectiveFlags,
  }) {
    final ComponentVariantDescriptor defaultVariant = defaultVariantForSlot(
      slotId,
    );

    // Master customization flag OFF forces every slot back to its safe default
    // without erasing saved preferences so re-enabling restores user choices.
    final bool isCustomizationEnabled =
        effectiveFlags[FeatureFlagIds.settingsSectionComponentVariants] ?? true;
    if (!isCustomizationEnabled) {
      return defaultVariant;
    }

    final String? persistedVariantId = preferences.selectedVariantIdForSlot(
      slotId,
    );
    if (persistedVariantId == null) {
      return defaultVariant;
    }

    final List<ComponentVariantDescriptor> slotVariants =
        _variantsBySlot[slotId] ?? const <ComponentVariantDescriptor>[];
    ComponentVariantDescriptor? matchedVariant;
    for (final ComponentVariantDescriptor candidateVariant in slotVariants) {
      if (candidateVariant.variantId == persistedVariantId) {
        matchedVariant = candidateVariant;
        break;
      }
    }

    if (matchedVariant == null) {
      return defaultVariant;
    }

    final String? variantFlagId = matchedVariant.featureFlagId;
    if (variantFlagId != null && !(effectiveFlags[variantFlagId] ?? false)) {
      return defaultVariant;
    }

    return matchedVariant;
  }

  static List<ComponentSlotDescriptor> _sortSlots(
    Iterable<ComponentSlotDescriptor> slots,
  ) {
    final List<ComponentSlotDescriptor> sortedSlots =
        slots.toList(growable: false)..sort((
          ComponentSlotDescriptor firstSlot,
          ComponentSlotDescriptor secondSlot,
        ) {
          final int orderComparison = firstSlot.displayOrder.compareTo(
            secondSlot.displayOrder,
          );
          if (orderComparison != 0) {
            return orderComparison;
          }
          return firstSlot.slotId.compareTo(secondSlot.slotId);
        });
    return List<ComponentSlotDescriptor>.unmodifiable(sortedSlots);
  }

  static Map<String, ComponentSlotDescriptor> _indexSlotsById(
    Iterable<ComponentSlotDescriptor> slots,
  ) {
    final Map<String, ComponentSlotDescriptor> indexedSlots =
        <String, ComponentSlotDescriptor>{};
    for (final ComponentSlotDescriptor slot in slots) {
      if (slot.slotId.trim().isEmpty) {
        throw ArgumentError.value(
          slot.slotId,
          'slots',
          'ComponentSlotDescriptor slotId must not be blank.',
        );
      }
      if (indexedSlots.containsKey(slot.slotId)) {
        throw ArgumentError.value(
          slot.slotId,
          'slots',
          'Duplicate ComponentSlotDescriptor slotId "${slot.slotId}" '
              'registered.',
        );
      }
      indexedSlots[slot.slotId] = slot;
    }
    return Map<String, ComponentSlotDescriptor>.unmodifiable(indexedSlots);
  }

  static Map<String, List<ComponentVariantDescriptor>> _indexVariantsBySlot({
    required Iterable<ComponentSlotDescriptor> slots,
    required Iterable<ComponentVariantDescriptor> variants,
  }) {
    final Set<String> registeredSlotIds = slots
        .map((ComponentSlotDescriptor slot) => slot.slotId)
        .toSet();
    final Set<String> seenVariantIds = <String>{};
    final Map<String, List<ComponentVariantDescriptor>> groupedVariants =
        <String, List<ComponentVariantDescriptor>>{
          for (final String slotId in registeredSlotIds)
            slotId: <ComponentVariantDescriptor>[],
        };

    for (final ComponentVariantDescriptor variant in variants) {
      if (variant.variantId.trim().isEmpty) {
        throw ArgumentError.value(
          variant.variantId,
          'variants',
          'ComponentVariantDescriptor variantId must not be blank.',
        );
      }
      if (!seenVariantIds.add(variant.variantId)) {
        throw ArgumentError.value(
          variant.variantId,
          'variants',
          'Duplicate ComponentVariantDescriptor variantId '
              '"${variant.variantId}" registered.',
        );
      }
      if (!registeredSlotIds.contains(variant.slotId)) {
        throw ArgumentError.value(
          variant.slotId,
          'variants',
          'ComponentVariantDescriptor "${variant.variantId}" targets '
              'unregistered slotId "${variant.slotId}".',
        );
      }
      if (variant.isDefault && variant.featureFlagId != null) {
        throw ArgumentError.value(
          variant.featureFlagId,
          'variants',
          'Default ComponentVariantDescriptor "${variant.variantId}" for slot '
              '"${variant.slotId}" must not be gated by a feature flag.',
        );
      }
      groupedVariants[variant.slotId]!.add(variant);
    }

    final Map<String, List<ComponentVariantDescriptor>> sortedImmutableMap =
        <String, List<ComponentVariantDescriptor>>{};
    for (final MapEntry<String, List<ComponentVariantDescriptor>> slotEntry
        in groupedVariants.entries) {
      slotEntry.value.sort((
        ComponentVariantDescriptor firstVariant,
        ComponentVariantDescriptor secondVariant,
      ) {
        final int orderComparison = firstVariant.displayOrder.compareTo(
          secondVariant.displayOrder,
        );
        if (orderComparison != 0) {
          return orderComparison;
        }
        return firstVariant.variantId.compareTo(secondVariant.variantId);
      });
      sortedImmutableMap[slotEntry.key] =
          List<ComponentVariantDescriptor>.unmodifiable(slotEntry.value);
    }

    return Map<String, List<ComponentVariantDescriptor>>.unmodifiable(
      sortedImmutableMap,
    );
  }

  static Map<String, ComponentVariantDescriptor> _indexDefaultVariantsBySlot({
    required Iterable<ComponentSlotDescriptor> slots,
    required Iterable<ComponentVariantDescriptor> variants,
  }) {
    final Map<String, ComponentVariantDescriptor> defaultsBySlot =
        <String, ComponentVariantDescriptor>{};

    for (final ComponentVariantDescriptor variant in variants) {
      if (!variant.isDefault) {
        continue;
      }
      if (defaultsBySlot.containsKey(variant.slotId)) {
        throw ArgumentError.value(
          variant.variantId,
          'variants',
          'Slot "${variant.slotId}" declares more than one default variant.',
        );
      }
      defaultsBySlot[variant.slotId] = variant;
    }

    for (final ComponentSlotDescriptor slot in slots) {
      if (!defaultsBySlot.containsKey(slot.slotId)) {
        throw ArgumentError.value(
          slot.slotId,
          'slots',
          'Component slot "${slot.slotId}" must register exactly one default '
              'variant.',
        );
      }
    }

    return Map<String, ComponentVariantDescriptor>.unmodifiable(defaultsBySlot);
  }
}
