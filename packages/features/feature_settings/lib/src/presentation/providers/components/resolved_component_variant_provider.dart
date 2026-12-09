import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/component_variant_preferences_view_state.dart';
import '../../state/feature_flags_view_state.dart';
import '../feature_flags/feature_flags_notifier.dart';
import 'component_registry_provider.dart';
import 'component_variant_preferences_notifier.dart';

/// Reactive Riverpod family provider resolving the active
/// [ComponentVariantDescriptor] for any registered `slotId`.
///
/// Combines [componentRegistryProvider], [componentVariantPreferencesProvider],
/// and [featureFlagsProvider] so toggling a feature flag or switching a
/// variant in Settings immediately hot-swaps every mounted host in place
/// without reloading data or losing widget state.
final resolvedComponentVariantProvider =
    Provider.family<ComponentVariantDescriptor, String>((
      Ref ref,
      String slotId,
    ) {
      final ComponentRegistry componentRegistry = ref.watch(
        componentRegistryProvider,
      );
      final ComponentVariantPreferencesViewState preferencesState = ref.watch(
        componentVariantPreferencesProvider,
      );
      final FeatureFlagsViewState featureFlagsState = ref.watch(
        featureFlagsProvider,
      );

      return componentRegistry.resolveActiveVariant(
        slotId: slotId,
        preferences: preferencesState.preferences,
        effectiveFlags: featureFlagsState.effectiveFlagsMap,
      );
    });
