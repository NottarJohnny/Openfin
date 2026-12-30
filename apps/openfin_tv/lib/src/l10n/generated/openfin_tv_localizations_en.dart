// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'openfin_tv_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class OpenfinTvLocalizationsEn extends OpenfinTvLocalizations {
  OpenfinTvLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Openfin';

  @override
  String get navigationRailSemanticsLabel => 'Primary navigation rail';

  @override
  String get dockDestinationCatalogue => 'Catalogue';

  @override
  String get dockDestinationLibrary => 'Library';

  @override
  String get dockDestinationSettings => 'Settings';

  @override
  String get modulePlayerName => 'Video Player';

  @override
  String dockDestinationSemantics(String label) {
    return '$label destination';
  }

  @override
  String get exitAppDialogTitle => 'Exit Openfin?';

  @override
  String get exitAppDialogMessage =>
      'Are you sure you want to close Openfin and return to the TV home screen?';

  @override
  String get exitAppDialogCancelAction => 'Cancel';

  @override
  String get exitAppDialogConfirmAction => 'Exit';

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
  String get errorFeatureFlagUnsupportedOnPlatform =>
      'This feature flag is not available on this platform.';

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
  String get errorInvalidNetworkTransportMode =>
      'The selected network transport mode is invalid.';

  @override
  String get errorWireguardInvalidConfigFormat =>
      'Invalid WireGuard configuration. Ensure both [Interface] and [Peer] sections are present.';

  @override
  String get errorWireguardInvalidPrivateKey =>
      'Client PrivateKey must be a valid 44-character base64 Curve25519 key.';

  @override
  String get errorWireguardInvalidPublicKey =>
      'Server PublicKey must be a valid 44-character base64 Curve25519 key.';

  @override
  String get errorWireguardDuplicateClientAndPeerKey =>
      'Server PublicKey cannot match your client key. Verify your [Interface] and [Peer] keys.';

  @override
  String get errorWireguardInvalidPresharedKey =>
      'PresharedKey must be a valid 44-character base64 key when provided.';

  @override
  String get errorWireguardInvalidAddressCidr =>
      'Enter at least one valid IPv4 or IPv6 CIDR tunnel address (e.g., 10.8.0.2/32).';

  @override
  String get errorWireguardInvalidDnsAddress =>
      'Tunnel DNS servers must be valid IPv4 or IPv6 address literals (e.g., 10.8.0.1).';

  @override
  String get errorWireguardInvalidMtu =>
      'MTU must be an integer between 1280 and 1500 bytes.';

  @override
  String get errorWireguardInvalidEndpoint =>
      'Peer Endpoint must be a valid host:port or [ipv6]:port with port 1–65535.';

  @override
  String get errorWireguardInvalidAllowedIps =>
      'AllowedIPs requires at least one valid IPv4 or IPv6 CIDR block (e.g., 10.8.0.0/24).';

  @override
  String get errorWireguardInvalidKeepalive =>
      'PersistentKeepalive must be between 0 and 65535 seconds.';

  @override
  String get errorWireguardProfileNotConfigured =>
      'No WireGuard profile is configured yet. Set up a tunnel in Network & VPN first.';

  @override
  String get errorWireguardNotConnected =>
      'WireGuard tunnel is not connected. Connect the tunnel or switch to Web mode.';

  @override
  String get errorWireguardHandshakeTimeout =>
      'WireGuard peer did not complete a cryptographic handshake in time. Verify your endpoint, keys, and UDP reachability.';

  @override
  String get errorWireguardNativeEngineUnavailable =>
      'The native WireGuard userspace engine is not bundled for this platform build. All VPN traffic remains blocked.';

  @override
  String get errorWireguardTunnelConnectionFailed =>
      'Unable to establish or proxy through the WireGuard tunnel. All server traffic remains safely blocked.';

  @override
  String get errorWireguardTunnelDnsResolutionFailed =>
      'Could not resolve the server hostname inside the WireGuard tunnel. Configure [Interface] DNS or use the server\'s private IP.';

  @override
  String get errorWireguardUnsupportedOnWeb =>
      'Embedded userspace WireGuard tunneling is unavailable in web browsers.';

  @override
  String get errorWireguardImportCancelled =>
      'WireGuard configuration import was cancelled.';

  @override
  String get errorWireguardImportFailed =>
      'Could not read the selected WireGuard configuration. Paste a valid UTF-8 .conf configuration or enter settings manually.';

  @override
  String get errorWireguardCameraPermissionDenied =>
      'Camera access is unavailable on this TV device. Paste a .conf configuration or enter settings manually.';

  @override
  String get errorWireguardQrScannerUnavailable =>
      'Camera QR scanning is unavailable on this TV device. Paste a .conf configuration or enter settings manually.';

  @override
  String get errorDisallowedVpnServerUrl =>
      'Enter a valid VPN Server URL (HTTPS, or private HTTP within RFC1918, CGNAT, IPv6 ULA, AllowedIPs, or tunnel DNS). Public cleartext HTTP is blocked.';

  @override
  String get errorMissingWebModeServerUrl =>
      'No Web Mode HTTPS URL is configured for this server. Edit Server URLs or switch to VPN mode.';

  @override
  String get errorMissingVpnModeServerUrl =>
      'No VPN Mode Server URL is configured for this server. Edit Server URLs to add one.';

  @override
  String get errorJellyfinQuickConnectDisabled =>
      'Quick Connect is disabled on this Jellyfin server. Enable it in the Jellyfin Dashboard or sign in with your password.';

  @override
  String get errorJellyfinQuickConnectExpired =>
      'The Jellyfin Quick Connect code expired before it was approved. Generate a new code and try again.';

  @override
  String get errorJellyfinQuickConnectFailed =>
      'Jellyfin Quick Connect could not complete sign-in. Try generating a new code or using password login.';

  @override
  String get errorCompanionOnboardingUnsupported =>
      'Phone Companion QR setup is not supported on this platform.';

  @override
  String get errorCompanionOnboardingNoLocalNetwork =>
      'Connect this device to a local Wi-Fi or Ethernet network (private LAN) before starting Phone Companion setup.';

  @override
  String get errorCompanionOnboardingServerStartFailed =>
      'Unable to start the local Phone Companion setup server. Check your local network connection and try again.';

  @override
  String get errorCompanionOnboardingSessionExpired =>
      'The Phone Companion pairing link expired. Generate a new QR code to retry.';

  @override
  String get errorCompanionOnboardingNetworkChanged =>
      'Your local network changed during pairing. Generate a new QR code to reconnect.';

  @override
  String get errorCompanionOnboardingInvalidPayload =>
      'The submitted configuration was empty or invalid. Review the highlighted fields on your phone.';

  @override
  String get errorUnexpected =>
      'An unexpected error occurred. Safe defaults remain active.';
}
