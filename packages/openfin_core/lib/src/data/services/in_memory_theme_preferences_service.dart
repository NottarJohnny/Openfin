import '../../domain/constants/openfin_error_codes.dart';
import '../../domain/constants/openfin_error_localization_keys.dart';
import '../../domain/models/openfin_accent_palette.dart';
import '../../domain/models/openfin_color_validator.dart';
import '../../domain/models/openfin_theme_preferences.dart';
import '../../domain/requests/get_theme_preferences_request.dart';
import '../../domain/requests/reset_theme_preferences_request.dart';
import '../../domain/requests/update_theme_preferences_request.dart';
import '../../domain/results/object_result.dart';
import '../../domain/results/openfin_error.dart';
import '../../domain/results/result_status.dart';
import '../../domain/services/theme_preferences_service.dart';

/// Pure-Dart, offline in-memory implementation of [ThemePreferencesService].
///
/// Enforces an atomic validation-before-mutation invariant so invalid color
/// values or empty update requests always return structured validation failures
/// without corrupting the last valid [OpenfinThemePreferences].
final class InMemoryThemePreferencesService implements ThemePreferencesService {
  /// Creates an [InMemoryThemePreferencesService] seeded with
  /// [initialPreferences] (defaults to
  /// [OpenfinThemePreferences.defaultPreferences]).
  InMemoryThemePreferencesService({
    OpenfinThemePreferences initialPreferences =
        OpenfinThemePreferences.defaultPreferences,
  }) : _currentPreferences = initialPreferences;

  OpenfinThemePreferences _currentPreferences;

  @override
  Future<ObjectResult<OpenfinThemePreferences>> getThemePreferences(
    GetThemePreferencesRequest request,
  ) async {
    return ObjectResult<OpenfinThemePreferences>.success(
      actionType: request.actionType,
      data: _currentPreferences,
    );
  }

  @override
  Future<ObjectResult<OpenfinThemePreferences>> updateThemePreferences(
    UpdateThemePreferencesRequest request,
  ) async {
    // Reject no-op updates explicitly so caller bugs (forgetting to pass a
    // theme mode or accent color role) surface immediately as validation errors.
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

    // Validate every supplied accent color BEFORE mutating `_currentPreferences`
    // so multi-field updates are strictly atomic: if any single role fails
    // opaque 32-bit ARGB validation, none of the fields are applied and the
    // previous valid theme remains intact.
    final Map<String, int?> candidateRoleColors = <String, int?>{
      'primaryColorValue': request.primaryColorValue,
      'secondaryColorValue': request.secondaryColorValue,
      'tertiaryColorValue': request.tertiaryColorValue,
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

    // All inputs passed validation; compute and commit the next immutable state.
    final OpenfinAccentPalette updatedAccentPalette = _currentPreferences
        .accentPalette
        .copyWith(
          primaryColorValue: request.primaryColorValue,
          secondaryColorValue: request.secondaryColorValue,
          tertiaryColorValue: request.tertiaryColorValue,
        );

    _currentPreferences = _currentPreferences.copyWith(
      themeMode: request.themeMode,
      accentPalette: updatedAccentPalette,
    );

    return ObjectResult<OpenfinThemePreferences>.success(
      actionType: request.actionType,
      data: _currentPreferences,
    );
  }

  @override
  Future<ObjectResult<OpenfinThemePreferences>> resetThemePreferences(
    ResetThemePreferencesRequest request,
  ) async {
    const OpenfinThemePreferences defaultPreferences =
        OpenfinThemePreferences.defaultPreferences;

    _currentPreferences = _currentPreferences.copyWith(
      themeMode: request.resetThemeMode
          ? defaultPreferences.themeMode
          : _currentPreferences.themeMode,
      accentPalette: request.resetAccentPalette
          ? defaultPreferences.accentPalette
          : _currentPreferences.accentPalette,
    );

    return ObjectResult<OpenfinThemePreferences>.success(
      actionType: request.actionType,
      data: _currentPreferences,
    );
  }
}
