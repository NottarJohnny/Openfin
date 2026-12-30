import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'openfin_tv_localizations_en.dart';
import 'openfin_tv_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of OpenfinTvLocalizations
/// returned by `OpenfinTvLocalizations.of(context)`.
///
/// Applications need to include `OpenfinTvLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/openfin_tv_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: OpenfinTvLocalizations.localizationsDelegates,
///   supportedLocales: OpenfinTvLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the OpenfinTvLocalizations.supportedLocales
/// property.
abstract class OpenfinTvLocalizations {
  OpenfinTvLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static OpenfinTvLocalizations of(BuildContext context) {
    return Localizations.of<OpenfinTvLocalizations>(
      context,
      OpenfinTvLocalizations,
    )!;
  }

  static const LocalizationsDelegate<OpenfinTvLocalizations> delegate =
      _OpenfinTvLocalizationsDelegate();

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

  /// Application display title shown in the Android TV launcher and app switcher.
  ///
  /// In en, this message translates to:
  /// **'Openfin'**
  String get appTitle;

  /// Screen-reader landmark label for the 10-foot Left Glass Navigation Rail.
  ///
  /// In en, this message translates to:
  /// **'Primary navigation rail'**
  String get navigationRailSemanticsLabel;

  /// Navigation Rail label for the Catalogue module.
  ///
  /// In en, this message translates to:
  /// **'Catalogue'**
  String get dockDestinationCatalogue;

  /// Navigation Rail label for the unified Jellyfin Library module.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get dockDestinationLibrary;

  /// Navigation Rail label for the Settings module.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get dockDestinationSettings;

  /// Localized display name for the fullscreen Video Player module.
  ///
  /// In en, this message translates to:
  /// **'Video Player'**
  String get modulePlayerName;

  /// Accessibility label for a Navigation Rail destination.
  ///
  /// In en, this message translates to:
  /// **'{label} destination'**
  String dockDestinationSemantics(String label);

  /// Heading of the TV exit confirmation dialog shown when pressing BACK from the Navigation Rail.
  ///
  /// In en, this message translates to:
  /// **'Exit Openfin?'**
  String get exitAppDialogTitle;

  /// Body message inside the TV exit confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to close Openfin and return to the TV home screen?'**
  String get exitAppDialogMessage;

  /// Cancel button label (focused by default) in the TV exit confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get exitAppDialogCancelAction;

  /// Confirm button label closing the TV application.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exitAppDialogConfirmAction;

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

  /// No description provided for @errorInvalidLocaleCode.
  ///
  /// In en, this message translates to:
  /// **'The requested language tag is invalid.'**
  String get errorInvalidLocaleCode;

  /// No description provided for @errorEmptyThemePreferencesUpdate.
  ///
  /// In en, this message translates to:
  /// **'No appearance changes were provided.'**
  String get errorEmptyThemePreferencesUpdate;

  /// No description provided for @errorInvalidAccentColor.
  ///
  /// In en, this message translates to:
  /// **'Selected accent color is invalid. Previous appearance was preserved.'**
  String get errorInvalidAccentColor;

  /// No description provided for @errorCoreModuleCannotBeDisabled.
  ///
  /// In en, this message translates to:
  /// **'Settings is a core module and cannot be disabled.'**
  String get errorCoreModuleCannotBeDisabled;

  /// No description provided for @errorFeatureFlagNotFound.
  ///
  /// In en, this message translates to:
  /// **'The requested feature flag could not be found.'**
  String get errorFeatureFlagNotFound;

  /// No description provided for @errorFeatureFlagUnsupportedOnPlatform.
  ///
  /// In en, this message translates to:
  /// **'This feature flag is not available on this platform.'**
  String get errorFeatureFlagUnsupportedOnPlatform;

  /// No description provided for @errorPreferencesStorageCorrupted.
  ///
  /// In en, this message translates to:
  /// **'Some saved local preferences were corrupted and have been restored to safe defaults.'**
  String get errorPreferencesStorageCorrupted;

  /// No description provided for @errorPreferencesStorageWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to save your preference locally. Your previous setting remains active.'**
  String get errorPreferencesStorageWriteFailed;

  /// No description provided for @errorInvalidServerUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid HTTPS server URL (https://...). Unencrypted HTTP connections are not permitted.'**
  String get errorInvalidServerUrl;

  /// No description provided for @errorInvalidServerCredentials.
  ///
  /// In en, this message translates to:
  /// **'Server credentials are incomplete. Check the required account and token fields.'**
  String get errorInvalidServerCredentials;

  /// No description provided for @errorSecureCredentialsCorrupted.
  ///
  /// In en, this message translates to:
  /// **'Saved server session credentials were corrupted. Please sign in again.'**
  String get errorSecureCredentialsCorrupted;

  /// No description provided for @errorSecureStorageReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to read encrypted credentials from the system keyring. Unlock your device storage and try again.'**
  String get errorSecureStorageReadFailed;

  /// No description provided for @errorSecureStorageWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to save encrypted credentials to the system keyring. No secrets were written to local storage.'**
  String get errorSecureStorageWriteFailed;

  /// No description provided for @errorInsecureHttpUrlRejected.
  ///
  /// In en, this message translates to:
  /// **'Unencrypted http:// URLs are blocked for security. Use https:// (or omit the scheme to connect over HTTPS).'**
  String get errorInsecureHttpUrlRejected;

  /// No description provided for @errorSeerrServerNotInitialized.
  ///
  /// In en, this message translates to:
  /// **'This Seerr server has not completed its initial setup yet. Finish server setup on your host first.'**
  String get errorSeerrServerNotInitialized;

  /// No description provided for @errorSeerrLocalLoginDisabled.
  ///
  /// In en, this message translates to:
  /// **'Local account sign-in is disabled on this Seerr server. Switch to Jellyfin Account sign-in.'**
  String get errorSeerrLocalLoginDisabled;

  /// No description provided for @errorSeerrJellyfinLoginUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin account sign-in is not configured on this Seerr server. Try Local Account sign-in instead.'**
  String get errorSeerrJellyfinLoginUnavailable;

  /// No description provided for @errorSeerrInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid username, email, or password. Check your credentials and try again.'**
  String get errorSeerrInvalidCredentials;

  /// No description provided for @errorSeerrMissingSessionCookie.
  ///
  /// In en, this message translates to:
  /// **'Seerr accepted sign-in but did not return a session cookie. Check your reverse proxy cookie headers.'**
  String get errorSeerrMissingSessionCookie;

  /// No description provided for @errorSeerrSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr session has expired. Sign in again to restore access.'**
  String get errorSeerrSessionExpired;

  /// No description provided for @errorSeerrInsufficientPermissions.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr account does not have permission for this action.'**
  String get errorSeerrInsufficientPermissions;

  /// No description provided for @errorSeerrServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Unable to reach the Seerr server. Check your network connection and server address.'**
  String get errorSeerrServerUnreachable;

  /// No description provided for @errorSeerrServerTimeout.
  ///
  /// In en, this message translates to:
  /// **'The Seerr server took too long to respond. Try again in a moment.'**
  String get errorSeerrServerTimeout;

  /// No description provided for @errorSeerrTlsCertificateError.
  ///
  /// In en, this message translates to:
  /// **'Secure TLS connection failed. Verify your Seerr server has a valid trusted HTTPS certificate.'**
  String get errorSeerrTlsCertificateError;

  /// No description provided for @errorSeerrUnexpectedResponse.
  ///
  /// In en, this message translates to:
  /// **'The Seerr server returned an unexpected response. Verify the server URL and version.'**
  String get errorSeerrUnexpectedResponse;

  /// No description provided for @errorSeerrConnectorNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Seerr connector is not initialized in this app build.'**
  String get errorSeerrConnectorNotConfigured;

  /// No description provided for @errorJellyfinServerNotInitialized.
  ///
  /// In en, this message translates to:
  /// **'This Jellyfin server has not completed its initial setup wizard yet. Finish server setup on your host first.'**
  String get errorJellyfinServerNotInitialized;

  /// No description provided for @errorJellyfinInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid username or password. Check your Jellyfin credentials and try again.'**
  String get errorJellyfinInvalidCredentials;

  /// No description provided for @errorJellyfinMissingAccessToken.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin accepted sign-in but did not return an access token. Check your server and reverse proxy configuration.'**
  String get errorJellyfinMissingAccessToken;

  /// No description provided for @errorJellyfinSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin session has expired. Sign in again to restore access.'**
  String get errorJellyfinSessionExpired;

  /// No description provided for @errorJellyfinInsufficientPermissions.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin account is disabled or does not have permission for this action.'**
  String get errorJellyfinInsufficientPermissions;

  /// No description provided for @errorJellyfinServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Unable to reach the Jellyfin server. Check your network connection and server address.'**
  String get errorJellyfinServerUnreachable;

  /// No description provided for @errorJellyfinServerTimeout.
  ///
  /// In en, this message translates to:
  /// **'The Jellyfin server took too long to respond. Try again in a moment.'**
  String get errorJellyfinServerTimeout;

  /// No description provided for @errorJellyfinTlsCertificateError.
  ///
  /// In en, this message translates to:
  /// **'Secure TLS connection failed. Verify your Jellyfin server has a valid trusted HTTPS certificate.'**
  String get errorJellyfinTlsCertificateError;

  /// No description provided for @errorJellyfinUnexpectedResponse.
  ///
  /// In en, this message translates to:
  /// **'The Jellyfin server returned an unexpected response. Verify the server URL and version.'**
  String get errorJellyfinUnexpectedResponse;

  /// No description provided for @errorJellyfinConnectorNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin connector is not initialized in this app build.'**
  String get errorJellyfinConnectorNotConfigured;

  /// No description provided for @errorInvalidComponentSlotId.
  ///
  /// In en, this message translates to:
  /// **'The selected UI component slot identifier is invalid.'**
  String get errorInvalidComponentSlotId;

  /// No description provided for @errorInvalidComponentVariantId.
  ///
  /// In en, this message translates to:
  /// **'The selected UI component variant identifier is invalid.'**
  String get errorInvalidComponentVariantId;

  /// No description provided for @errorInvalidNetworkTransportMode.
  ///
  /// In en, this message translates to:
  /// **'The selected network transport mode is invalid.'**
  String get errorInvalidNetworkTransportMode;

  /// No description provided for @errorWireguardInvalidConfigFormat.
  ///
  /// In en, this message translates to:
  /// **'Invalid WireGuard configuration. Ensure both [Interface] and [Peer] sections are present.'**
  String get errorWireguardInvalidConfigFormat;

  /// No description provided for @errorWireguardInvalidPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Client PrivateKey must be a valid 44-character base64 Curve25519 key.'**
  String get errorWireguardInvalidPrivateKey;

  /// No description provided for @errorWireguardInvalidPublicKey.
  ///
  /// In en, this message translates to:
  /// **'Server PublicKey must be a valid 44-character base64 Curve25519 key.'**
  String get errorWireguardInvalidPublicKey;

  /// No description provided for @errorWireguardDuplicateClientAndPeerKey.
  ///
  /// In en, this message translates to:
  /// **'Server PublicKey cannot match your client key. Verify your [Interface] and [Peer] keys.'**
  String get errorWireguardDuplicateClientAndPeerKey;

  /// No description provided for @errorWireguardInvalidPresharedKey.
  ///
  /// In en, this message translates to:
  /// **'PresharedKey must be a valid 44-character base64 key when provided.'**
  String get errorWireguardInvalidPresharedKey;

  /// No description provided for @errorWireguardInvalidAddressCidr.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one valid IPv4 or IPv6 CIDR tunnel address (e.g., 10.8.0.2/32).'**
  String get errorWireguardInvalidAddressCidr;

  /// No description provided for @errorWireguardInvalidDnsAddress.
  ///
  /// In en, this message translates to:
  /// **'Tunnel DNS servers must be valid IPv4 or IPv6 address literals (e.g., 10.8.0.1).'**
  String get errorWireguardInvalidDnsAddress;

  /// No description provided for @errorWireguardInvalidMtu.
  ///
  /// In en, this message translates to:
  /// **'MTU must be an integer between 1280 and 1500 bytes.'**
  String get errorWireguardInvalidMtu;

  /// No description provided for @errorWireguardInvalidEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Peer Endpoint must be a valid host:port or [ipv6]:port with port 1–65535.'**
  String get errorWireguardInvalidEndpoint;

  /// No description provided for @errorWireguardInvalidAllowedIps.
  ///
  /// In en, this message translates to:
  /// **'AllowedIPs requires at least one valid IPv4 or IPv6 CIDR block (e.g., 10.8.0.0/24).'**
  String get errorWireguardInvalidAllowedIps;

  /// No description provided for @errorWireguardInvalidKeepalive.
  ///
  /// In en, this message translates to:
  /// **'PersistentKeepalive must be between 0 and 65535 seconds.'**
  String get errorWireguardInvalidKeepalive;

  /// No description provided for @errorWireguardProfileNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'No WireGuard profile is configured yet. Set up a tunnel in Network & VPN first.'**
  String get errorWireguardProfileNotConfigured;

  /// No description provided for @errorWireguardNotConnected.
  ///
  /// In en, this message translates to:
  /// **'WireGuard tunnel is not connected. Connect the tunnel or switch to Web mode.'**
  String get errorWireguardNotConnected;

  /// No description provided for @errorWireguardHandshakeTimeout.
  ///
  /// In en, this message translates to:
  /// **'WireGuard peer did not complete a cryptographic handshake in time. Verify your endpoint, keys, and UDP reachability.'**
  String get errorWireguardHandshakeTimeout;

  /// No description provided for @errorWireguardNativeEngineUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The native WireGuard userspace engine is not bundled for this platform build. All VPN traffic remains blocked.'**
  String get errorWireguardNativeEngineUnavailable;

  /// No description provided for @errorWireguardTunnelConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to establish or proxy through the WireGuard tunnel. All server traffic remains safely blocked.'**
  String get errorWireguardTunnelConnectionFailed;

  /// No description provided for @errorWireguardTunnelDnsResolutionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not resolve the server hostname inside the WireGuard tunnel. Configure [Interface] DNS or use the server\'s private IP.'**
  String get errorWireguardTunnelDnsResolutionFailed;

  /// No description provided for @errorWireguardUnsupportedOnWeb.
  ///
  /// In en, this message translates to:
  /// **'Embedded userspace WireGuard tunneling is unavailable in web browsers.'**
  String get errorWireguardUnsupportedOnWeb;

  /// No description provided for @errorWireguardImportCancelled.
  ///
  /// In en, this message translates to:
  /// **'WireGuard configuration import was cancelled.'**
  String get errorWireguardImportCancelled;

  /// No description provided for @errorWireguardImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the selected WireGuard configuration. Paste a valid UTF-8 .conf configuration or enter settings manually.'**
  String get errorWireguardImportFailed;

  /// No description provided for @errorWireguardCameraPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera access is unavailable on this TV device. Paste a .conf configuration or enter settings manually.'**
  String get errorWireguardCameraPermissionDenied;

  /// No description provided for @errorWireguardQrScannerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera QR scanning is unavailable on this TV device. Paste a .conf configuration or enter settings manually.'**
  String get errorWireguardQrScannerUnavailable;

  /// No description provided for @errorDisallowedVpnServerUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid VPN Server URL (HTTPS, or private HTTP within RFC1918, CGNAT, IPv6 ULA, AllowedIPs, or tunnel DNS). Public cleartext HTTP is blocked.'**
  String get errorDisallowedVpnServerUrl;

  /// No description provided for @errorMissingWebModeServerUrl.
  ///
  /// In en, this message translates to:
  /// **'No Web Mode HTTPS URL is configured for this server. Edit Server URLs or switch to VPN mode.'**
  String get errorMissingWebModeServerUrl;

  /// No description provided for @errorMissingVpnModeServerUrl.
  ///
  /// In en, this message translates to:
  /// **'No VPN Mode Server URL is configured for this server. Edit Server URLs to add one.'**
  String get errorMissingVpnModeServerUrl;

  /// No description provided for @errorJellyfinQuickConnectDisabled.
  ///
  /// In en, this message translates to:
  /// **'Quick Connect is disabled on this Jellyfin server. Enable it in the Jellyfin Dashboard or sign in with your password.'**
  String get errorJellyfinQuickConnectDisabled;

  /// No description provided for @errorJellyfinQuickConnectExpired.
  ///
  /// In en, this message translates to:
  /// **'The Jellyfin Quick Connect code expired before it was approved. Generate a new code and try again.'**
  String get errorJellyfinQuickConnectExpired;

  /// No description provided for @errorJellyfinQuickConnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin Quick Connect could not complete sign-in. Try generating a new code or using password login.'**
  String get errorJellyfinQuickConnectFailed;

  /// No description provided for @errorCompanionOnboardingUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Phone Companion QR setup is not supported on this platform.'**
  String get errorCompanionOnboardingUnsupported;

  /// No description provided for @errorCompanionOnboardingNoLocalNetwork.
  ///
  /// In en, this message translates to:
  /// **'Connect this device to a local Wi-Fi or Ethernet network (private LAN) before starting Phone Companion setup.'**
  String get errorCompanionOnboardingNoLocalNetwork;

  /// No description provided for @errorCompanionOnboardingServerStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to start the local Phone Companion setup server. Check your local network connection and try again.'**
  String get errorCompanionOnboardingServerStartFailed;

  /// No description provided for @errorCompanionOnboardingSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'The Phone Companion pairing link expired. Generate a new QR code to retry.'**
  String get errorCompanionOnboardingSessionExpired;

  /// No description provided for @errorCompanionOnboardingNetworkChanged.
  ///
  /// In en, this message translates to:
  /// **'Your local network changed during pairing. Generate a new QR code to reconnect.'**
  String get errorCompanionOnboardingNetworkChanged;

  /// No description provided for @errorCompanionOnboardingInvalidPayload.
  ///
  /// In en, this message translates to:
  /// **'The submitted configuration was empty or invalid. Review the highlighted fields on your phone.'**
  String get errorCompanionOnboardingInvalidPayload;

  /// No description provided for @errorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Safe defaults remain active.'**
  String get errorUnexpected;
}

class _OpenfinTvLocalizationsDelegate
    extends LocalizationsDelegate<OpenfinTvLocalizations> {
  const _OpenfinTvLocalizationsDelegate();

  @override
  Future<OpenfinTvLocalizations> load(Locale locale) {
    return SynchronousFuture<OpenfinTvLocalizations>(
      lookupOpenfinTvLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_OpenfinTvLocalizationsDelegate old) => false;
}

OpenfinTvLocalizations lookupOpenfinTvLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return OpenfinTvLocalizationsEn();
    case 'fr':
      return OpenfinTvLocalizationsFr();
  }

  throw FlutterError(
    'OpenfinTvLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
