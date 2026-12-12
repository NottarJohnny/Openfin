import 'dart:convert';

import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/constants/openfin_storage_keys.dart';
import '../../../domain/models/preferences/subtitle_appearance_preferences.dart';
import '../../../domain/requests/preferences/get_subtitle_preferences_request.dart';
import '../../../domain/requests/preferences/reset_subtitle_preferences_request.dart';
import '../../../domain/requests/preferences/update_subtitle_preferences_request.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_action_type.dart';
import '../../../domain/results/result_status.dart';
import '../../../domain/services/preferences/subtitle_preferences_service.dart';
import '../../../domain/services/storage/local_key_value_store.dart';

/// Persistent pure-Dart implementation of [SubtitlePreferencesService] backed
/// by [LocalKeyValueStore].
///
/// Serializes [SubtitleAppearancePreferences] into a compact JSON payload under
/// [storageKey], validates incoming bounds (`backgroundOpacity` in `0.0..1.0`,
/// `fontSize` in `14.0..40.0`), and recovers cleanly to
/// [SubtitleAppearancePreferences.defaults] if persisted storage is corrupted.
final class PersistentSubtitlePreferencesService
    implements SubtitlePreferencesService {
  /// Creates a [PersistentSubtitlePreferencesService].
  PersistentSubtitlePreferencesService({
    required LocalKeyValueStore keyValueStore,
    this.storageKey = OpenfinStorageKeys.subtitlePreferences,
  }) : _keyValueStore = keyValueStore;

  static const String _showBackgroundField = 'showBackground';
  static const String _backgroundOpacityField = 'backgroundOpacity';
  static const String _fontSizeField = 'fontSize';

  final LocalKeyValueStore _keyValueStore;

  /// Storage key used to persist JSON-encoded subtitle appearance preferences.
  final String storageKey;

  SubtitleAppearancePreferences? _cachedPreferences;

  @override
  Future<ObjectResult<SubtitleAppearancePreferences>> getSubtitlePreferences(
    GetSubtitlePreferencesRequest request,
  ) async {
    final ({
      SubtitleAppearancePreferences preferences,
      OpenfinError? recoveryError,
    })
    loadedState = await _loadPreferences();

    if (loadedState.recoveryError != null) {
      return ObjectResult<SubtitleAppearancePreferences>.success(
        actionType: request.actionType,
        status: ResultStatus.partialSuccess,
        data: loadedState.preferences,
        error: loadedState.recoveryError,
      );
    }

    return ObjectResult<SubtitleAppearancePreferences>.success(
      actionType: request.actionType,
      data: loadedState.preferences,
    );
  }

  @override
  Future<ObjectResult<SubtitleAppearancePreferences>> updateSubtitlePreferences(
    UpdateSubtitlePreferencesRequest request,
  ) async {
    if (!request.hasChanges) {
      return ObjectResult<SubtitleAppearancePreferences>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.emptySubtitlePreferencesUpdate,
          localizationKey:
              OpenfinErrorLocalizationKeys.emptySubtitlePreferencesUpdate,
          technicalMessage:
              'UpdateSubtitlePreferencesRequest must specify at least one '
              'subtitle preference field to update.',
        ),
      );
    }

    final double? requestedOpacity = request.backgroundOpacity;
    if (requestedOpacity != null &&
        (!requestedOpacity.isFinite ||
            requestedOpacity <
                SubtitleAppearancePreferences.minBackgroundOpacity ||
            requestedOpacity >
                SubtitleAppearancePreferences.maxBackgroundOpacity)) {
      return ObjectResult<SubtitleAppearancePreferences>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidSubtitlePreferences,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidSubtitlePreferences,
          technicalMessage:
              'Subtitle backgroundOpacity must be a finite value between '
              '0.0 and 1.0.',
        ),
      );
    }

    final double? requestedFontSize = request.fontSize;
    if (requestedFontSize != null &&
        (!requestedFontSize.isFinite ||
            requestedFontSize < SubtitleAppearancePreferences.minFontSize ||
            requestedFontSize > SubtitleAppearancePreferences.maxFontSize)) {
      return ObjectResult<SubtitleAppearancePreferences>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidSubtitlePreferences,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidSubtitlePreferences,
          technicalMessage:
              'Subtitle fontSize must be a finite value between 14.0 and 40.0.',
        ),
      );
    }

    final ({
      SubtitleAppearancePreferences preferences,
      OpenfinError? recoveryError,
    })
    loadedState = await _loadPreferences();
    final SubtitleAppearancePreferences updatedPreferences = loadedState
        .preferences
        .copyWith(
          showBackground: request.showBackground,
          backgroundOpacity: requestedOpacity,
          fontSize: requestedFontSize,
        );

    return _persistPreferences(
      actionType: request.actionType,
      preferences: updatedPreferences,
    );
  }

  @override
  Future<ObjectResult<SubtitleAppearancePreferences>> resetSubtitlePreferences(
    ResetSubtitlePreferencesRequest request,
  ) async {
    return _persistPreferences(
      actionType: request.actionType,
      preferences: SubtitleAppearancePreferences.defaults,
    );
  }

  Future<ObjectResult<SubtitleAppearancePreferences>> _persistPreferences({
    required ResultActionType actionType,
    required SubtitleAppearancePreferences preferences,
  }) async {
    final Map<String, Object> serializedPayload = <String, Object>{
      _showBackgroundField: preferences.showBackground,
      _backgroundOpacityField: preferences.backgroundOpacity,
      _fontSizeField: preferences.fontSize,
    };

    try {
      await _keyValueStore.writeString(
        storageKey,
        jsonEncode(serializedPayload),
      );
      _cachedPreferences = preferences;
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<SubtitleAppearancePreferences>.failure(
        actionType: actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed,
          technicalMessage:
              'Failed to persist subtitle appearance preferences to '
              'LocalKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<SubtitleAppearancePreferences>.success(
      actionType: actionType,
      data: preferences,
    );
  }

  Future<
    ({SubtitleAppearancePreferences preferences, OpenfinError? recoveryError})
  >
  _loadPreferences() async {
    final SubtitleAppearancePreferences? cached = _cachedPreferences;
    if (cached != null) {
      return (preferences: cached, recoveryError: null);
    }

    String? rawPayload;
    try {
      rawPayload = await _keyValueStore.readString(storageKey);
    } on Object catch (caughtError, stackTrace) {
      _cachedPreferences = SubtitleAppearancePreferences.defaults;
      return (
        preferences: _cachedPreferences!,
        recoveryError: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Failed to read persisted subtitle appearance preferences; '
              'restored defaults.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    if (rawPayload == null || rawPayload.trim().isEmpty) {
      _cachedPreferences = SubtitleAppearancePreferences.defaults;
      return (preferences: _cachedPreferences!, recoveryError: null);
    }

    try {
      final Object? decodedJson = jsonDecode(rawPayload);
      if (decodedJson is! Map<Object?, Object?>) {
        return _recoverCorruptedPreferences(
          'Persisted subtitle appearance preferences payload was not a JSON '
          'object.',
        );
      }

      // Validate each known key strictly when present; missing keys fall back
      // to defaults for forward-compatible schema evolution, while wrong types
      // or out-of-range numeric values indicate corruption.
      final bool? showBackground = _parseOptionalBool(
        decodedJson,
        _showBackgroundField,
        SubtitleAppearancePreferences.defaultShowBackground,
      );
      final double? backgroundOpacity = _parseOptionalBoundedDouble(
        decodedJson,
        _backgroundOpacityField,
        defaultValue: SubtitleAppearancePreferences.defaultBackgroundOpacity,
        minValue: SubtitleAppearancePreferences.minBackgroundOpacity,
        maxValue: SubtitleAppearancePreferences.maxBackgroundOpacity,
      );
      final double? fontSize = _parseOptionalBoundedDouble(
        decodedJson,
        _fontSizeField,
        defaultValue: SubtitleAppearancePreferences.defaultFontSize,
        minValue: SubtitleAppearancePreferences.minFontSize,
        maxValue: SubtitleAppearancePreferences.maxFontSize,
      );

      if (showBackground == null ||
          backgroundOpacity == null ||
          fontSize == null) {
        return _recoverCorruptedPreferences(
          'Persisted subtitle appearance preferences contained invalid field '
          'types or out-of-range numeric values.',
        );
      }

      final SubtitleAppearancePreferences hydratedPreferences =
          SubtitleAppearancePreferences(
            showBackground: showBackground,
            backgroundOpacity: backgroundOpacity,
            fontSize: fontSize,
          );

      _cachedPreferences = hydratedPreferences;
      return (preferences: hydratedPreferences, recoveryError: null);
    } on Object catch (caughtError, stackTrace) {
      _cachedPreferences = SubtitleAppearancePreferences.defaults;
      return (
        preferences: _cachedPreferences!,
        recoveryError: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Persisted subtitle appearance preferences JSON could not be '
              'decoded; restored defaults.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  static bool? _parseOptionalBool(
    Map<Object?, Object?> decodedMap,
    String fieldKey,
    bool defaultValue,
  ) {
    if (!decodedMap.containsKey(fieldKey)) {
      return defaultValue;
    }
    final Object? rawValue = decodedMap[fieldKey];
    if (rawValue is bool) {
      return rawValue;
    }
    return null;
  }

  static double? _parseOptionalBoundedDouble(
    Map<Object?, Object?> decodedMap,
    String fieldKey, {
    required double defaultValue,
    required double minValue,
    required double maxValue,
  }) {
    if (!decodedMap.containsKey(fieldKey)) {
      return defaultValue;
    }
    final Object? rawValue = decodedMap[fieldKey];
    if (rawValue is num) {
      final double numericValue = rawValue.toDouble();
      if (numericValue.isFinite &&
          numericValue >= minValue &&
          numericValue <= maxValue) {
        return numericValue;
      }
    }
    return null;
  }

  ({SubtitleAppearancePreferences preferences, OpenfinError? recoveryError})
  _recoverCorruptedPreferences(String technicalMessage) {
    _cachedPreferences = SubtitleAppearancePreferences.defaults;
    return (
      preferences: _cachedPreferences!,
      recoveryError: OpenfinError(
        code: OpenfinErrorCodes.preferencesStorageCorrupted,
        localizationKey:
            OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
        technicalMessage: technicalMessage,
      ),
    );
  }
}
