import '../../models/preferences/openfin_theme_preferences.dart';
import '../../requests/preferences/get_theme_preferences_request.dart';
import '../../requests/preferences/reset_theme_preferences_request.dart';
import '../../requests/preferences/update_reduced_transparency_request.dart';
import '../../requests/preferences/update_theme_preferences_request.dart';
import '../../results/object_result.dart';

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

  /// Updates the global Reduced Transparency accessibility preference described
  /// by [request] while preserving the active theme mode and accent palette.
  Future<ObjectResult<OpenfinThemePreferences>> updateReducedTransparency(
    UpdateReducedTransparencyRequest request,
  );

  /// Restores the theme mode, 3-role accent palette, and/or Reduced
  /// Transparency preference back to Openfin's defaults according to [request].
  Future<ObjectResult<OpenfinThemePreferences>> resetThemePreferences(
    ResetThemePreferencesRequest request,
  );
}
