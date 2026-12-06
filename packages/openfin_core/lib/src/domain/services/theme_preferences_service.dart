import '../models/openfin_theme_preferences.dart';
import '../requests/get_theme_preferences_request.dart';
import '../requests/reset_theme_preferences_request.dart';
import '../requests/update_theme_preferences_request.dart';
import '../results/object_result.dart';

/// Pure-Dart domain service contract for reading, validating/updating, and
/// resetting Openfin's live appearance preferences.
abstract interface class ThemePreferencesService {
  /// Returns the currently active [OpenfinThemePreferences].
  Future<ObjectResult<OpenfinThemePreferences>> getThemePreferences(
    GetThemePreferencesRequest request,
  );

  /// Validates and applies the partial appearance update described by [request].
  ///
  /// Returns `ObjectResult.failure` with `ResultStatus.validationError` without
  /// modifying stored preferences if [request] has no changes or includes any
  /// invalid / non-opaque ARGB color integer.
  Future<ObjectResult<OpenfinThemePreferences>> updateThemePreferences(
    UpdateThemePreferencesRequest request,
  );

  /// Restores the theme mode and/or 3-role accent palette back to Openfin's
  /// defaults according to [request].
  Future<ObjectResult<OpenfinThemePreferences>> resetThemePreferences(
    ResetThemePreferencesRequest request,
  );
}
