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

  /// Application display title shown in OS switchers and app bars.
  ///
  /// In en, this message translates to:
  /// **'Openfin'**
  String get appTitle;

  /// Primary localized Hello World greeting headline powered by openfin_core.
  ///
  /// In en, this message translates to:
  /// **'Hello, {applicationName}!'**
  String bootstrapGreetingHeadline(String applicationName);

  /// Subtitle confirming offline connection to the shared core package.
  ///
  /// In en, this message translates to:
  /// **'Connected locally to {corePackage}. Customize theme mode and all three accent roles in real time.'**
  String bootstrapGreetingSubtitle(String corePackage);

  /// Badge displaying the active normalized language code resolved by openfin_core.
  ///
  /// In en, this message translates to:
  /// **'Locale: {localeCode}'**
  String bootstrapGreetingLocaleBadge(String localeCode);

  /// Informational notice shown when openfin_core falls back to English for an unsupported device locale.
  ///
  /// In en, this message translates to:
  /// **'Your device language is not supported yet. Displaying English fallback.'**
  String get bootstrapGreetingFallbackNotice;

  /// Accessibility label announced while resolving the bootstrap greeting from openfin_core.
  ///
  /// In en, this message translates to:
  /// **'Loading Openfin greeting'**
  String get bootstrapGreetingLoadingLabel;

  /// Section title for the System / Light / Dark theme mode selector.
  ///
  /// In en, this message translates to:
  /// **'Theme Mode'**
  String get themeModeSectionTitle;

  /// Theme mode option following operating system brightness.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// Theme mode option forcing light appearance.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// Theme mode option forcing dark appearance.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// Section title for the 3-role configurable accent palette controls.
  ///
  /// In en, this message translates to:
  /// **'Accent Palette'**
  String get accentPaletteSectionTitle;

  /// Subheading above curated 3-role accent palette presets.
  ///
  /// In en, this message translates to:
  /// **'Curated Presets'**
  String get accentPalettePresetsLabel;

  /// Default ruby crimson curated accent palette preset name inspired by Openfin's brand icon.
  ///
  /// In en, this message translates to:
  /// **'Openfin Crimson'**
  String get accentPresetOpenfinCrimson;

  /// Cobalt blue and teal curated accent palette preset name.
  ///
  /// In en, this message translates to:
  /// **'Openfin Aurora'**
  String get accentPresetOpenfinAurora;

  /// Violet home-theater curated accent palette preset name.
  ///
  /// In en, this message translates to:
  /// **'Cinema Violet'**
  String get accentPresetCinemaViolet;

  /// Emerald and cyan curated accent palette preset name.
  ///
  /// In en, this message translates to:
  /// **'Emerald Studio'**
  String get accentPresetEmeraldStudio;

  /// Warm amber and rose curated accent palette preset name.
  ///
  /// In en, this message translates to:
  /// **'Sunset Amber'**
  String get accentPresetSunsetAmber;

  /// Label for the Primary semantic accent color role.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get accentRolePrimary;

  /// Label for the Secondary semantic accent color role.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get accentRoleSecondary;

  /// Label for the Tertiary semantic accent color role.
  ///
  /// In en, this message translates to:
  /// **'Tertiary'**
  String get accentRoleTertiary;

  /// Accessibility label for an individual accent color swatch button.
  ///
  /// In en, this message translates to:
  /// **'{roleLabel} accent swatch {hexCode}'**
  String accentSwatchSemantics(String roleLabel, String hexCode);

  /// Button label restoring the default 3-role accent palette.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get accentPaletteResetButton;

  /// Heading displayed on the non-blocking bootstrap error banner.
  ///
  /// In en, this message translates to:
  /// **'Unable to complete action'**
  String get errorBannerTitle;

  /// Action label dismissing the bootstrap error banner.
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

  /// Fallback localized error message for unclassified Openfin errors.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Default appearance remains active.'**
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
