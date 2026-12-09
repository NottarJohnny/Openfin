import 'dart:convert';

import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/constants/openfin_storage_keys.dart';
import '../../../domain/models/preferences/openfin_accent_palette.dart';
import '../../../domain/models/preferences/openfin_color_validator.dart';
import '../../../domain/models/preferences/openfin_theme_mode.dart';
import '../../../domain/models/preferences/openfin_theme_preferences.dart';
import '../../../domain/requests/preferences/get_theme_preferences_request.dart';
import '../../../domain/requests/preferences/reset_theme_preferences_request.dart';
import '../../../domain/requests/preferences/update_reduced_transparency_request.dart';
import '../../../domain/requests/preferences/update_theme_preferences_request.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_action_type.dart';
import '../../../domain/results/result_status.dart';
import '../../../domain/services/preferences/theme_preferences_service.dart';
import '../../../domain/services/storage/local_key_value_store.dart';

/// Persistent pure-Dart implementation of [ThemePreferencesService] backed by
/// [LocalKeyValueStore].
///
/// Preserves the exact atomic validation-before-mutation guarantees of
/// `InMemoryThemePreferencesService` while persisting theme mode, 3-role opaque
/// ARGB accent palette, and Reduced Transparency across app restarts.
final class PersistentThemePreferencesService
    implements ThemePreferencesService {
  /// Creates a [PersistentThemePreferencesService].
  PersistentThemePreferencesService({
    required LocalKeyValueStore keyValueStore,
    this.storageKey = OpenfinStorageKeys.themePreferences,
  }) : _keyValueStore = keyValueStore;

  static const String _themeModeField = 'themeMode';
  static const String _primaryColorField = 'primaryColorValue';
  static const String _secondaryColorField = 'secondaryColorValue';
  static const String _tertiaryColorField = 'tertiaryColorValue';
  static const String _reducedTransparencyField = 'reducedTransparency';

  final LocalKeyValueStore _keyValueStore;

  /// Storage key used to persist JSON-encoded theme preferences.
  final String storageKey;

  OpenfinThemePreferences? _cachedPreferences;

  @override
  Future<ObjectResult<OpenfinThemePreferences>> getThemePreferences(
    GetThemePreferencesRequest request,
  ) async {
    final ({OpenfinThemePreferences preferences, OpenfinError? recoveryError})
    loadedState = await _loadPreferences();

    if (loadedState.recoveryError != null) {
      return ObjectResult<OpenfinThemePreferences>.success(
        actionType: request.actionType,
        status: ResultStatus.partialSuccess,
        data: loadedState.preferences,
        error: loadedState.recoveryError,
      );
    }

    return ObjectResult<OpenfinThemePreferences>.success(
      actionType: request.actionType,
      data: loadedState.preferences,
    );
  }

  @override
  Future<ObjectResult<OpenfinThemePreferences>> updateThemePreferences(
    UpdateThemePreferencesRequest request,
  ) async {
    if (!request.hasAnyChange) {
      return ObjectResult<OpenfinThemePreferences>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.emptyThemePreferencesUpdate,
          localizationKey:
              OpenfinErrorLocalizationKeys.emptyThemePreferencesUpdate,
          technicalMessage:
              'UpdateThemePreferencesRequest must specify at least one field '
              'to update.',
        ),
      );
    }

    // Validate all supplied accent color roles BEFORE mutating state or writing
    // to storage so partial invalid updates stay strictly atomic.
    final Map<String, int?> candidateRoleColors = <String, int?>{
      _primaryColorField: request.primaryColorValue,
      _secondaryColorField: request.secondaryColorValue,
      _tertiaryColorField: request.tertiaryColorValue,
    };
    for (final MapEntry<String, int?> colorEntry
        in candidateRoleColors.entries) {
      final int? candidateColorValue = colorEntry.value;
      if (candidateColorValue != null &&
          !OpenfinColorValidator.isValidOpaqueArgb(candidateColorValue)) {
        return ObjectResult<OpenfinThemePreferences>.failure(
          actionType: request.actionType,
          status: ResultStatus.validationError,
          error: OpenfinError(
            code: OpenfinErrorCodes.invalidAccentColor,
            localizationKey: OpenfinErrorLocalizationKeys.invalidAccentColor,
            technicalMessage:
                'Field "${colorEntry.key}" received invalid ARGB color value '
                '$candidateColorValue. Expected opaque 32-bit ARGB in range '
                '0xFF000000..0xFFFFFFFF.',
          ),
        );
      }
    }

    final ({OpenfinThemePreferences preferences, OpenfinError? recoveryError})
    loadedState = await _loadPreferences();
    final OpenfinThemePreferences currentPreferences = loadedState.preferences;

    final OpenfinAccentPalette updatedAccentPalette = currentPreferences
        .accentPalette
        .copyWith(
          primaryColorValue: request.primaryColorValue,
          secondaryColorValue: request.secondaryColorValue,
          tertiaryColorValue: request.tertiaryColorValue,
        );
    final OpenfinThemePreferences updatedPreferences = currentPreferences
        .copyWith(
          themeMode: request.themeMode,
          accentPalette: updatedAccentPalette,
          reducedTransparency: request.reducedTransparency,
        );

    return _persistPreferences(
      actionType: request.actionType,
      preferences: updatedPreferences,
    );
  }

  @override
  Future<ObjectResult<OpenfinThemePreferences>> updateReducedTransparency(
    UpdateReducedTransparencyRequest request,
  ) async {
    final ({OpenfinThemePreferences preferences, OpenfinError? recoveryError})
    loadedState = await _loadPreferences();
    final OpenfinThemePreferences updatedPreferences = loadedState.preferences
        .copyWith(reducedTransparency: request.reducedTransparency);

    return _persistPreferences(
      actionType: request.actionType,
      preferences: updatedPreferences,
    );
  }

  @override
  Future<ObjectResult<OpenfinThemePreferences>> resetThemePreferences(
    ResetThemePreferencesRequest request,
  ) async {
    final ({OpenfinThemePreferences preferences, OpenfinError? recoveryError})
    loadedState = await _loadPreferences();
    final OpenfinThemePreferences currentPreferences = loadedState.preferences;
    const OpenfinThemePreferences defaultPreferences =
        OpenfinThemePreferences.defaultPreferences;

    final OpenfinThemePreferences updatedPreferences = currentPreferences
        .copyWith(
          themeMode: request.resetThemeMode
              ? defaultPreferences.themeMode
              : currentPreferences.themeMode,
          accentPalette: request.resetAccentPalette
              ? defaultPreferences.accentPalette
              : currentPreferences.accentPalette,
          reducedTransparency: request.resetReducedTransparency
              ? defaultPreferences.reducedTransparency
              : currentPreferences.reducedTransparency,
        );

    return _persistPreferences(
      actionType: request.actionType,
      preferences: updatedPreferences,
    );
  }

  Future<ObjectResult<OpenfinThemePreferences>> _persistPreferences({
    required ResultActionType actionType,
    required OpenfinThemePreferences preferences,
  }) async {
    final Map<String, Object> serializedPayload = <String, Object>{
      _themeModeField: preferences.themeMode.name,
      _primaryColorField: preferences.accentPalette.primaryColorValue,
      _secondaryColorField: preferences.accentPalette.secondaryColorValue,
      _tertiaryColorField: preferences.accentPalette.tertiaryColorValue,
      _reducedTransparencyField: preferences.reducedTransparency,
    };

    try {
      await _keyValueStore.writeString(
        storageKey,
        jsonEncode(serializedPayload),
      );
      _cachedPreferences = preferences;
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<OpenfinThemePreferences>.failure(
        actionType: actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed,
          technicalMessage:
              'Failed to persist theme preferences to LocalKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<OpenfinThemePreferences>.success(
      actionType: actionType,
      data: preferences,
    );
  }

  Future<({OpenfinThemePreferences preferences, OpenfinError? recoveryError})>
  _loadPreferences() async {
    final OpenfinThemePreferences? cached = _cachedPreferences;
    if (cached != null) {
      return (preferences: cached, recoveryError: null);
    }

    String? rawPayload;
    try {
      rawPayload = await _keyValueStore.readString(storageKey);
    } on Object catch (caughtError, stackTrace) {
      _cachedPreferences = OpenfinThemePreferences.defaultPreferences;
      return (
        preferences: _cachedPreferences!,
        recoveryError: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Failed to read persisted theme preferences; restored defaults.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    if (rawPayload == null || rawPayload.trim().isEmpty) {
      _cachedPreferences = OpenfinThemePreferences.defaultPreferences;
      return (preferences: _cachedPreferences!, recoveryError: null);
    }

    try {
      final Object? decodedJson = jsonDecode(rawPayload);
      if (decodedJson is! Map<Object?, Object?>) {
        return _recoverCorruptedPreferences(
          'Persisted theme preferences payload was not a JSON object.',
        );
      }

      final OpenfinThemeMode? parsedMode = _parseThemeMode(
        decodedJson[_themeModeField],
      );
      final Object? primaryRaw = decodedJson[_primaryColorField];
      final Object? secondaryRaw = decodedJson[_secondaryColorField];
      final Object? tertiaryRaw = decodedJson[_tertiaryColorField];
      final Object? reducedTransparencyRaw =
          decodedJson[_reducedTransparencyField];

      if (parsedMode == null ||
          primaryRaw is! int ||
          secondaryRaw is! int ||
          tertiaryRaw is! int ||
          reducedTransparencyRaw is! bool ||
          !OpenfinColorValidator.isValidOpaqueArgb(primaryRaw) ||
          !OpenfinColorValidator.isValidOpaqueArgb(secondaryRaw) ||
          !OpenfinColorValidator.isValidOpaqueArgb(tertiaryRaw)) {
        return _recoverCorruptedPreferences(
          'Persisted theme preferences contained missing or invalid fields.',
        );
      }

      final OpenfinThemePreferences hydratedPreferences =
          OpenfinThemePreferences(
            themeMode: parsedMode,
            accentPalette: OpenfinAccentPalette(
              primaryColorValue: primaryRaw,
              secondaryColorValue: secondaryRaw,
              tertiaryColorValue: tertiaryRaw,
            ),
            reducedTransparency: reducedTransparencyRaw,
          );

      _cachedPreferences = hydratedPreferences;
      return (preferences: hydratedPreferences, recoveryError: null);
    } on Object catch (caughtError, stackTrace) {
      _cachedPreferences = OpenfinThemePreferences.defaultPreferences;
      return (
        preferences: _cachedPreferences!,
        recoveryError: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Persisted theme preferences JSON could not be decoded; restored '
              'defaults.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  ({OpenfinThemePreferences preferences, OpenfinError? recoveryError})
  _recoverCorruptedPreferences(String technicalMessage) {
    _cachedPreferences = OpenfinThemePreferences.defaultPreferences;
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

  static OpenfinThemeMode? _parseThemeMode(Object? rawValue) {
    if (rawValue is! String) {
      return null;
    }
    for (final OpenfinThemeMode mode in OpenfinThemeMode.values) {
      if (mode.name == rawValue) {
        return mode;
      }
    }
    return null;
  }
}
