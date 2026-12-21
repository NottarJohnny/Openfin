import 'dart:convert';

import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/constants/openfin_storage_keys.dart';
import '../../../domain/models/preferences/media_detail_display_preferences.dart';
import '../../../domain/requests/preferences/get_media_detail_preferences_request.dart';
import '../../../domain/requests/preferences/reset_media_detail_preferences_request.dart';
import '../../../domain/requests/preferences/update_media_detail_preferences_request.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_action_type.dart';
import '../../../domain/results/result_status.dart';
import '../../../domain/services/preferences/media_detail_preferences_service.dart';
import '../../../domain/services/storage/local_key_value_store.dart';

/// Persistent pure-Dart implementation of [MediaDetailPreferencesService]
/// backed by [LocalKeyValueStore].
///
/// Serializes all 13 metadata pill and credits visibility booleans into a
/// compact JSON object under [storageKey] and gracefully recovers to
/// [MediaDetailDisplayPreferences.defaults] if the stored payload is missing,
/// unreadable, or schema-corrupted.
final class PersistentMediaDetailPreferencesService
    implements MediaDetailPreferencesService {
  /// Creates a [PersistentMediaDetailPreferencesService].
  PersistentMediaDetailPreferencesService({
    required LocalKeyValueStore keyValueStore,
    this.storageKey = OpenfinStorageKeys.mediaDetailPreferences,
  }) : _keyValueStore = keyValueStore;

  static const String _showReleaseYearField = 'showReleaseYear';
  static const String _showRuntimeOrSeasonsField = 'showRuntimeOrSeasons';
  static const String _showRatingField = 'showRating';
  static const String _showContentRatingField = 'showContentRating';
  static const String _showStatusField = 'showStatus';
  static const String _showGenresField = 'showGenres';
  static const String _showVideoQualityField = 'showVideoQuality';
  static const String _showAudioQualityField = 'showAudioQuality';
  static const String _showAudioLanguagesField = 'showAudioLanguages';
  static const String _showSubtitleLanguagesField = 'showSubtitleLanguages';
  static const String _showCreditsCrewField = 'showCreditsCrew';
  static const String _showCreditsStudiosField = 'showCreditsStudios';
  static const String _showCreditsCastField = 'showCreditsCast';

  final LocalKeyValueStore _keyValueStore;

  /// Storage key used to persist JSON-encoded Media Detail preferences.
  final String storageKey;

  MediaDetailDisplayPreferences? _cachedPreferences;

  @override
  Future<ObjectResult<MediaDetailDisplayPreferences>> getMediaDetailPreferences(
    GetMediaDetailPreferencesRequest request,
  ) async {
    final ({
      MediaDetailDisplayPreferences preferences,
      OpenfinError? recoveryError,
    })
    loadedState = await _loadPreferences();

    if (loadedState.recoveryError != null) {
      return ObjectResult<MediaDetailDisplayPreferences>.success(
        actionType: request.actionType,
        status: ResultStatus.partialSuccess,
        data: loadedState.preferences,
        error: loadedState.recoveryError,
      );
    }

    return ObjectResult<MediaDetailDisplayPreferences>.success(
      actionType: request.actionType,
      data: loadedState.preferences,
    );
  }

  @override
  Future<ObjectResult<MediaDetailDisplayPreferences>>
  updateMediaDetailPreferences(
    UpdateMediaDetailPreferencesRequest request,
  ) async {
    if (!request.hasChanges) {
      return ObjectResult<MediaDetailDisplayPreferences>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.emptyMediaDetailPreferencesUpdate,
          localizationKey:
              OpenfinErrorLocalizationKeys.emptyMediaDetailPreferencesUpdate,
          technicalMessage:
              'UpdateMediaDetailPreferencesRequest must specify at least one '
              'pill visibility toggle to update.',
        ),
      );
    }

    final ({
      MediaDetailDisplayPreferences preferences,
      OpenfinError? recoveryError,
    })
    loadedState = await _loadPreferences();
    final MediaDetailDisplayPreferences updatedPreferences = loadedState
        .preferences
        .copyWith(
          showReleaseYear: request.showReleaseYear,
          showRuntimeOrSeasons: request.showRuntimeOrSeasons,
          showRating: request.showRating,
          showContentRating: request.showContentRating,
          showStatus: request.showStatus,
          showGenres: request.showGenres,
          showVideoQuality: request.showVideoQuality,
          showAudioQuality: request.showAudioQuality,
          showAudioLanguages: request.showAudioLanguages,
          showSubtitleLanguages: request.showSubtitleLanguages,
          showCreditsCrew: request.showCreditsCrew,
          showCreditsStudios: request.showCreditsStudios,
          showCreditsCast: request.showCreditsCast,
        );

    return _persistPreferences(
      actionType: request.actionType,
      preferences: updatedPreferences,
    );
  }

  @override
  Future<ObjectResult<MediaDetailDisplayPreferences>>
  resetMediaDetailPreferences(
    ResetMediaDetailPreferencesRequest request,
  ) async {
    return _persistPreferences(
      actionType: request.actionType,
      preferences: MediaDetailDisplayPreferences.defaults,
    );
  }

  Future<ObjectResult<MediaDetailDisplayPreferences>> _persistPreferences({
    required ResultActionType actionType,
    required MediaDetailDisplayPreferences preferences,
  }) async {
    final Map<String, Object> serializedPayload = <String, Object>{
      _showReleaseYearField: preferences.showReleaseYear,
      _showRuntimeOrSeasonsField: preferences.showRuntimeOrSeasons,
      _showRatingField: preferences.showRating,
      _showContentRatingField: preferences.showContentRating,
      _showStatusField: preferences.showStatus,
      _showGenresField: preferences.showGenres,
      _showVideoQualityField: preferences.showVideoQuality,
      _showAudioQualityField: preferences.showAudioQuality,
      _showAudioLanguagesField: preferences.showAudioLanguages,
      _showSubtitleLanguagesField: preferences.showSubtitleLanguages,
      _showCreditsCrewField: preferences.showCreditsCrew,
      _showCreditsStudiosField: preferences.showCreditsStudios,
      _showCreditsCastField: preferences.showCreditsCast,
    };

    try {
      await _keyValueStore.writeString(
        storageKey,
        jsonEncode(serializedPayload),
      );
      _cachedPreferences = preferences;
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<MediaDetailDisplayPreferences>.failure(
        actionType: actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed,
          technicalMessage:
              'Failed to persist Media Detail preferences to '
              'LocalKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<MediaDetailDisplayPreferences>.success(
      actionType: actionType,
      data: preferences,
    );
  }

  Future<
    ({MediaDetailDisplayPreferences preferences, OpenfinError? recoveryError})
  >
  _loadPreferences() async {
    final MediaDetailDisplayPreferences? cached = _cachedPreferences;
    if (cached != null) {
      return (preferences: cached, recoveryError: null);
    }

    String? rawPayload;
    try {
      rawPayload = await _keyValueStore.readString(storageKey);
    } on Object catch (caughtError, stackTrace) {
      _cachedPreferences = MediaDetailDisplayPreferences.defaults;
      return (
        preferences: _cachedPreferences!,
        recoveryError: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Failed to read persisted Media Detail preferences; restored '
              'defaults.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    if (rawPayload == null || rawPayload.trim().isEmpty) {
      _cachedPreferences = MediaDetailDisplayPreferences.defaults;
      return (preferences: _cachedPreferences!, recoveryError: null);
    }

    try {
      final Object? decodedJson = jsonDecode(rawPayload);
      if (decodedJson is! Map<Object?, Object?>) {
        return _recoverCorruptedPreferences(
          'Persisted Media Detail preferences payload was not a JSON object.',
        );
      }

      // WHY: Backward-compatible schema evolution for persisted v1 payloads
      // that only contain the original 10 pill keys — absent credit keys
      // (`showCreditsCrew`, `showCreditsStudios`, `showCreditsCast`) default
      // cleanly to `true`, while any present key holding a non-boolean value
      // signals payload corruption and triggers `partialSuccess` recovery.
      final bool? showReleaseYear = _parseOptionalBool(
        decodedJson,
        _showReleaseYearField,
      );
      final bool? showRuntimeOrSeasons = _parseOptionalBool(
        decodedJson,
        _showRuntimeOrSeasonsField,
      );
      final bool? showRating = _parseOptionalBool(
        decodedJson,
        _showRatingField,
      );
      final bool? showContentRating = _parseOptionalBool(
        decodedJson,
        _showContentRatingField,
      );
      final bool? showStatus = _parseOptionalBool(
        decodedJson,
        _showStatusField,
      );
      final bool? showGenres = _parseOptionalBool(
        decodedJson,
        _showGenresField,
      );
      final bool? showVideoQuality = _parseOptionalBool(
        decodedJson,
        _showVideoQualityField,
      );
      final bool? showAudioQuality = _parseOptionalBool(
        decodedJson,
        _showAudioQualityField,
      );
      final bool? showAudioLanguages = _parseOptionalBool(
        decodedJson,
        _showAudioLanguagesField,
      );
      final bool? showSubtitleLanguages = _parseOptionalBool(
        decodedJson,
        _showSubtitleLanguagesField,
      );
      final bool? showCreditsCrew = _parseOptionalBool(
        decodedJson,
        _showCreditsCrewField,
      );
      final bool? showCreditsStudios = _parseOptionalBool(
        decodedJson,
        _showCreditsStudiosField,
      );
      final bool? showCreditsCast = _parseOptionalBool(
        decodedJson,
        _showCreditsCastField,
      );

      if (showReleaseYear == null ||
          showRuntimeOrSeasons == null ||
          showRating == null ||
          showContentRating == null ||
          showStatus == null ||
          showGenres == null ||
          showVideoQuality == null ||
          showAudioQuality == null ||
          showAudioLanguages == null ||
          showSubtitleLanguages == null ||
          showCreditsCrew == null ||
          showCreditsStudios == null ||
          showCreditsCast == null) {
        return _recoverCorruptedPreferences(
          'Persisted Media Detail preferences contained invalid non-boolean '
          'toggle values.',
        );
      }

      final MediaDetailDisplayPreferences hydratedPreferences =
          MediaDetailDisplayPreferences(
            showReleaseYear: showReleaseYear,
            showRuntimeOrSeasons: showRuntimeOrSeasons,
            showRating: showRating,
            showContentRating: showContentRating,
            showStatus: showStatus,
            showGenres: showGenres,
            showVideoQuality: showVideoQuality,
            showAudioQuality: showAudioQuality,
            showAudioLanguages: showAudioLanguages,
            showSubtitleLanguages: showSubtitleLanguages,
            showCreditsCrew: showCreditsCrew,
            showCreditsStudios: showCreditsStudios,
            showCreditsCast: showCreditsCast,
          );

      _cachedPreferences = hydratedPreferences;
      return (preferences: hydratedPreferences, recoveryError: null);
    } on Object catch (caughtError, stackTrace) {
      _cachedPreferences = MediaDetailDisplayPreferences.defaults;
      return (
        preferences: _cachedPreferences!,
        recoveryError: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Persisted Media Detail preferences JSON could not be decoded; '
              'restored defaults.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Reads [fieldKey] from [decodedMap], returning `true` when absent (default
  /// enabled) and `null` when present with a non-boolean type to signal
  /// corruption.
  static bool? _parseOptionalBool(
    Map<Object?, Object?> decodedMap,
    String fieldKey,
  ) {
    if (!decodedMap.containsKey(fieldKey)) {
      return true;
    }
    final Object? rawValue = decodedMap[fieldKey];
    if (rawValue is bool) {
      return rawValue;
    }
    return null;
  }

  ({MediaDetailDisplayPreferences preferences, OpenfinError? recoveryError})
  _recoverCorruptedPreferences(String technicalMessage) {
    _cachedPreferences = MediaDetailDisplayPreferences.defaults;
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
