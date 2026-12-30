import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'openfin_mobile_localizations_en.dart';
import 'openfin_mobile_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of OpenfinMobileLocalizations
/// returned by `OpenfinMobileLocalizations.of(context)`.
///
/// Applications need to include `OpenfinMobileLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/openfin_mobile_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: OpenfinMobileLocalizations.localizationsDelegates,
///   supportedLocales: OpenfinMobileLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the OpenfinMobileLocalizations.supportedLocales
/// property.
abstract class OpenfinMobileLocalizations {
  OpenfinMobileLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static OpenfinMobileLocalizations of(BuildContext context) {
    return Localizations.of<OpenfinMobileLocalizations>(
      context,
      OpenfinMobileLocalizations,
    )!;
  }

  static const LocalizationsDelegate<OpenfinMobileLocalizations> delegate =
      _OpenfinMobileLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// Application display title shown in OS switchers and window bars.
  ///
  /// In en, this message translates to:
  /// **'Openfin'**
  String get appTitle;

  /// Floating Glass Dock label for the Catalogue module.
  ///
  /// In en, this message translates to:
  /// **'Catalogue'**
  String get dockDestinationCatalogue;

  /// Floating Glass Dock label for the unified Jellyfin Library module.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get dockDestinationLibrary;

  /// Floating Glass Dock label for the Settings module.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get dockDestinationSettings;

  /// Localized display name for the fullscreen Video Player module.
  ///
  /// In en, this message translates to:
  /// **'Video Player'**
  String get modulePlayerName;

  /// Accessibility label for a Floating Glass Dock destination.
  ///
  /// In en, this message translates to:
  /// **'{label} tab'**
  String dockDestinationSemantics(String label);

  /// Display name for the Jellyfin media server integration.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin'**
  String get integrationNameJellyfin;

  /// Display name for the Seerr discovery and request server integration.
  ///
  /// In en, this message translates to:
  /// **'Seerr'**
  String get integrationNameSeerr;

  /// Empty-state title shown when a media module's required server integration is not configured.
  ///
  /// In en, this message translates to:
  /// **'{integrationName} Server Not Configured'**
  String unconfiguredServerTitle(String integrationName);

  /// Empty-state description explaining which integration is required by the active module.
  ///
  /// In en, this message translates to:
  /// **'{moduleName} requires a connected {integrationName} server. Configure your connection in Settings to unlock this module.'**
  String unconfiguredServerMessage(String moduleName, String integrationName);

  /// Primary CTA button navigating directly to Settings -> Integrations.
  ///
  /// In en, this message translates to:
  /// **'Configure in Settings'**
  String get unconfiguredServerActionButton;

  /// Status badge shown in Catalogue while restoring a saved Seerr session.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get catalogueConnectingBadge;

  /// Heading shown in Catalogue while verifying a persisted Seerr session.
  ///
  /// In en, this message translates to:
  /// **'Restoring Seerr Session'**
  String get catalogueConnectingTitle;

  /// Body message shown in Catalogue while verifying a persisted Seerr session.
  ///
  /// In en, this message translates to:
  /// **'Checking your saved Seerr connection over HTTPS…'**
  String get catalogueConnectingMessage;

  /// Status badge shown in Catalogue when Seerr is connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get catalogueConnectedBadge;

  /// Heading shown in Catalogue when Seerr is connected and ready.
  ///
  /// In en, this message translates to:
  /// **'Seerr Connected'**
  String get catalogueConnectedTitle;

  /// Body message shown in Catalogue when Seerr is connected.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr server is connected and ready for Catalogue discovery and media requests.'**
  String get catalogueConnectedMessage;

  /// Secondary CTA navigating from connected Catalogue state to Settings -> Integrations.
  ///
  /// In en, this message translates to:
  /// **'Manage in Settings'**
  String get catalogueConnectedManageAction;

  /// Status badge shown in Catalogue when the persisted Seerr session returned 401.
  ///
  /// In en, this message translates to:
  /// **'Session Expired'**
  String get catalogueSessionExpiredBadge;

  /// Heading shown in Catalogue when the persisted Seerr session expired.
  ///
  /// In en, this message translates to:
  /// **'Seerr Session Expired'**
  String get catalogueSessionExpiredTitle;

  /// Body message shown in Catalogue when the persisted Seerr session expired.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr session is no longer valid. Reconnect in Settings to restore Catalogue access.'**
  String get catalogueSessionExpiredMessage;

  /// Primary CTA navigating from expired Catalogue state to Settings -> Integrations.
  ///
  /// In en, this message translates to:
  /// **'Reconnect in Settings'**
  String get catalogueSessionExpiredAction;

  /// Status badge shown in Catalogue when the configured Seerr server is unreachable.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get catalogueOfflineBadge;

  /// Heading shown in Catalogue when the configured Seerr server is unreachable.
  ///
  /// In en, this message translates to:
  /// **'Seerr Server Offline'**
  String get catalogueOfflineTitle;

  /// Body message shown in Catalogue when the configured Seerr server is unreachable.
  ///
  /// In en, this message translates to:
  /// **'Could not reach {serverUrl}. Your saved session is preserved.'**
  String catalogueOfflineMessage(String serverUrl);

  /// Primary CTA retrying Seerr session validation from Catalogue.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get catalogueOfflineRetryAction;

  /// Secondary CTA navigating to Settings -> Integrations from offline or error Catalogue states.
  ///
  /// In en, this message translates to:
  /// **'Open Integrations Settings'**
  String get catalogueOpenSettingsAction;

  /// Status badge shown in Catalogue when encrypted Seerr credentials cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Keyring Error'**
  String get catalogueVaultErrorBadge;

  /// Heading shown in Catalogue when reading encrypted Seerr credentials fails.
  ///
  /// In en, this message translates to:
  /// **'Encrypted Keyring Unavailable'**
  String get catalogueVaultErrorTitle;

  /// Metadata row label for the connected Seerr server URL in Catalogue.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get catalogueMetadataServerLabel;

  /// Metadata row label for the signed-in Seerr user in Catalogue.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get catalogueMetadataUserLabel;

  /// Metadata row label for the reported Seerr server version in Catalogue.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get catalogueMetadataVersionLabel;

  /// Fallback heading shown when ModuleErrorBoundaryWidget catches a Level-1 module crash.
  ///
  /// In en, this message translates to:
  /// **'Module unavailable'**
  String get moduleErrorFallbackTitle;

  /// Fallback explanation shown when ModuleErrorBoundaryWidget catches a Level-1 module crash.
  ///
  /// In en, this message translates to:
  /// **'This module encountered an unexpected error and was safely isolated from the rest of Openfin.'**
  String get moduleErrorFallbackMessage;

  /// Retry CTA button label inside ModuleErrorBoundaryWidget.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get moduleErrorRetryButton;

  /// Heading displayed on the non-blocking Glass error banner.
  ///
  /// In en, this message translates to:
  /// **'Unable to complete action'**
  String get errorBannerTitle;

  /// Action label dismissing a non-blocking Glass banner.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get errorBannerDismissButton;

  /// Localized error message when openfin_core rejects a blank or malformed locale tag.
  ///
  /// In en, this message translates to:
  /// **'The requested language tag is invalid.'**
  String get errorInvalidLocaleCode;

  /// Localized error message when an empty theme preference update request is submitted.
  ///
  /// In en, this message translates to:
  /// **'No appearance changes were provided.'**
  String get errorEmptyThemePreferencesUpdate;

  /// Localized error message when openfin_core rejects an invalid or non-opaque accent color.
  ///
  /// In en, this message translates to:
  /// **'Selected accent color is invalid. Previous appearance was preserved.'**
  String get errorInvalidAccentColor;

  /// Localized error message when attempting to disable a core-required module flag.
  ///
  /// In en, this message translates to:
  /// **'Settings is a core module and cannot be disabled.'**
  String get errorCoreModuleCannotBeDisabled;

  /// Localized error message when toggling an unknown feature flag.
  ///
  /// In en, this message translates to:
  /// **'The requested feature flag could not be found.'**
  String get errorFeatureFlagNotFound;

  /// Localized error message when attempting to toggle a feature flag outside its supported platform.
  ///
  /// In en, this message translates to:
  /// **'This feature flag is not available on this platform.'**
  String get errorFeatureFlagUnsupportedOnPlatform;

  /// Localized notice when corrupted local preferences are safely recovered.
  ///
  /// In en, this message translates to:
  /// **'Some saved local preferences were corrupted and have been restored to safe defaults.'**
  String get errorPreferencesStorageCorrupted;

  /// Localized error message when persisting preferences fails.
  ///
  /// In en, this message translates to:
  /// **'Unable to save your preference locally. Your previous setting remains active.'**
  String get errorPreferencesStorageWriteFailed;

  /// Localized validation error when a server URL is blank, cleartext HTTP, or not a clean HTTPS base URL.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid HTTPS server URL (https://...). Unencrypted HTTP connections are not permitted.'**
  String get errorInvalidServerUrl;

  /// Localized validation error when required server session identity or token fields are blank.
  ///
  /// In en, this message translates to:
  /// **'Server credentials are incomplete. Check the required account and token fields.'**
  String get errorInvalidServerCredentials;

  /// Localized error when an encrypted server credential entry cannot be decoded or fails schema validation.
  ///
  /// In en, this message translates to:
  /// **'Saved server session credentials were corrupted. Please sign in again.'**
  String get errorSecureCredentialsCorrupted;

  /// Localized error when reading from the host OS encrypted keyring fails.
  ///
  /// In en, this message translates to:
  /// **'Unable to read encrypted credentials from the system keyring. Unlock your device storage and try again.'**
  String get errorSecureStorageReadFailed;

  /// Localized error when writing to or deleting from the host OS encrypted keyring fails.
  ///
  /// In en, this message translates to:
  /// **'Unable to save encrypted credentials to the system keyring. No secrets were written to local storage.'**
  String get errorSecureStorageWriteFailed;

  /// Localized error when the user explicitly enters an http:// URL.
  ///
  /// In en, this message translates to:
  /// **'Unencrypted http:// URLs are blocked for security. Use https:// (or omit the scheme to connect over HTTPS).'**
  String get errorInsecureHttpUrlRejected;

  /// Localized error when Seerr reports initialized=false.
  ///
  /// In en, this message translates to:
  /// **'This Seerr server has not completed its initial setup yet. Finish server setup on your host first.'**
  String get errorSeerrServerNotInitialized;

  /// Localized error when localLogin=false on the Seerr server.
  ///
  /// In en, this message translates to:
  /// **'Local account sign-in is disabled on this Seerr server. Switch to Jellyfin Account sign-in.'**
  String get errorSeerrLocalLoginDisabled;

  /// Localized error when Seerr reports a non-Jellyfin mediaServerType.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin account sign-in is not configured on this Seerr server. Try Local Account sign-in instead.'**
  String get errorSeerrJellyfinLoginUnavailable;

  /// Localized error when Seerr rejects credentials with 401 or 403 during login.
  ///
  /// In en, this message translates to:
  /// **'Invalid username, email, or password. Check your credentials and try again.'**
  String get errorSeerrInvalidCredentials;

  /// Localized error when HTTP 200 login response lacks connect.sid.
  ///
  /// In en, this message translates to:
  /// **'Seerr accepted sign-in but did not return a session cookie. Check your reverse proxy cookie headers.'**
  String get errorSeerrMissingSessionCookie;

  /// Localized error when a persisted Seerr session receives 401 Unauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr session has expired. Sign in again to restore access.'**
  String get errorSeerrSessionExpired;

  /// Localized error when an authenticated Seerr user receives 403 Forbidden.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr account does not have permission for this action.'**
  String get errorSeerrInsufficientPermissions;

  /// Localized error when DNS or socket connection to Seerr fails.
  ///
  /// In en, this message translates to:
  /// **'Unable to reach the Seerr server. Check your network connection and server address.'**
  String get errorSeerrServerUnreachable;

  /// Localized error when a Seerr HTTP request times out.
  ///
  /// In en, this message translates to:
  /// **'The Seerr server took too long to respond. Try again in a moment.'**
  String get errorSeerrServerTimeout;

  /// Localized error when TLS certificate verification fails.
  ///
  /// In en, this message translates to:
  /// **'Secure TLS connection failed. Verify your Seerr server has a valid trusted HTTPS certificate.'**
  String get errorSeerrTlsCertificateError;

  /// Localized error when Seerr returns 5xx or malformed JSON.
  ///
  /// In en, this message translates to:
  /// **'The Seerr server returned an unexpected response. Verify the server URL and version.'**
  String get errorSeerrUnexpectedResponse;

  /// Localized error when UnconfiguredSeerrConnectionService handles a request.
  ///
  /// In en, this message translates to:
  /// **'Seerr connector is not initialized in this app build.'**
  String get errorSeerrConnectorNotConfigured;

  /// Localized error when Jellyfin reports StartupWizardCompleted=false.
  ///
  /// In en, this message translates to:
  /// **'This Jellyfin server has not completed its initial setup wizard yet. Finish server setup on your host first.'**
  String get errorJellyfinServerNotInitialized;

  /// Localized error when Jellyfin rejects credentials with 401 during login.
  ///
  /// In en, this message translates to:
  /// **'Invalid username or password. Check your Jellyfin credentials and try again.'**
  String get errorJellyfinInvalidCredentials;

  /// Localized error when HTTP 200 login response lacks AccessToken.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin accepted sign-in but did not return an access token. Check your server and reverse proxy configuration.'**
  String get errorJellyfinMissingAccessToken;

  /// Localized error when a persisted Jellyfin session receives 401 Unauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin session has expired. Sign in again to restore access.'**
  String get errorJellyfinSessionExpired;

  /// Localized error when a Jellyfin user receives 403 Forbidden.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin account is disabled or does not have permission for this action.'**
  String get errorJellyfinInsufficientPermissions;

  /// Localized error when DNS or socket connection to Jellyfin fails.
  ///
  /// In en, this message translates to:
  /// **'Unable to reach the Jellyfin server. Check your network connection and server address.'**
  String get errorJellyfinServerUnreachable;

  /// Localized error when a Jellyfin HTTP request times out.
  ///
  /// In en, this message translates to:
  /// **'The Jellyfin server took too long to respond. Try again in a moment.'**
  String get errorJellyfinServerTimeout;

  /// Localized error when TLS certificate verification fails for Jellyfin.
  ///
  /// In en, this message translates to:
  /// **'Secure TLS connection failed. Verify your Jellyfin server has a valid trusted HTTPS certificate.'**
  String get errorJellyfinTlsCertificateError;

  /// Localized error when Jellyfin returns 5xx or malformed JSON.
  ///
  /// In en, this message translates to:
  /// **'The Jellyfin server returned an unexpected response. Verify the server URL and version.'**
  String get errorJellyfinUnexpectedResponse;

  /// Localized error when UnconfiguredJellyfinConnectionService handles a request.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin connector is not initialized in this app build.'**
  String get errorJellyfinConnectorNotConfigured;

  /// Localized error when a blank or invalid component slot ID is passed.
  ///
  /// In en, this message translates to:
  /// **'The selected UI component slot identifier is invalid.'**
  String get errorInvalidComponentSlotId;

  /// Localized error when a blank or invalid component variant ID is passed.
  ///
  /// In en, this message translates to:
  /// **'The selected UI component variant identifier is invalid.'**
  String get errorInvalidComponentVariantId;

  /// Fallback localized error message for unclassified Openfin errors.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Safe defaults remain active.'**
  String get errorUnexpected;

  /// Modal heading for the mobile WireGuard QR code scanner overlay.
  ///
  /// In en, this message translates to:
  /// **'Scan WireGuard QR Code'**
  String get wireguardQrScannerTitle;

  /// Instruction caption displayed beneath the QR reticle.
  ///
  /// In en, this message translates to:
  /// **'Align the WireGuard client QR code inside the frame.'**
  String get wireguardQrScannerInstructions;

  /// Notice title when OS camera permission is denied inside the QR scanner.
  ///
  /// In en, this message translates to:
  /// **'Camera access denied'**
  String get wireguardQrScannerPermissionDeniedTitle;

  /// Notice body when OS camera permission is denied inside the QR scanner.
  ///
  /// In en, this message translates to:
  /// **'Allow camera permission in system settings or import a .conf file instead.'**
  String get wireguardQrScannerPermissionDeniedMessage;

  /// Notice title when no camera hardware or scanner controller is available inside the QR scanner.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable'**
  String get wireguardQrScannerUnavailableTitle;

  /// Notice body when no camera hardware or scanner controller is available inside the QR scanner.
  ///
  /// In en, this message translates to:
  /// **'No compatible camera was detected on this device. Import or paste a .conf configuration instead.'**
  String get wireguardQrScannerUnavailableMessage;

  /// Cancel button closing the QR scanner overlay.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get wireguardQrScannerCancelAction;

  /// Localized error for unrecognized network transport mode values.
  ///
  /// In en, this message translates to:
  /// **'The selected network transport mode is invalid.'**
  String get errorInvalidNetworkTransportMode;

  /// Localized error when a WireGuard .conf or QR payload cannot be parsed.
  ///
  /// In en, this message translates to:
  /// **'Invalid WireGuard configuration. Ensure both [Interface] and [Peer] sections are present.'**
  String get errorWireguardInvalidConfigFormat;

  /// Localized error for invalid WireGuard client PrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Client PrivateKey must be a valid 44-character base64 Curve25519 key.'**
  String get errorWireguardInvalidPrivateKey;

  /// Localized error for invalid WireGuard peer PublicKey.
  ///
  /// In en, this message translates to:
  /// **'Server PublicKey must be a valid 44-character base64 Curve25519 key.'**
  String get errorWireguardInvalidPublicKey;

  /// Localized error when peer PublicKey collides with the client's derived public key.
  ///
  /// In en, this message translates to:
  /// **'Server PublicKey cannot match your client key. Verify your [Interface] and [Peer] keys.'**
  String get errorWireguardDuplicateClientAndPeerKey;

  /// Localized error for invalid WireGuard PresharedKey.
  ///
  /// In en, this message translates to:
  /// **'PresharedKey must be a valid 44-character base64 key when provided.'**
  String get errorWireguardInvalidPresharedKey;

  /// Localized error for invalid [Interface] Address CIDR.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one valid IPv4 or IPv6 CIDR tunnel address (e.g., 10.8.0.2/32).'**
  String get errorWireguardInvalidAddressCidr;

  /// Localized error for invalid [Interface] DNS IP literal.
  ///
  /// In en, this message translates to:
  /// **'Tunnel DNS servers must be valid IPv4 or IPv6 address literals (e.g., 10.8.0.1).'**
  String get errorWireguardInvalidDnsAddress;

  /// Localized error for out-of-range WireGuard MTU.
  ///
  /// In en, this message translates to:
  /// **'MTU must be an integer between 1280 and 1500 bytes.'**
  String get errorWireguardInvalidMtu;

  /// Localized error for invalid [Peer] Endpoint.
  ///
  /// In en, this message translates to:
  /// **'Peer Endpoint must be a valid host:port or [ipv6]:port with port 1–65535.'**
  String get errorWireguardInvalidEndpoint;

  /// Localized error for invalid [Peer] AllowedIPs.
  ///
  /// In en, this message translates to:
  /// **'AllowedIPs requires at least one valid IPv4 or IPv6 CIDR block (e.g., 10.8.0.0/24).'**
  String get errorWireguardInvalidAllowedIps;

  /// Localized error for out-of-range PersistentKeepalive.
  ///
  /// In en, this message translates to:
  /// **'PersistentKeepalive must be between 0 and 65535 seconds.'**
  String get errorWireguardInvalidKeepalive;

  /// Localized error when connecting in VPN mode without a stored profile.
  ///
  /// In en, this message translates to:
  /// **'No WireGuard profile is configured yet. Set up a tunnel in Network & VPN first.'**
  String get errorWireguardProfileNotConfigured;

  /// Localized error when fail-closed VPN gate blocks an action while disconnected.
  ///
  /// In en, this message translates to:
  /// **'WireGuard tunnel is not connected. Connect the tunnel or switch to Web mode.'**
  String get errorWireguardNotConnected;

  /// Localized error when Noise_IKpsk2 peer handshake times out.
  ///
  /// In en, this message translates to:
  /// **'WireGuard peer did not complete a cryptographic handshake in time. Verify your endpoint, keys, and UDP reachability.'**
  String get errorWireguardHandshakeTimeout;

  /// Localized error when openfin_wg_netstack shared library is absent.
  ///
  /// In en, this message translates to:
  /// **'The native WireGuard userspace engine is not bundled for this platform build. All VPN traffic remains blocked.'**
  String get errorWireguardNativeEngineUnavailable;

  /// Localized error when starting or proxying over the WireGuard tunnel fails.
  ///
  /// In en, this message translates to:
  /// **'Unable to establish or proxy through the WireGuard tunnel. All server traffic remains safely blocked.'**
  String get errorWireguardTunnelConnectionFailed;

  /// Localized error when tunnel-internal DNS resolution fails.
  ///
  /// In en, this message translates to:
  /// **'Could not resolve the server hostname inside the WireGuard tunnel. Configure [Interface] DNS or use the server\'s private IP.'**
  String get errorWireguardTunnelDnsResolutionFailed;

  /// Localized error when WireGuard capability is invoked on Web.
  ///
  /// In en, this message translates to:
  /// **'Embedded userspace WireGuard tunneling is unavailable in web browsers.'**
  String get errorWireguardUnsupportedOnWeb;

  /// Localized notice when file picker or QR scanner is dismissed.
  ///
  /// In en, this message translates to:
  /// **'WireGuard configuration import was cancelled.'**
  String get errorWireguardImportCancelled;

  /// Localized error when reading a .conf file or QR payload fails.
  ///
  /// In en, this message translates to:
  /// **'Could not read the selected WireGuard configuration. Ensure it is a valid UTF-8 .conf file or QR code.'**
  String get errorWireguardImportFailed;

  /// Localized error when camera permission is denied for QR scanning.
  ///
  /// In en, this message translates to:
  /// **'Camera access was denied. Allow camera permission or import/paste a .conf configuration instead.'**
  String get errorWireguardCameraPermissionDenied;

  /// Localized error when QR scanning is invoked on a camera-less platform.
  ///
  /// In en, this message translates to:
  /// **'Camera QR scanning is unavailable on this device. Import or paste a .conf configuration instead.'**
  String get errorWireguardQrScannerUnavailable;

  /// Localized validation error for disallowed public cleartext or malformed VPN URLs.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid VPN Server URL (HTTPS, or private HTTP within RFC1918, CGNAT, IPv6 ULA, AllowedIPs, or tunnel DNS). Public cleartext HTTP is blocked.'**
  String get errorDisallowedVpnServerUrl;

  /// Localized error when Web mode is active on a VPN-only server.
  ///
  /// In en, this message translates to:
  /// **'No Web Mode HTTPS URL is configured for this server. Edit Server URLs or switch to VPN mode.'**
  String get errorMissingWebModeServerUrl;

  /// Localized error when VPN mode is active without a VPN server URL.
  ///
  /// In en, this message translates to:
  /// **'No VPN Mode Server URL is configured for this server. Edit Server URLs to add one.'**
  String get errorMissingVpnModeServerUrl;

  /// Localized error when no RFC 1918 LAN IPv4 address is available to bind the VPN Cast relay.
  ///
  /// In en, this message translates to:
  /// **'Connect to the same Wi-Fi network as your Cast receiver to cast over WireGuard VPN.'**
  String get errorPlayerCastVpnRelayNoLocalNetwork;

  /// Localized error when native openfin_wg_netstack lacks LAN Cast relay symbols.
  ///
  /// In en, this message translates to:
  /// **'VPN Cast relay is not available in this native build.'**
  String get errorPlayerCastVpnRelayUnavailable;

  /// Localized error when starting or maintaining the embedded LAN Cast relay fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start or maintain the local VPN Cast relay.'**
  String get errorPlayerCastVpnRelayStartFailed;

  /// Localized error when promoting the Android Foreground Service for VPN Cast relay fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start the Android background relay service for VPN casting.'**
  String get errorPlayerCastVpnRelayForegroundServiceFailed;

  /// Localized error when Quick Connect is disabled on the Jellyfin server.
  ///
  /// In en, this message translates to:
  /// **'Quick Connect is disabled on this Jellyfin server. Enable it in the Jellyfin Dashboard or sign in with your password.'**
  String get errorJellyfinQuickConnectDisabled;

  /// Localized error when a Jellyfin Quick Connect code expires.
  ///
  /// In en, this message translates to:
  /// **'The Jellyfin Quick Connect code expired before it was approved. Generate a new code and try again.'**
  String get errorJellyfinQuickConnectExpired;

  /// Localized error when Jellyfin Quick Connect fails unexpectedly.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin Quick Connect could not complete sign-in. Try generating a new code or using password login.'**
  String get errorJellyfinQuickConnectFailed;

  /// Localized error when starting Phone Companion on an unsupported platform such as Web.
  ///
  /// In en, this message translates to:
  /// **'Phone Companion QR setup is not supported on this platform.'**
  String get errorCompanionOnboardingUnsupported;

  /// Localized error when no private RFC 1918 LAN IPv4 address is available.
  ///
  /// In en, this message translates to:
  /// **'Connect this device to a local Wi-Fi or Ethernet network (private LAN) before starting Phone Companion setup.'**
  String get errorCompanionOnboardingNoLocalNetwork;

  /// Localized error when binding the ephemeral LAN HTTP server fails.
  ///
  /// In en, this message translates to:
  /// **'Unable to start the local Phone Companion setup server. Check your local network connection and try again.'**
  String get errorCompanionOnboardingServerStartFailed;

  /// Localized error when a Phone Companion session expires or locks out.
  ///
  /// In en, this message translates to:
  /// **'The Phone Companion pairing link expired. Generate a new QR code to retry.'**
  String get errorCompanionOnboardingSessionExpired;

  /// Localized error when the device's LAN connection changes mid-pairing.
  ///
  /// In en, this message translates to:
  /// **'Your local network changed during pairing. Generate a new QR code to reconnect.'**
  String get errorCompanionOnboardingNetworkChanged;

  /// Localized error when a Phone Companion submission fails validation.
  ///
  /// In en, this message translates to:
  /// **'The submitted configuration was empty or invalid. Review the highlighted fields on your phone.'**
  String get errorCompanionOnboardingInvalidPayload;
}

class _OpenfinMobileLocalizationsDelegate
    extends LocalizationsDelegate<OpenfinMobileLocalizations> {
  const _OpenfinMobileLocalizationsDelegate();

  @override
  Future<OpenfinMobileLocalizations> load(Locale locale) {
    return SynchronousFuture<OpenfinMobileLocalizations>(
      lookupOpenfinMobileLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_OpenfinMobileLocalizationsDelegate old) => false;
}

OpenfinMobileLocalizations lookupOpenfinMobileLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return OpenfinMobileLocalizationsEn();
    case 'fr':
      return OpenfinMobileLocalizationsFr();
  }

  throw FlutterError(
    'OpenfinMobileLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
