import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../state/feature_flags_view_state.dart';
import 'feature_flag_definitions_provider.dart';
import 'feature_flag_service_provider.dart';

/// Riverpod provider exposing reactive [FeatureFlagsViewState] and live
/// runtime feature flag mutations via [FeatureFlagsNotifier].
final NotifierProvider<FeatureFlagsNotifier, FeatureFlagsViewState>
featureFlagsProvider =
    NotifierProvider<FeatureFlagsNotifier, FeatureFlagsViewState>(
      FeatureFlagsNotifier.new,
    );

/// Riverpod notifier managing live runtime feature flag toggles, parent-child
/// dependency cascades, core-required lock protection, persistence hydration,
/// and Reset to Defaults.
final class FeatureFlagsNotifier extends Notifier<FeatureFlagsViewState> {
  @override
  FeatureFlagsViewState build() {
    final List<FeatureFlagDefinition> definitions = ref.watch(
      featureFlagDefinitionsProvider,
    );
    // Hydrate persisted flag overrides immediately after synchronous default
    // construction so the Floating Glass Dock and router render frame 1
    // cleanly without blocking startup.
    unawaited(Future<void>.microtask(loadFlags));

    final List<FeatureFlagState> defaultStates = _buildInitialDefaultStates(
      definitions,
    );
    return FeatureFlagsViewState(flags: defaultStates);
  }

  /// Reloads all persisted [FeatureFlagState] entries from
  /// [FeatureFlagService].
  Future<void> loadFlags() async {
    final FeatureFlagService flagService = ref.read(featureFlagServiceProvider);
    final CollectionResult<FeatureFlagState> result = await flagService
        .getFeatureFlags(const GetFeatureFlagsRequest());
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Toggles the registered feature flag [flagId] to [isEnabled] live.
  ///
  /// Attempting to disable a core-required flag preserves the active state and
  /// surfaces the structured `OpenfinError` in `state.lastError`.
  Future<void> setFlag({
    required String flagId,
    required bool isEnabled,
  }) async {
    state = state.copyWith(isUpdating: true);
    final FeatureFlagService flagService = ref.read(featureFlagServiceProvider);
    final CollectionResult<FeatureFlagState> result = await flagService
        .setFeatureFlag(
          SetFeatureFlagRequest(flagId: flagId, isEnabled: isEnabled),
        );
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Restores all non-core feature flags back to their `defaultEnabled` values.
  Future<void> resetToDefaults() async {
    state = state.copyWith(isUpdating: true);
    final FeatureFlagService flagService = ref.read(featureFlagServiceProvider);
    final CollectionResult<FeatureFlagState> result = await flagService
        .resetFeatureFlags(const ResetFeatureFlagsRequest());
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Dismisses the currently displayed non-blocking feature flag error notice.
  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  void _applyResult(CollectionResult<FeatureFlagState> result) {
    if (result.isSuccess) {
      state = state.copyWith(
        flags: result.items,
        lastError: result.error,
        clearError: result.error == null,
        isUpdating: false,
      );
      return;
    }

    state = state.copyWith(
      lastError:
          result.error ??
          const OpenfinError(
            code: OpenfinErrorCodes.unexpected,
            localizationKey: OpenfinErrorLocalizationKeys.unexpected,
            technicalMessage:
                'FeatureFlagService returned a failed result without a '
                'structured OpenfinError payload.',
          ),
      isUpdating: false,
    );
  }

  /// Computes deterministic initial synchronous states matching each flag's
  /// `defaultEnabled` and `isCoreRequired` before async storage hydration
  /// completes.
  static List<FeatureFlagState> _buildInitialDefaultStates(
    List<FeatureFlagDefinition> definitions,
  ) {
    final Map<String, FeatureFlagDefinition> byId =
        <String, FeatureFlagDefinition>{
          for (final FeatureFlagDefinition definition in definitions)
            definition.id: definition,
        };
    final Map<String, bool> effectiveCache = <String, bool>{};

    bool resolveDefaultEffective(String flagId) {
      final bool? cached = effectiveCache[flagId];
      if (cached != null) {
        return cached;
      }
      final FeatureFlagDefinition? definition = byId[flagId];
      if (definition == null) {
        return false;
      }
      if (definition.isCoreRequired) {
        effectiveCache[flagId] = true;
        return true;
      }
      final bool allParentsEnabled = definition.dependsOnFlags.every(
        resolveDefaultEffective,
      );
      final bool resolved = definition.defaultEnabled && allParentsEnabled;
      effectiveCache[flagId] = resolved;
      return resolved;
    }

    return <FeatureFlagState>[
      for (final FeatureFlagDefinition definition in definitions)
        FeatureFlagState(
          definition: definition,
          storedEnabled: definition.isCoreRequired
              ? true
              : definition.defaultEnabled,
          effectiveEnabled: resolveDefaultEffective(definition.id),
          disabledByParentFlagIds: <String>[
            for (final String parentId in definition.dependsOnFlags)
              if (!resolveDefaultEffective(parentId)) parentId,
          ],
        ),
    ];
  }
}
