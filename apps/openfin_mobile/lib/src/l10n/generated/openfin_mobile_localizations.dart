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

  /// Floating Glass Dock label for the Movies module.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get dockDestinationMovies;

  /// Floating Glass Dock label for the Series module.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get dockDestinationSeries;

  /// Floating Glass Dock label for the Settings module.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get dockDestinationSettings;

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

  /// Fallback localized error message for unclassified Openfin errors.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Safe defaults remain active.'**
  String get errorUnexpected;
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
