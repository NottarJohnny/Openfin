import 'package:openfin_core/openfin_core.dart';

import 'generated/openfin_mobile_localizations.dart';

/// Maps structured `OpenfinError.localizationKey` values from `openfin_core`
/// into localized EN/FR copy from [OpenfinMobileLocalizations].
abstract final class OpenfinErrorMessageResolver {
  /// Returns the localized user-safe message corresponding to [error].
  static String resolve({
    required OpenfinMobileLocalizations localizations,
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
