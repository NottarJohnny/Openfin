import 'dart:convert';

import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/constants/openfin_storage_keys.dart';
import '../../../domain/models/components/component_variant_preferences.dart';
import '../../../domain/requests/components/get_component_variant_preferences_request.dart';
import '../../../domain/requests/components/reset_all_component_variants_request.dart';
import '../../../domain/requests/components/reset_component_variant_request.dart';
import '../../../domain/requests/components/select_component_variant_request.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_action_type.dart';
import '../../../domain/results/result_status.dart';
import '../../../domain/services/components/component_variant_preferences_service.dart';
import '../../../domain/services/storage/local_key_value_store.dart';

/// Persistent pure-Dart implementation of [ComponentVariantPreferencesService]
/// backed by [LocalKeyValueStore].
///
/// ### Behavioral Invariants
/// - **In-Memory Read Cache**: Caches the hydrated [ComponentVariantPreferences]
///   after the first read so subsequent mutations and reads avoid redundant
///   storage round-trips while keeping writes atomic.
/// - **Strict JSON Schema Validation**: Persisted payloads must decode into a
///   JSON object where every key (`slotId`) and value (`variantId`) is a
///   non-blank `String`. Any malformed JSON, non-object root, or non-string /
///   blank entry triggers clean recovery to [ComponentVariantPreferences.empty]
///   with `ResultStatus.partialSuccess` and
///   [OpenfinErrorCodes.preferencesStorageCorrupted].
/// - **Unknown Variant Tolerance**: Persistence validates only structural
///   non-blankness, intentionally allowing unknown or retired variant IDs to
///   exist on disk so `ComponentRegistry.resolveActiveVariant` can silently
///   fall back to the default variant across downgrades or temporary flag
///   toggles without emitting false corruption alerts.
final class PersistentComponentVariantPreferencesService
    implements ComponentVariantPreferencesService {
  /// Creates a [PersistentComponentVariantPreferencesService].
  PersistentComponentVariantPreferencesService({
    required LocalKeyValueStore keyValueStore,
    this.storageKey = OpenfinStorageKeys.componentVariants,
  }) : _keyValueStore = keyValueStore;

  final LocalKeyValueStore _keyValueStore;

  /// Storage key used to persist JSON-encoded component variant selections.
  final String storageKey;

  ComponentVariantPreferences? _cachedPreferences;

  @override
  Future<ObjectResult<ComponentVariantPreferences>>
  getComponentVariantPreferences(
    GetComponentVariantPreferencesRequest request,
  ) async {
    final ({
      ComponentVariantPreferences preferences,
      OpenfinError? recoveryError,
    })
    loadedState = await _loadPreferences();

    if (loadedState.recoveryError != null) {
      return ObjectResult<ComponentVariantPreferences>.success(
        actionType: request.actionType,
        status: ResultStatus.partialSuccess,
        data: loadedState.preferences,
        error: loadedState.recoveryError,
      );
    }

    return ObjectResult<ComponentVariantPreferences>.success(
      actionType: request.actionType,
      data: loadedState.preferences,
    );
  }

  @override
  Future<ObjectResult<ComponentVariantPreferences>> selectComponentVariant(
    SelectComponentVariantRequest request,
  ) async {
    final String normalizedSlotId = request.slotId.trim();
    if (normalizedSlotId.isEmpty) {
      return ObjectResult<ComponentVariantPreferences>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidComponentSlotId,
          localizationKey: OpenfinErrorLocalizationKeys.invalidComponentSlotId,
          technicalMessage:
              'SelectComponentVariantRequest.slotId must not be empty or '
              'whitespace.',
        ),
      );
    }

    final String normalizedVariantId = request.variantId.trim();
    if (normalizedVariantId.isEmpty) {
      return ObjectResult<ComponentVariantPreferences>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidComponentVariantId,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidComponentVariantId,
          technicalMessage:
              'SelectComponentVariantRequest.variantId must not be empty or '
              'whitespace.',
        ),
      );
    }

    final ({
      ComponentVariantPreferences preferences,
      OpenfinError? recoveryError,
    })
    loadedState = await _loadPreferences();
    final ComponentVariantPreferences updatedPreferences = loadedState
        .preferences
        .withSlotSelection(
          slotId: normalizedSlotId,
          variantId: normalizedVariantId,
        );

    return _persistPreferences(
      actionType: request.actionType,
      preferences: updatedPreferences,
    );
  }

  @override
  Future<ObjectResult<ComponentVariantPreferences>> resetComponentVariant(
    ResetComponentVariantRequest request,
  ) async {
    final String normalizedSlotId = request.slotId.trim();
    if (normalizedSlotId.isEmpty) {
      return ObjectResult<ComponentVariantPreferences>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidComponentSlotId,
          localizationKey: OpenfinErrorLocalizationKeys.invalidComponentSlotId,
          technicalMessage:
              'ResetComponentVariantRequest.slotId must not be empty or '
              'whitespace.',
        ),
      );
    }

    final ({
      ComponentVariantPreferences preferences,
      OpenfinError? recoveryError,
    })
    loadedState = await _loadPreferences();
    final ComponentVariantPreferences updatedPreferences = loadedState
        .preferences
        .withoutSlotSelection(normalizedSlotId);

    if (updatedPreferences.isEmpty) {
      return _removePersistedPreferences(actionType: request.actionType);
    }

    return _persistPreferences(
      actionType: request.actionType,
      preferences: updatedPreferences,
    );
  }

  @override
  Future<ObjectResult<ComponentVariantPreferences>> resetAllComponentVariants(
    ResetAllComponentVariantsRequest request,
  ) async {
    return _removePersistedPreferences(actionType: request.actionType);
  }

  Future<ObjectResult<ComponentVariantPreferences>> _persistPreferences({
    required ResultActionType actionType,
    required ComponentVariantPreferences preferences,
  }) async {
    try {
      await _keyValueStore.writeString(
        storageKey,
        jsonEncode(preferences.selectedVariantsBySlot),
      );
      _cachedPreferences = preferences;
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<ComponentVariantPreferences>.failure(
        actionType: actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed,
          technicalMessage:
              'Failed to persist component variant preferences to '
              'LocalKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<ComponentVariantPreferences>.success(
      actionType: actionType,
      data: preferences,
    );
  }

  Future<ObjectResult<ComponentVariantPreferences>>
  _removePersistedPreferences({required ResultActionType actionType}) async {
    try {
      await _keyValueStore.remove(storageKey);
      _cachedPreferences = ComponentVariantPreferences.empty;
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<ComponentVariantPreferences>.failure(
        actionType: actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed,
          technicalMessage:
              'Failed to clear component variant preferences from '
              'LocalKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<ComponentVariantPreferences>.success(
      actionType: actionType,
      data: ComponentVariantPreferences.empty,
    );
  }

  Future<
    ({ComponentVariantPreferences preferences, OpenfinError? recoveryError})
  >
  _loadPreferences() async {
    final ComponentVariantPreferences? cached = _cachedPreferences;
    if (cached != null) {
      return (preferences: cached, recoveryError: null);
    }

    String? rawPayload;
    try {
      rawPayload = await _keyValueStore.readString(storageKey);
    } on Object catch (caughtError, stackTrace) {
      _cachedPreferences = ComponentVariantPreferences.empty;
      return (
        preferences: ComponentVariantPreferences.empty,
        recoveryError: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Failed to read persisted component variant preferences; '
              'restored defaults.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    if (rawPayload == null || rawPayload.trim().isEmpty) {
      _cachedPreferences = ComponentVariantPreferences.empty;
      return (
        preferences: ComponentVariantPreferences.empty,
        recoveryError: null,
      );
    }

    try {
      final Object? decodedJson = jsonDecode(rawPayload);
      if (decodedJson is! Map<Object?, Object?>) {
        return _recoverCorruptedPreferences(
          'Persisted component variant preferences payload was not a JSON '
          'object.',
        );
      }

      // Validate that every key and value is a non-blank String so partially
      // corrupted or hand-edited payloads never silently propagate bad types.
      final Map<String, String> validatedSelections = <String, String>{};
      for (final MapEntry<Object?, Object?> rawEntry in decodedJson.entries) {
        final Object? rawKey = rawEntry.key;
        final Object? rawValue = rawEntry.value;
        if (rawKey is! String ||
            rawValue is! String ||
            rawKey.trim().isEmpty ||
            rawValue.trim().isEmpty) {
          return _recoverCorruptedPreferences(
            'Persisted component variant preferences contained non-string or '
            'blank slot/variant entries.',
          );
        }
        validatedSelections[rawKey.trim()] = rawValue.trim();
      }

      final ComponentVariantPreferences hydratedPreferences =
          validatedSelections.isEmpty
          ? ComponentVariantPreferences.empty
          : ComponentVariantPreferences(
              selectedVariantsBySlot: validatedSelections,
            );
      _cachedPreferences = hydratedPreferences;
      return (preferences: hydratedPreferences, recoveryError: null);
    } on Object catch (caughtError, stackTrace) {
      _cachedPreferences = ComponentVariantPreferences.empty;
      return (
        preferences: ComponentVariantPreferences.empty,
        recoveryError: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Persisted component variant preferences JSON could not be '
              'decoded; restored defaults.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  ({ComponentVariantPreferences preferences, OpenfinError? recoveryError})
  _recoverCorruptedPreferences(String technicalMessage) {
    _cachedPreferences = ComponentVariantPreferences.empty;
    return (
      preferences: ComponentVariantPreferences.empty,
      recoveryError: OpenfinError(
        code: OpenfinErrorCodes.preferencesStorageCorrupted,
        localizationKey:
            OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
        technicalMessage: technicalMessage,
      ),
    );
  }
}
