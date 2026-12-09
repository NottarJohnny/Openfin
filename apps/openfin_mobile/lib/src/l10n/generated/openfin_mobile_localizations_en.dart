// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'openfin_mobile_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class OpenfinMobileLocalizationsEn extends OpenfinMobileLocalizations {
  OpenfinMobileLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Openfin';

  @override
  String get dockDestinationCatalogue => 'Catalogue';

  @override
  String get dockDestinationMovies => 'Movies';

  @override
  String get dockDestinationSeries => 'Series';

  @override
  String get dockDestinationSettings => 'Settings';

  @override
  String dockDestinationSemantics(String label) {
    return '$label tab';
  }

  @override
  String get integrationNameJellyfin => 'Jellyfin';

  @override
  String get integrationNameSeerr => 'Seerr';

  @override
  String unconfiguredServerTitle(String integrationName) {
    return '$integrationName Server Not Configured';
  }

  @override
  String unconfiguredServerMessage(String moduleName, String integrationName) {
    return '$moduleName requires a connected $integrationName server. Configure your connection in Settings to unlock this module.';
  }

  @override
  String get unconfiguredServerActionButton => 'Configure in Settings';

  @override
  String get catalogueConnectingBadge => 'Connecting…';

  @override
  String get catalogueConnectingTitle => 'Restoring Seerr Session';

  @override
  String get catalogueConnectingMessage =>
      'Checking your saved Seerr connection over HTTPS…';

  @override
  String get catalogueConnectedBadge => 'Connected';

  @override
  String get catalogueConnectedTitle => 'Seerr Connected';

  @override
  String get catalogueConnectedMessage =>
      'Your Seerr server is connected and ready for Catalogue discovery and media requests.';

  @override
  String get catalogueConnectedManageAction => 'Manage in Settings';

  @override
  String get catalogueSessionExpiredBadge => 'Session Expired';

  @override
  String get catalogueSessionExpiredTitle => 'Seerr Session Expired';

  @override
  String get catalogueSessionExpiredMessage =>
      'Your Seerr session is no longer valid. Reconnect in Settings to restore Catalogue access.';

  @override
  String get catalogueSessionExpiredAction => 'Reconnect in Settings';

  @override
  String get catalogueOfflineBadge => 'Offline';

  @override
  String get catalogueOfflineTitle => 'Seerr Server Offline';

  @override
  String catalogueOfflineMessage(String serverUrl) {
    return 'Could not reach $serverUrl. Your saved session is preserved.';
  }

  @override
  String get catalogueOfflineRetryAction => 'Retry';

  @override
  String get catalogueOpenSettingsAction => 'Open Integrations Settings';

  @override
  String get catalogueVaultErrorBadge => 'Keyring Error';

  @override
  String get catalogueVaultErrorTitle => 'Encrypted Keyring Unavailable';

  @override
  String get catalogueMetadataServerLabel => 'Server';

  @override
  String get catalogueMetadataUserLabel => 'Account';

  @override
  String get catalogueMetadataVersionLabel => 'Version';

  @override
  String get jellyfinConnectingBadge => 'Connecting…';

  @override
  String get jellyfinConnectingTitle => 'Restoring Jellyfin Session';

  @override
  String get jellyfinConnectingMessage =>
      'Checking your saved Jellyfin connection over HTTPS…';

  @override
  String get jellyfinConnectedBadge => 'Connected';

  @override
  String get jellyfinConnectedTitle => 'Jellyfin Connected';

  @override
  String jellyfinConnectedMessage(String moduleName) {
    return 'Your Jellyfin server is connected and ready for $moduleName library browsing.';
  }

  @override
  String get jellyfinConnectedManageAction => 'Manage in Settings';

  @override
  String get jellyfinSessionExpiredBadge => 'Session Expired';

  @override
  String get jellyfinSessionExpiredTitle => 'Jellyfin Session Expired';

  @override
  String jellyfinSessionExpiredMessage(String moduleName) {
    return 'Your Jellyfin session is no longer valid. Reconnect in Settings to restore $moduleName access.';
  }

  @override
  String get jellyfinSessionExpiredAction => 'Reconnect in Settings';

  @override
  String get jellyfinOfflineBadge => 'Offline';

  @override
  String get jellyfinOfflineTitle => 'Jellyfin Server Offline';

  @override
  String jellyfinOfflineMessage(String serverUrl) {
    return 'Could not reach $serverUrl. Your saved session is preserved.';
  }

  @override
  String get jellyfinOfflineRetryAction => 'Retry';

  @override
  String get jellyfinOpenSettingsAction => 'Open Integrations Settings';

  @override
  String get jellyfinVaultErrorBadge => 'Keyring Error';

  @override
  String get jellyfinVaultErrorTitle => 'Encrypted Keyring Unavailable';

  @override
  String get jellyfinMetadataServerNameLabel => 'Server Name';

  @override
  String get jellyfinMetadataServerUrlLabel => 'Server URL';

  @override
  String get jellyfinMetadataUserLabel => 'Account';

  @override
  String get jellyfinMetadataVersionLabel => 'Version';

  @override
  String get moduleErrorFallbackTitle => 'Module unavailable';

  @override
  String get moduleErrorFallbackMessage =>
      'This module encountered an unexpected error and was safely isolated from the rest of Openfin.';

  @override
  String get moduleErrorRetryButton => 'Retry';

  @override
  String get errorBannerTitle => 'Unable to complete action';

  @override
  String get errorBannerDismissButton => 'Dismiss';

  @override
  String get errorInvalidLocaleCode => 'The requested language tag is invalid.';

  @override
  String get errorEmptyThemePreferencesUpdate =>
      'No appearance changes were provided.';

  @override
  String get errorInvalidAccentColor =>
      'Selected accent color is invalid. Previous appearance was preserved.';

  @override
  String get errorCoreModuleCannotBeDisabled =>
      'Settings is a core module and cannot be disabled.';

  @override
  String get errorFeatureFlagNotFound =>
      'The requested feature flag could not be found.';

  @override
  String get errorPreferencesStorageCorrupted =>
      'Some saved local preferences were corrupted and have been restored to safe defaults.';

  @override
  String get errorPreferencesStorageWriteFailed =>
      'Unable to save your preference locally. Your previous setting remains active.';

  @override
  String get errorInvalidServerUrl =>
      'Enter a valid HTTPS server URL (https://...). Unencrypted HTTP connections are not permitted.';

  @override
  String get errorInvalidServerCredentials =>
      'Server credentials are incomplete. Check the required account and token fields.';

  @override
  String get errorSecureCredentialsCorrupted =>
      'Saved server session credentials were corrupted. Please sign in again.';

  @override
  String get errorSecureStorageReadFailed =>
      'Unable to read encrypted credentials from the system keyring. Unlock your device storage and try again.';

  @override
  String get errorSecureStorageWriteFailed =>
      'Unable to save encrypted credentials to the system keyring. No secrets were written to local storage.';

  @override
  String get errorInsecureHttpUrlRejected =>
      'Unencrypted http:// URLs are blocked for security. Use https:// (or omit the scheme to connect over HTTPS).';

  @override
  String get errorSeerrServerNotInitialized =>
      'This Seerr server has not completed its initial setup yet. Finish server setup on your host first.';

  @override
  String get errorSeerrLocalLoginDisabled =>
      'Local account sign-in is disabled on this Seerr server. Switch to Jellyfin Account sign-in.';

  @override
  String get errorSeerrJellyfinLoginUnavailable =>
      'Jellyfin account sign-in is not configured on this Seerr server. Try Local Account sign-in instead.';

  @override
  String get errorSeerrInvalidCredentials =>
      'Invalid username, email, or password. Check your credentials and try again.';

  @override
  String get errorSeerrMissingSessionCookie =>
      'Seerr accepted sign-in but did not return a session cookie. Check your reverse proxy cookie headers.';

  @override
  String get errorSeerrSessionExpired =>
      'Your Seerr session has expired. Sign in again to restore access.';

  @override
  String get errorSeerrInsufficientPermissions =>
      'Your Seerr account does not have permission for this action.';

  @override
  String get errorSeerrServerUnreachable =>
      'Unable to reach the Seerr server. Check your network connection and server address.';

  @override
  String get errorSeerrServerTimeout =>
      'The Seerr server took too long to respond. Try again in a moment.';

  @override
  String get errorSeerrTlsCertificateError =>
      'Secure TLS connection failed. Verify your Seerr server has a valid trusted HTTPS certificate.';

  @override
  String get errorSeerrUnexpectedResponse =>
      'The Seerr server returned an unexpected response. Verify the server URL and version.';

  @override
  String get errorSeerrConnectorNotConfigured =>
      'Seerr connector is not initialized in this app build.';

  @override
  String get errorJellyfinServerNotInitialized =>
      'This Jellyfin server has not completed its initial setup wizard yet. Finish server setup on your host first.';

  @override
  String get errorJellyfinInvalidCredentials =>
      'Invalid username or password. Check your Jellyfin credentials and try again.';

  @override
  String get errorJellyfinMissingAccessToken =>
      'Jellyfin accepted sign-in but did not return an access token. Check your server and reverse proxy configuration.';

  @override
  String get errorJellyfinSessionExpired =>
      'Your Jellyfin session has expired. Sign in again to restore access.';

  @override
  String get errorJellyfinInsufficientPermissions =>
      'Your Jellyfin account is disabled or does not have permission for this action.';

  @override
  String get errorJellyfinServerUnreachable =>
      'Unable to reach the Jellyfin server. Check your network connection and server address.';

  @override
  String get errorJellyfinServerTimeout =>
      'The Jellyfin server took too long to respond. Try again in a moment.';

  @override
  String get errorJellyfinTlsCertificateError =>
      'Secure TLS connection failed. Verify your Jellyfin server has a valid trusted HTTPS certificate.';

  @override
  String get errorJellyfinUnexpectedResponse =>
      'The Jellyfin server returned an unexpected response. Verify the server URL and version.';

  @override
  String get errorJellyfinConnectorNotConfigured =>
      'Jellyfin connector is not initialized in this app build.';

  @override
  String get errorInvalidComponentSlotId =>
      'The selected UI component slot identifier is invalid.';

  @override
  String get errorInvalidComponentVariantId =>
      'The selected UI component variant identifier is invalid.';

  @override
  String get errorUnexpected =>
      'An unexpected error occurred. Safe defaults remain active.';
}
