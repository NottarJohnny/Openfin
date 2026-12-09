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
      OpenfinErrorLocalizationKeys.insecureHttpUrlRejected =>
        localizations.errorInsecureHttpUrlRejected,
      OpenfinErrorLocalizationKeys.seerrServerNotInitialized =>
        localizations.errorSeerrServerNotInitialized,
      OpenfinErrorLocalizationKeys.seerrLocalLoginDisabled =>
        localizations.errorSeerrLocalLoginDisabled,
      OpenfinErrorLocalizationKeys.seerrJellyfinLoginUnavailable =>
        localizations.errorSeerrJellyfinLoginUnavailable,
      OpenfinErrorLocalizationKeys.seerrInvalidCredentials =>
        localizations.errorSeerrInvalidCredentials,
      OpenfinErrorLocalizationKeys.seerrMissingSessionCookie =>
        localizations.errorSeerrMissingSessionCookie,
      OpenfinErrorLocalizationKeys.seerrSessionExpired =>
        localizations.errorSeerrSessionExpired,
      OpenfinErrorLocalizationKeys.seerrInsufficientPermissions =>
        localizations.errorSeerrInsufficientPermissions,
      OpenfinErrorLocalizationKeys.seerrServerUnreachable =>
        localizations.errorSeerrServerUnreachable,
      OpenfinErrorLocalizationKeys.seerrServerTimeout =>
        localizations.errorSeerrServerTimeout,
      OpenfinErrorLocalizationKeys.seerrTlsCertificateError =>
        localizations.errorSeerrTlsCertificateError,
      OpenfinErrorLocalizationKeys.seerrUnexpectedResponse =>
        localizations.errorSeerrUnexpectedResponse,
      OpenfinErrorLocalizationKeys.seerrConnectorNotConfigured =>
        localizations.errorSeerrConnectorNotConfigured,
      OpenfinErrorLocalizationKeys.jellyfinServerNotInitialized =>
        localizations.errorJellyfinServerNotInitialized,
      OpenfinErrorLocalizationKeys.jellyfinInvalidCredentials =>
        localizations.errorJellyfinInvalidCredentials,
      OpenfinErrorLocalizationKeys.jellyfinMissingAccessToken =>
        localizations.errorJellyfinMissingAccessToken,
      OpenfinErrorLocalizationKeys.jellyfinSessionExpired =>
        localizations.errorJellyfinSessionExpired,
      OpenfinErrorLocalizationKeys.jellyfinInsufficientPermissions =>
        localizations.errorJellyfinInsufficientPermissions,
      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable =>
        localizations.errorJellyfinServerUnreachable,
      OpenfinErrorLocalizationKeys.jellyfinServerTimeout =>
        localizations.errorJellyfinServerTimeout,
      OpenfinErrorLocalizationKeys.jellyfinTlsCertificateError =>
        localizations.errorJellyfinTlsCertificateError,
      OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse =>
        localizations.errorJellyfinUnexpectedResponse,
      OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured =>
        localizations.errorJellyfinConnectorNotConfigured,
      OpenfinErrorLocalizationKeys.invalidComponentSlotId =>
        localizations.errorInvalidComponentSlotId,
      OpenfinErrorLocalizationKeys.invalidComponentVariantId =>
        localizations.errorInvalidComponentVariantId,
      _ => localizations.errorUnexpected,
    };
  }
}
