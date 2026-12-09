import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/feature_flags_view_state.dart';
import '../feature_flags/feature_flags_notifier.dart';
import 'component_registry_provider.dart';

/// Reactive Riverpod family provider exposing the currently flag-enabled
/// [ComponentVariantDescriptor] list for a registered `slotId`.
///
/// Automatically updates whenever a capability or section feature flag is
/// toggled live in Settings → Modules & Feature Flags.
final availableComponentVariantsProvider =
    Provider.family<List<ComponentVariantDescriptor>, String>((
      Ref ref,
      String slotId,
    ) {
      final ComponentRegistry componentRegistry = ref.watch(
        componentRegistryProvider,
      );
      final FeatureFlagsViewState featureFlagsState = ref.watch(
        featureFlagsProvider,
      );

      return componentRegistry.resolveAvailableVariants(
        slotId: slotId,
        effectiveFlags: featureFlagsState.effectiveFlagsMap,
      );
    });
