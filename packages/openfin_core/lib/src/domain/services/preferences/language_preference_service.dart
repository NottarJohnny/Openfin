import '../../models/preferences/openfin_language_preference.dart';
import '../../requests/preferences/get_language_preference_request.dart';
import '../../requests/preferences/reset_language_preference_request.dart';
import '../../requests/preferences/update_language_preference_request.dart';
import '../../results/object_result.dart';

/// Pure-Dart domain service contract managing the user's persisted
/// [OpenfinLanguagePreference] (`System`, `English`, or `Français`).
abstract interface class LanguagePreferenceService {
  /// Reads the active [OpenfinLanguagePreference].
  ///
  /// Returns `ResultStatus.partialSuccess` with a structured `OpenfinError` if
  /// persisted storage was corrupted and `OpenfinLanguagePreference.system` was
  /// safely restored.
  Future<ObjectResult<OpenfinLanguagePreference>> getLanguagePreference(
    GetLanguagePreferenceRequest request,
  );

  /// Persists and returns the updated [OpenfinLanguagePreference].
  Future<ObjectResult<OpenfinLanguagePreference>> updateLanguagePreference(
    UpdateLanguagePreferenceRequest request,
  );

  /// Resets the persisted language preference back to
  /// [OpenfinLanguagePreference.system].
  Future<ObjectResult<OpenfinLanguagePreference>> resetLanguagePreference(
    ResetLanguagePreferenceRequest request,
  );
}
