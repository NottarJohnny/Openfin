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
      OpenfinErrorLocalizationKeys.featureFlagUnsupportedOnPlatform =>
        localizations.errorFeatureFlagUnsupportedOnPlatform,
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
      OpenfinErrorLocalizationKeys.jellyfinQuickConnectDisabled =>
        localizations.errorJellyfinQuickConnectDisabled,
      OpenfinErrorLocalizationKeys.jellyfinQuickConnectExpired =>
        localizations.errorJellyfinQuickConnectExpired,
      OpenfinErrorLocalizationKeys.jellyfinQuickConnectFailed =>
        localizations.errorJellyfinQuickConnectFailed,
      OpenfinErrorLocalizationKeys.companionOnboardingUnsupported =>
        localizations.errorCompanionOnboardingUnsupported,
      OpenfinErrorLocalizationKeys.companionOnboardingNoLocalNetwork =>
        localizations.errorCompanionOnboardingNoLocalNetwork,
      OpenfinErrorLocalizationKeys.companionOnboardingServerStartFailed =>
        localizations.errorCompanionOnboardingServerStartFailed,
      OpenfinErrorLocalizationKeys.companionOnboardingSessionExpired =>
        localizations.errorCompanionOnboardingSessionExpired,
      OpenfinErrorLocalizationKeys.companionOnboardingNetworkChanged =>
        localizations.errorCompanionOnboardingNetworkChanged,
      OpenfinErrorLocalizationKeys.companionOnboardingInvalidPayload =>
        localizations.errorCompanionOnboardingInvalidPayload,
      OpenfinErrorLocalizationKeys.invalidComponentSlotId =>
        localizations.errorInvalidComponentSlotId,
      OpenfinErrorLocalizationKeys.invalidComponentVariantId =>
        localizations.errorInvalidComponentVariantId,
      OpenfinErrorLocalizationKeys.invalidNetworkTransportMode =>
        localizations.errorInvalidNetworkTransportMode,
      OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat =>
        localizations.errorWireguardInvalidConfigFormat,
      OpenfinErrorLocalizationKeys.wireguardInvalidPrivateKey =>
        localizations.errorWireguardInvalidPrivateKey,
      OpenfinErrorLocalizationKeys.wireguardInvalidPublicKey =>
        localizations.errorWireguardInvalidPublicKey,
      OpenfinErrorLocalizationKeys.wireguardDuplicateClientAndPeerKey =>
        localizations.errorWireguardDuplicateClientAndPeerKey,
      OpenfinErrorLocalizationKeys.wireguardInvalidPresharedKey =>
        localizations.errorWireguardInvalidPresharedKey,
      OpenfinErrorLocalizationKeys.wireguardInvalidAddressCidr =>
        localizations.errorWireguardInvalidAddressCidr,
      OpenfinErrorLocalizationKeys.wireguardInvalidDnsAddress =>
        localizations.errorWireguardInvalidDnsAddress,
      OpenfinErrorLocalizationKeys.wireguardInvalidMtu =>
        localizations.errorWireguardInvalidMtu,
      OpenfinErrorLocalizationKeys.wireguardInvalidEndpoint =>
        localizations.errorWireguardInvalidEndpoint,
      OpenfinErrorLocalizationKeys.wireguardInvalidAllowedIps =>
        localizations.errorWireguardInvalidAllowedIps,
      OpenfinErrorLocalizationKeys.wireguardInvalidKeepalive =>
        localizations.errorWireguardInvalidKeepalive,
      OpenfinErrorLocalizationKeys.wireguardProfileNotConfigured =>
        localizations.errorWireguardProfileNotConfigured,
      OpenfinErrorLocalizationKeys.wireguardNotConnected =>
        localizations.errorWireguardNotConnected,
      OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout =>
        localizations.errorWireguardHandshakeTimeout,
      OpenfinErrorLocalizationKeys.wireguardNativeEngineUnavailable =>
        localizations.errorWireguardNativeEngineUnavailable,
      OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed =>
        localizations.errorWireguardTunnelConnectionFailed,
      OpenfinErrorLocalizationKeys.wireguardTunnelDnsResolutionFailed =>
        localizations.errorWireguardTunnelDnsResolutionFailed,
      OpenfinErrorLocalizationKeys.wireguardUnsupportedOnWeb =>
        localizations.errorWireguardUnsupportedOnWeb,
      OpenfinErrorLocalizationKeys.wireguardImportCancelled =>
        localizations.errorWireguardImportCancelled,
      OpenfinErrorLocalizationKeys.wireguardImportFailed =>
        localizations.errorWireguardImportFailed,
      OpenfinErrorLocalizationKeys.wireguardCameraPermissionDenied =>
        localizations.errorWireguardCameraPermissionDenied,
      OpenfinErrorLocalizationKeys.wireguardQrScannerUnavailable =>
        localizations.errorWireguardQrScannerUnavailable,
      OpenfinErrorLocalizationKeys.disallowedVpnServerUrl =>
        localizations.errorDisallowedVpnServerUrl,
      OpenfinErrorLocalizationKeys.missingWebModeServerUrl =>
        localizations.errorMissingWebModeServerUrl,
      OpenfinErrorLocalizationKeys.missingVpnModeServerUrl =>
        localizations.errorMissingVpnModeServerUrl,
      OpenfinErrorLocalizationKeys.playerCastVpnRelayNoLocalNetwork =>
        localizations.errorPlayerCastVpnRelayNoLocalNetwork,
      OpenfinErrorLocalizationKeys.playerCastVpnRelayUnavailable =>
        localizations.errorPlayerCastVpnRelayUnavailable,
      OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed =>
        localizations.errorPlayerCastVpnRelayStartFailed,
      OpenfinErrorLocalizationKeys.playerCastVpnRelayForegroundServiceFailed =>
        localizations.errorPlayerCastVpnRelayForegroundServiceFailed,
      _ => localizations.errorUnexpected,
    };
  }
}
