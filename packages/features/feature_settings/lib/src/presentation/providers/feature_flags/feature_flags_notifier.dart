import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/feature_flags_view_state.dart';
import '../bootstrap/startup_preferences_snapshot_provider.dart';
import 'feature_flag_definitions_provider.dart';
import 'feature_flag_service_provider.dart';
import 'openfin_app_platform_provider.dart';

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
  /// Flag definition catalog used for the previous startup-snapshot seeding
  /// pass; lets `build()` detect a catalog change after bootstrap hydration.
  List<FeatureFlagDefinition>? _seededDefinitions;

  @override
  FeatureFlagsViewState build() {
    final List<FeatureFlagDefinition> definitions = ref.watch(
      featureFlagDefinitionsProvider,
    );
    final OpenfinAppPlatform activePlatform = ref.watch(
      openfinAppPlatformProvider,
    );
    final StartupPreferencesSnapshot? startupSnapshot = ref.watch(
      startupPreferencesSnapshotProvider,
    );

    if (startupSnapshot != null) {
      final List<FeatureFlagDefinition>? previousSeeded = _seededDefinitions;
      final bool definitionsChangedPostBootstrap =
          previousSeeded != null &&
          !_areSameDefinitionCatalogs(previousSeeded, definitions);
      _seededDefinitions = definitions;

      if (!definitionsChangedPostBootstrap) {
        // Seed Frame 1 synchronously with the exact pre-hydrated flag states
        // and any storage corruption recovery notice so disabled dock items
        // and routes never flash on cold start.
        final List<FeatureFlagState> initialFlags =
            startupSnapshot.featureFlags.isEmpty && definitions.isNotEmpty
            ? _buildInitialDefaultStates(
                definitions,
                activePlatform: activePlatform,
              )
            : startupSnapshot.featureFlags;
        return FeatureFlagsViewState(
          flags: initialFlags,
          lastError: startupSnapshot.featureFlagsRecoveryError,
        );
      }

      // If `featureFlagDefinitionsProvider` changed dynamically after initial
      // bootstrap, preserve pre-hydrated states for matching flag IDs on this
      // frame and re-hydrate the updated catalog asynchronously.
      unawaited(Future<void>.microtask(loadFlags));
      return FeatureFlagsViewState(
        flags: _mergeSnapshotWithDefinitions(
          snapshotFlags: startupSnapshot.featureFlags,
          definitions: definitions,
          activePlatform: activePlatform,
        ),
        lastError: startupSnapshot.featureFlagsRecoveryError,
      );
    }

    // Hydrate persisted flag overrides immediately after synchronous default
    // construction in standalone widget test harnesses without bootstrap.
    unawaited(Future<void>.microtask(loadFlags));

    final List<FeatureFlagState> defaultStates = _buildInitialDefaultStates(
      definitions,
      activePlatform: activePlatform,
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

  /// Returns `true` when both catalogs contain equal definitions in the same
  /// order (or are the identical list instance).
  static bool _areSameDefinitionCatalogs(
    List<FeatureFlagDefinition> firstCatalog,
    List<FeatureFlagDefinition> secondCatalog,
  ) {
    if (identical(firstCatalog, secondCatalog)) {
      return true;
    }
    if (firstCatalog.length != secondCatalog.length) {
      return false;
    }
    for (int index = 0; index < firstCatalog.length; index++) {
      if (firstCatalog[index] != secondCatalog[index]) {
        return false;
      }
    }
    return true;
  }

  /// Builds flag states for [definitions], preferring the pre-hydrated state
  /// from [snapshotFlags] for matching flag IDs and falling back to default
  /// states for newly registered flags absent from the snapshot.
  static List<FeatureFlagState> _mergeSnapshotWithDefinitions({
    required List<FeatureFlagState> snapshotFlags,
    required List<FeatureFlagDefinition> definitions,
    required OpenfinAppPlatform activePlatform,
  }) {
    final Map<String, FeatureFlagState> snapshotById =
        <String, FeatureFlagState>{
          for (final FeatureFlagState flagState in snapshotFlags)
            flagState.definition.id: flagState,
        };
    final List<FeatureFlagState> defaultStates = _buildInitialDefaultStates(
      definitions,
      activePlatform: activePlatform,
    );
    return <FeatureFlagState>[
      for (final FeatureFlagState defaultState in defaultStates)
        snapshotById[defaultState.definition.id] ?? defaultState,
    ];
  }

  /// Computes deterministic initial synchronous states matching each flag's
  /// `defaultEnabled`, `isCoreRequired`, and [activePlatform] scope before
  /// async storage hydration completes.
  static List<FeatureFlagState> _buildInitialDefaultStates(
    List<FeatureFlagDefinition> definitions, {
    required OpenfinAppPlatform activePlatform,
  }) {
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
      if (!definition.supportsPlatform(activePlatform)) {
        effectiveCache[flagId] = false;
        return false;
      }
      if (definition.isCoreRequired) {
        effectiveCache[flagId] = true;
        return true;
      }
      final bool allParentsEnabled = definition.dependsOnFlags.every(
        resolveDefaultEffective,
      );
      final bool resolved =
          definition.resolveDefaultEnabled(activePlatform) && allParentsEnabled;
      effectiveCache[flagId] = resolved;
      return resolved;
    }

    return <FeatureFlagState>[
      for (final FeatureFlagDefinition definition in definitions)
        FeatureFlagState(
          definition: definition,
          storedEnabled: definition.resolveDefaultEnabled(activePlatform),
          effectiveEnabled: resolveDefaultEffective(definition.id),
          isSupportedOnActivePlatform: definition.supportsPlatform(
            activePlatform,
          ),
          defaultEnabledOnActivePlatform: definition.resolveDefaultEnabled(
            activePlatform,
          ),
          disabledByParentFlagIds: <String>[
            for (final String parentId in definition.dependsOnFlags)
              if (!resolveDefaultEffective(parentId)) parentId,
          ],
        ),
    ];
  }
}
