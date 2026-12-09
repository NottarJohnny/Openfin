import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/constants/openfin_storage_keys.dart';
import '../../../domain/models/preferences/openfin_language_preference.dart';
import '../../../domain/requests/preferences/get_language_preference_request.dart';
import '../../../domain/requests/preferences/reset_language_preference_request.dart';
import '../../../domain/requests/preferences/update_language_preference_request.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_status.dart';
import '../../../domain/services/preferences/language_preference_service.dart';
import '../../../domain/services/storage/local_key_value_store.dart';

/// Persistent pure-Dart implementation of [LanguagePreferenceService] backed by
/// [LocalKeyValueStore].
///
/// Recovers safely to [OpenfinLanguagePreference.system] with
/// `ResultStatus.partialSuccess` whenever persisted data is unreadable or
/// unrecognized so startup is never blocked.
final class PersistentLanguagePreferenceService
    implements LanguagePreferenceService {
  /// Creates a [PersistentLanguagePreferenceService].
  PersistentLanguagePreferenceService({
    required LocalKeyValueStore keyValueStore,
    this.storageKey = OpenfinStorageKeys.languagePreference,
  }) : _keyValueStore = keyValueStore;

  final LocalKeyValueStore _keyValueStore;

  /// Storage key used to persist the active language preference.
  final String storageKey;

  @override
  Future<ObjectResult<OpenfinLanguagePreference>> getLanguagePreference(
    GetLanguagePreferenceRequest request,
  ) async {
    String? rawValue;
    try {
      rawValue = await _keyValueStore.readString(storageKey);
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<OpenfinLanguagePreference>.success(
        actionType: request.actionType,
        status: ResultStatus.partialSuccess,
        data: OpenfinLanguagePreference.system,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Failed to read persisted language preference; defaulted to '
              'system.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    if (rawValue == null || rawValue.trim().isEmpty) {
      return ObjectResult<OpenfinLanguagePreference>.success(
        actionType: request.actionType,
        data: OpenfinLanguagePreference.system,
      );
    }

    final OpenfinLanguagePreference? parsedPreference =
        OpenfinLanguagePreference.tryFromStorageValue(rawValue);
    if (parsedPreference == null) {
      return ObjectResult<OpenfinLanguagePreference>.success(
        actionType: request.actionType,
        status: ResultStatus.partialSuccess,
        data: OpenfinLanguagePreference.system,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Unrecognized persisted language preference "$rawValue"; '
              'defaulted to system.',
        ),
      );
    }

    return ObjectResult<OpenfinLanguagePreference>.success(
      actionType: request.actionType,
      data: parsedPreference,
    );
  }

  @override
  Future<ObjectResult<OpenfinLanguagePreference>> updateLanguagePreference(
    UpdateLanguagePreferenceRequest request,
  ) async {
    try {
      await _keyValueStore.writeString(
        storageKey,
        request.languagePreference.storageValue,
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<OpenfinLanguagePreference>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed,
          technicalMessage:
              'Failed to persist language preference '
              '"${request.languagePreference.storageValue}".',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<OpenfinLanguagePreference>.success(
      actionType: request.actionType,
      data: request.languagePreference,
    );
  }

  @override
  Future<ObjectResult<OpenfinLanguagePreference>> resetLanguagePreference(
    ResetLanguagePreferenceRequest request,
  ) async {
    try {
      await _keyValueStore.remove(storageKey);
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<OpenfinLanguagePreference>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed,
          technicalMessage:
              'Failed to clear persisted language preference from storage.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<OpenfinLanguagePreference>.success(
      actionType: request.actionType,
      data: OpenfinLanguagePreference.system,
    );
  }
}
