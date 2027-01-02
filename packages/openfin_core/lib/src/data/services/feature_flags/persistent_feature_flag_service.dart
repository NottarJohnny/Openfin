import 'dart:convert';

import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/constants/openfin_storage_keys.dart';
import '../../../domain/models/feature_flags/feature_flag_definition.dart';
import '../../../domain/models/feature_flags/feature_flag_state.dart';
import '../../../domain/models/feature_flags/openfin_app_platform.dart';
import '../../../domain/requests/feature_flags/get_feature_flags_request.dart';
import '../../../domain/requests/feature_flags/reset_feature_flags_request.dart';
import '../../../domain/requests/feature_flags/set_feature_flag_request.dart';
import '../../../domain/results/collection_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_status.dart';
import '../../../domain/services/feature_flags/feature_flag_service.dart';
import '../../../domain/services/storage/local_key_value_store.dart';

/// Persistent pure-Dart implementation of [FeatureFlagService] backed by
/// [LocalKeyValueStore].
///
/// ### Behavioral Invariants
/// 1. **Platform Applicability Scoping ([activePlatform])**: Flags whose
///    `definition.supportedPlatforms` omits [activePlatform] ALWAYS resolve to
///    `storedEnabled: false`, `effectiveEnabled: false`, and
///    `isSupportedOnActivePlatform: false` even if local storage contains stale
///    overrides. Attempting to mutate an unsupported flag returns
///    `ResultStatus.validationError` (`featureFlagUnsupportedOnPlatform`)
///    without touching storage.
/// 2. **Core-Required Protection**: Any flag with `isCoreRequired: true` is
///    always resolved as `effectiveEnabled: true` (on supported platforms);
///    attempting to set it to `false` returns `ResultStatus.validationError`
///    without mutating storage.
/// 3. **Parent-Child Cascading (`dependsOnFlags`)**: Effective enabled state is
///    computed transitively with cycle detection so disabling a parent module
///    automatically disables its child sections while preserving each child's
///    `storedEnabled` preference for instant restoration when the parent is
///    re-enabled.
/// 4. **Corrupted Storage Recovery**: Malformed JSON or invalid value types in
///    storage never block startup — valid entries are preserved or defaults are
///    restored and surfaced with `ResultStatus.partialSuccess`.
final class PersistentFeatureFlagService implements FeatureFlagService {
  /// Creates a [PersistentFeatureFlagService] managing [definitions] for
  /// [activePlatform] and persisting overrides into [keyValueStore].
  PersistentFeatureFlagService({
    required Iterable<FeatureFlagDefinition> definitions,
    required LocalKeyValueStore keyValueStore,
    this.storageKey = OpenfinStorageKeys.featureFlags,
    this.activePlatform = OpenfinAppPlatform.mobile,
  }) : _definitions = List<FeatureFlagDefinition>.unmodifiable(definitions),
       _definitionsById = _indexDefinitions(definitions),
       _keyValueStore = keyValueStore;

  final List<FeatureFlagDefinition> _definitions;
  final Map<String, FeatureFlagDefinition> _definitionsById;
  final LocalKeyValueStore _keyValueStore;

  /// Storage key used to persist JSON-encoded flag overrides.
  final String storageKey;

  /// Host application platform against which every flag's `supportedPlatforms`
  /// scope is evaluated.
  final OpenfinAppPlatform activePlatform;

  Map<String, bool>? _cachedOverrides;

  @override
  Future<CollectionResult<FeatureFlagState>> getFeatureFlags(
    GetFeatureFlagsRequest request,
  ) async {
    final ({Map<String, bool> overrides, OpenfinError? recoveryError})
    loadedState = await _loadOverrides();

    final List<FeatureFlagState> resolvedStates = _resolveFlagStates(
      loadedState.overrides,
    );

    if (loadedState.recoveryError != null) {
      return CollectionResult<FeatureFlagState>.success(
        actionType: request.actionType,
        status: ResultStatus.partialSuccess,
        items: resolvedStates,
        totalCount: resolvedStates.length,
        error: loadedState.recoveryError,
      );
    }

    return CollectionResult<FeatureFlagState>.success(
      actionType: request.actionType,
      items: resolvedStates,
      totalCount: resolvedStates.length,
    );
  }

  @override
  Future<CollectionResult<FeatureFlagState>> setFeatureFlag(
    SetFeatureFlagRequest request,
  ) async {
    final FeatureFlagDefinition? targetDefinition =
        _definitionsById[request.flagId];
    if (targetDefinition == null) {
      return CollectionResult<FeatureFlagState>.failure(
        actionType: request.actionType,
        status: ResultStatus.notFound,
        error: OpenfinError(
          code: OpenfinErrorCodes.featureFlagNotFound,
          localizationKey: OpenfinErrorLocalizationKeys.featureFlagNotFound,
          technicalMessage:
              'Feature flag "${request.flagId}" is not registered in the '
              'active FeatureFlagService catalog.',
        ),
      );
    }

    // Reject programmatic or UI mutations targeting flags outside the active
    // platform (e.g., enabling mobile-only Cast on TV or TV overscan on mobile)
    // without touching persisted storage.
    if (!targetDefinition.supportsPlatform(activePlatform)) {
      return CollectionResult<FeatureFlagState>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: OpenfinError(
          code: OpenfinErrorCodes.featureFlagUnsupportedOnPlatform,
          localizationKey:
              OpenfinErrorLocalizationKeys.featureFlagUnsupportedOnPlatform,
          technicalMessage:
              'Feature flag "${request.flagId}" is not supported on platform '
              '"${activePlatform.name}".',
        ),
      );
    }

    // Core-required modules (such as Settings) must never be disabled so users
    // cannot lock themselves out of configuration or flag recovery.
    if (targetDefinition.isCoreRequired && !request.isEnabled) {
      return CollectionResult<FeatureFlagState>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: OpenfinError(
          code: OpenfinErrorCodes.coreModuleCannotBeDisabled,
          localizationKey:
              OpenfinErrorLocalizationKeys.coreModuleCannotBeDisabled,
          technicalMessage:
              'Feature flag "${request.flagId}" is marked core-required and '
              'cannot be disabled.',
        ),
      );
    }

    final ({Map<String, bool> overrides, OpenfinError? recoveryError})
    loadedState = await _loadOverrides();
    final Map<String, bool> nextOverrides = Map<String, bool>.of(
      loadedState.overrides,
    );

    // WHY: Compare against the platform-resolved default (honoring
    // `platformDefaultOverrides`) rather than raw `defaultEnabled`. When a user
    // toggles a flag back to its active-platform default (for example turning
    // Phone Companion back ON on TV), pruning the redundant override keeps
    // storage minimal and prevents false "Reset to Defaults" dirty states.
    final bool defaultEnabledOnPlatform = targetDefinition
        .resolveDefaultEnabled(activePlatform);
    if (request.isEnabled == defaultEnabledOnPlatform) {
      nextOverrides.remove(request.flagId);
    } else {
      nextOverrides[request.flagId] = request.isEnabled;
    }

    try {
      await _keyValueStore.writeString(storageKey, jsonEncode(nextOverrides));
      _cachedOverrides = nextOverrides;
    } on Object catch (caughtError, stackTrace) {
      return CollectionResult<FeatureFlagState>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed,
          technicalMessage:
              'Failed to persist feature flag "${request.flagId}" to '
              'LocalKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    final List<FeatureFlagState> resolvedStates = _resolveFlagStates(
      nextOverrides,
    );

    return CollectionResult<FeatureFlagState>.success(
      actionType: request.actionType,
      items: resolvedStates,
      totalCount: resolvedStates.length,
    );
  }

  @override
  Future<CollectionResult<FeatureFlagState>> resetFeatureFlags(
    ResetFeatureFlagsRequest request,
  ) async {
    try {
      await _keyValueStore.remove(storageKey);
      _cachedOverrides = <String, bool>{};
    } on Object catch (caughtError, stackTrace) {
      return CollectionResult<FeatureFlagState>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed,
          technicalMessage:
              'Failed to clear persisted feature flags in LocalKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    final List<FeatureFlagState> resolvedStates = _resolveFlagStates(
      const <String, bool>{},
    );
    return CollectionResult<FeatureFlagState>.success(
      actionType: request.actionType,
      items: resolvedStates,
      totalCount: resolvedStates.length,
    );
  }

  /// Loads persisted flag overrides from [_keyValueStore], recovering safely
  /// from unreadable storage or malformed JSON without throwing.
  Future<({Map<String, bool> overrides, OpenfinError? recoveryError})>
  _loadOverrides() async {
    final Map<String, bool>? existingCache = _cachedOverrides;
    if (existingCache != null) {
      return (overrides: existingCache, recoveryError: null);
    }

    String? rawPayload;
    try {
      rawPayload = await _keyValueStore.readString(storageKey);
    } on Object catch (caughtError, stackTrace) {
      _cachedOverrides = <String, bool>{};
      return (
        overrides: _cachedOverrides!,
        recoveryError: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Failed to read persisted feature flags; restored safe defaults.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    if (rawPayload == null || rawPayload.trim().isEmpty) {
      _cachedOverrides = <String, bool>{};
      return (overrides: _cachedOverrides!, recoveryError: null);
    }

    try {
      final Object? decodedJson = jsonDecode(rawPayload);
      if (decodedJson is! Map<Object?, Object?>) {
        _cachedOverrides = <String, bool>{};
        return (
          overrides: _cachedOverrides!,
          recoveryError: const OpenfinError(
            code: OpenfinErrorCodes.preferencesStorageCorrupted,
            localizationKey:
                OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
            technicalMessage:
                'Persisted feature flags payload was not a JSON object; '
                'restored safe defaults.',
          ),
        );
      }

      final Map<String, bool> parsedOverrides = <String, bool>{};
      bool encounteredInvalidEntry = false;

      for (final MapEntry<Object?, Object?> rawEntry in decodedJson.entries) {
        final Object? rawKey = rawEntry.key;
        final Object? rawValue = rawEntry.value;
        if (rawKey is! String || rawValue is! bool) {
          encounteredInvalidEntry = true;
          continue;
        }
        final FeatureFlagDefinition? definition = _definitionsById[rawKey];
        if (definition == null ||
            !definition.supportsPlatform(activePlatform)) {
          // Silently ignore unknown stale flags and out-of-platform overrides
          // (for example, if a user migrated a backup or a flag was
          // reclassified to mobileOnly/tvOnly) without emitting a spurious
          // storage corruption warning.
          continue;
        }
        if (definition.isCoreRequired && !rawValue) {
          encounteredInvalidEntry = true;
          continue;
        }
        parsedOverrides[rawKey] = rawValue;
      }

      _cachedOverrides = parsedOverrides;
      return (
        overrides: parsedOverrides,
        recoveryError: encounteredInvalidEntry
            ? const OpenfinError(
                code: OpenfinErrorCodes.preferencesStorageCorrupted,
                localizationKey:
                    OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
                technicalMessage:
                    'One or more persisted feature flag entries were invalid '
                    'and were ignored.',
              )
            : null,
      );
    } on Object catch (caughtError, stackTrace) {
      _cachedOverrides = <String, bool>{};
      return (
        overrides: _cachedOverrides!,
        recoveryError: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Persisted feature flags JSON could not be decoded; restored '
              'safe defaults.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Resolves every registered flag's `storedEnabled`, `effectiveEnabled`, and
  /// `disabledByParentFlagIds` transitively with cycle protection.
  List<FeatureFlagState> _resolveFlagStates(Map<String, bool> overrides) {
    final Map<String, bool> effectiveMemo = <String, bool>{};
    final Set<String> visitingFlagIds = <String>{};

    bool resolveEffective(String flagId) {
      final bool? memoizedValue = effectiveMemo[flagId];
      if (memoizedValue != null) {
        return memoizedValue;
      }

      final FeatureFlagDefinition? definition = _definitionsById[flagId];
      if (definition == null) {
        return false;
      }
      // Out-of-platform flags are strictly inert on the active platform even
      // if marked defaultEnabled or referenced by persisted overrides or child
      // dependencies; forcing false here also cascades cleanly to dependents.
      if (!definition.supportsPlatform(activePlatform)) {
        effectiveMemo[flagId] = false;
        return false;
      }
      if (definition.isCoreRequired) {
        effectiveMemo[flagId] = true;
        return true;
      }

      // Guard against accidental cyclic `dependsOnFlags` declarations by
      // treating a back-edge as disabled instead of overflowing the stack.
      if (!visitingFlagIds.add(flagId)) {
        return false;
      }

      final bool storedValue =
          overrides[flagId] ?? definition.resolveDefaultEnabled(activePlatform);
      bool allParentsEnabled = true;
      for (final String parentFlagId in definition.dependsOnFlags) {
        if (!resolveEffective(parentFlagId)) {
          allParentsEnabled = false;
          break;
        }
      }

      visitingFlagIds.remove(flagId);
      final bool effectiveValue = storedValue && allParentsEnabled;
      effectiveMemo[flagId] = effectiveValue;
      return effectiveValue;
    }

    final List<FeatureFlagState> states = <FeatureFlagState>[];
    for (final FeatureFlagDefinition definition in _definitions) {
      final bool isSupportedOnActivePlatform = definition.supportsPlatform(
        activePlatform,
      );
      final bool defaultEnabledOnActivePlatform = definition
          .resolveDefaultEnabled(activePlatform);
      // Force both storedEnabled and effectiveEnabled to false when a flag is
      // outside the active platform scope so downstream consumers and Settings
      // default checks never treat an unsupported flag as active or dirty.
      final bool storedEnabled = !isSupportedOnActivePlatform
          ? false
          : (definition.isCoreRequired
                ? true
                : (overrides[definition.id] ?? defaultEnabledOnActivePlatform));
      final bool effectiveEnabled = isSupportedOnActivePlatform
          ? resolveEffective(definition.id)
          : false;
      final List<String> disabledParents = <String>[
        for (final String parentFlagId in definition.dependsOnFlags)
          if (!resolveEffective(parentFlagId)) parentFlagId,
      ];

      states.add(
        FeatureFlagState(
          definition: definition,
          storedEnabled: storedEnabled,
          effectiveEnabled: effectiveEnabled,
          disabledByParentFlagIds: disabledParents,
          isSupportedOnActivePlatform: isSupportedOnActivePlatform,
          defaultEnabledOnActivePlatform: defaultEnabledOnActivePlatform,
        ),
      );
    }

    return List<FeatureFlagState>.unmodifiable(states);
  }

  static Map<String, FeatureFlagDefinition> _indexDefinitions(
    Iterable<FeatureFlagDefinition> definitions,
  ) {
    final Map<String, FeatureFlagDefinition> map =
        <String, FeatureFlagDefinition>{};
    for (final FeatureFlagDefinition definition in definitions) {
      map[definition.id] = definition;
    }
    return Map<String, FeatureFlagDefinition>.unmodifiable(map);
  }
}
