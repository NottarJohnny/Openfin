import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/component_variant_preferences_view_state.dart';
import '../bootstrap/startup_preferences_snapshot_provider.dart';
import 'component_variant_preferences_service_provider.dart';

/// Riverpod provider exposing reactive [ComponentVariantPreferencesViewState]
/// and live component variant selection/reset commands via
/// [ComponentVariantPreferencesNotifier].
final NotifierProvider<
  ComponentVariantPreferencesNotifier,
  ComponentVariantPreferencesViewState
>
componentVariantPreferencesProvider =
    NotifierProvider<
      ComponentVariantPreferencesNotifier,
      ComponentVariantPreferencesViewState
    >(ComponentVariantPreferencesNotifier.new);

/// Riverpod notifier managing persisted per-slot UI component variant
/// selections, pre-first-frame synchronous Frame 1 seeding, single-slot reset,
/// full reset, and non-blocking error state.
final class ComponentVariantPreferencesNotifier
    extends Notifier<ComponentVariantPreferencesViewState> {
  @override
  ComponentVariantPreferencesViewState build() {
    final StartupPreferencesSnapshot? startupSnapshot = ref.watch(
      startupPreferencesSnapshotProvider,
    );
    if (startupSnapshot != null) {
      // Seed Frame 1 synchronously from pre-first-frame bootstrap hydration so
      // custom variants render immediately with zero flash of the default
      // variant on cold launch.
      return ComponentVariantPreferencesViewState(
        preferences: startupSnapshot.componentVariantPreferences,
        lastError: startupSnapshot.componentVariantRecoveryError,
      );
    }

    // Fallback for standalone widget test harnesses that do not execute
    // pre-first-frame bootstrap hydration.
    unawaited(Future<void>.microtask(loadPreferences));
    return const ComponentVariantPreferencesViewState(
      preferences: ComponentVariantPreferences.empty,
    );
  }

  /// Reloads persisted [ComponentVariantPreferences] from
  /// [ComponentVariantPreferencesService].
  Future<void> loadPreferences() async {
    final ComponentVariantPreferencesService preferencesService = ref.read(
      componentVariantPreferencesServiceProvider,
    );
    final ObjectResult<ComponentVariantPreferences> result =
        await preferencesService.getComponentVariantPreferences(
          const GetComponentVariantPreferencesRequest(),
        );
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Selects and persists [variantId] for [slotId], hot-swapping every mounted
  /// host observing `resolvedComponentVariantProvider(slotId)` live.
  Future<void> selectVariant({
    required String slotId,
    required String variantId,
  }) async {
    state = state.copyWith(isUpdating: true);
    final ComponentVariantPreferencesService preferencesService = ref.read(
      componentVariantPreferencesServiceProvider,
    );
    final ObjectResult<ComponentVariantPreferences> result =
        await preferencesService.selectComponentVariant(
          SelectComponentVariantRequest(slotId: slotId, variantId: variantId),
        );
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Removes the persisted override for [slotId], immediately restoring its
  /// registered default variant.
  Future<void> resetSlot(String slotId) async {
    state = state.copyWith(isUpdating: true);
    final ComponentVariantPreferencesService preferencesService = ref.read(
      componentVariantPreferencesServiceProvider,
    );
    final ObjectResult<ComponentVariantPreferences> result =
        await preferencesService.resetComponentVariant(
          ResetComponentVariantRequest(slotId: slotId),
        );
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Clears all persisted component variant overrides across every registered
  /// slot.
  Future<void> resetAll() async {
    state = state.copyWith(isUpdating: true);
    final ComponentVariantPreferencesService preferencesService = ref.read(
      componentVariantPreferencesServiceProvider,
    );
    final ObjectResult<ComponentVariantPreferences> result =
        await preferencesService.resetAllComponentVariants(
          const ResetAllComponentVariantsRequest(),
        );
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Dismisses the currently displayed non-blocking component preference error.
  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  void _applyResult(ObjectResult<ComponentVariantPreferences> result) {
    final ComponentVariantPreferences? resolvedPreferences = result.data;
    if (result.isSuccess && resolvedPreferences != null) {
      state = state.copyWith(
        preferences: resolvedPreferences,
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
                'ComponentVariantPreferencesService returned a failed result '
                'without a structured OpenfinError payload.',
          ),
      isUpdating: false,
    );
  }
}
