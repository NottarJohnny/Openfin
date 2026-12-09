import 'package:openfin_core/openfin_core.dart';

import 'generated/feature_settings_localizations.dart';

/// Maps structured `OpenfinError.localizationKey` values to localized EN/FR
/// copy from [FeatureSettingsLocalizations].
abstract final class SettingsErrorMessageResolver {
  /// Resolves a user-safe localized error message for [error].
  static String resolve({
    required FeatureSettingsLocalizations localizations,
    required OpenfinError error,
  }) {
    return switch (error.localizationKey) {
      OpenfinErrorLocalizationKeys.invalidLocaleCode =>
        localizations.errorInvalidLocaleCode,
      OpenfinErrorLocalizationKeys.emptyThemePreferencesUpdate =>
        localizations.errorEmptyThemePreferencesUpdate,
      OpenfinErrorLocalizationKeys.invalidAccentColor =>
        localizations.errorInvalidAccentColor,
      OpenfinErrorLocalizationKeys.coreModuleCannotBeDisabled =>
        localizations.errorCoreModuleCannotBeDisabled,
      OpenfinErrorLocalizationKeys.featureFlagNotFound =>
        localizations.errorFeatureFlagNotFound,
      OpenfinErrorLocalizationKeys.preferencesStorageCorrupted =>
        localizations.errorPreferencesStorageCorrupted,
      OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed =>
        localizations.errorPreferencesStorageWriteFailed,
      OpenfinErrorLocalizationKeys.invalidServerUrl =>
        localizations.errorInvalidServerUrl,
      OpenfinErrorLocalizationKeys.invalidServerCredentials =>
        localizations.errorInvalidServerCredentials,
      OpenfinErrorLocalizationKeys.secureCredentialsCorrupted =>
        localizations.errorSecureCredentialsCorrupted,
      OpenfinErrorLocalizationKeys.secureStorageReadFailed =>
        localizations.errorSecureStorageReadFailed,
      OpenfinErrorLocalizationKeys.secureStorageWriteFailed =>
        localizations.errorSecureStorageWriteFailed,
      _ => localizations.errorUnexpected,
    };
  }
}
