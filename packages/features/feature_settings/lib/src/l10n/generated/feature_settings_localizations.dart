import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'feature_settings_localizations_en.dart';
import 'feature_settings_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of FeatureSettingsLocalizations
/// returned by `FeatureSettingsLocalizations.of(context)`.
///
/// Applications need to include `FeatureSettingsLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/feature_settings_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: FeatureSettingsLocalizations.localizationsDelegates,
///   supportedLocales: FeatureSettingsLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the FeatureSettingsLocalizations.supportedLocales
/// property.
abstract class FeatureSettingsLocalizations {
  FeatureSettingsLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static FeatureSettingsLocalizations of(BuildContext context) {
    return Localizations.of<FeatureSettingsLocalizations>(
      context,
      FeatureSettingsLocalizations,
    )!;
  }

  static const LocalizationsDelegate<FeatureSettingsLocalizations> delegate =
      _FeatureSettingsLocalizationsDelegate();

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

  /// Settings category title for Language, Theme Mode, Accent Palette, and Reduced Transparency.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Language'**
  String get settingsCategoryAppearanceTitle;

  /// Settings category title for live module and UI section toggles.
  ///
  /// In en, this message translates to:
  /// **'Modules & Feature Flags'**
  String get settingsCategoryModulesTitle;

  /// Settings category title for Jellyfin & Seerr server connectors.
  ///
  /// In en, this message translates to:
  /// **'Integrations'**
  String get settingsCategoryIntegrationsTitle;

  /// Settings category title for dynamic UI component injection.
  ///
  /// In en, this message translates to:
  /// **'UI Components'**
  String get settingsCategoryComponentsTitle;

  /// Settings category title for runtime diagnostics and core status.
  ///
  /// In en, this message translates to:
  /// **'About & Diagnostics'**
  String get settingsCategoryDiagnosticsTitle;

  /// Compact viewport Back button label returning from Settings detail to categories.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get compactDetailBackLabel;

  /// Accessibility tooltip for the compact Settings Back button.
  ///
  /// In en, this message translates to:
  /// **'Return to settings categories'**
  String get compactDetailBackTooltip;

  /// Fallback title displayed in a split Detail pane when no category is selected.
  ///
  /// In en, this message translates to:
  /// **'Select a Category'**
  String get emptyDetailFallbackTitle;

  /// Fallback message displayed in a split Detail pane when no category is selected.
  ///
  /// In en, this message translates to:
  /// **'Choose a Settings category from the list to configure Openfin.'**
  String get emptyDetailFallbackMessage;

  /// Section title for the live application language selector.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSectionTitle;

  /// Subtitle describing the live language selector.
  ///
  /// In en, this message translates to:
  /// **'Choose Openfin\'s interface language live without restarting.'**
  String get languageSectionSubtitle;

  /// Language option following the host operating system locale.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageOptionSystem;

  /// Language option forcing English.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageOptionEnglish;

  /// Language option forcing French.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get languageOptionFrench;

  /// Section title for the System / Light / Dark theme mode selector.
  ///
  /// In en, this message translates to:
  /// **'Theme Mode'**
  String get themeModeSectionTitle;

  /// Subtitle describing the Theme Mode selector.
  ///
  /// In en, this message translates to:
  /// **'Switch live between Dark Cinema and Light Pearlescent Glass themes.'**
  String get themeModeSectionSubtitle;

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

  /// Subtitle describing the 3-role accent palette controls.
  ///
  /// In en, this message translates to:
  /// **'Customize Primary, Secondary, and Tertiary glows with automatic WCAG AA contrast.'**
  String get accentPaletteSectionSubtitle;

  /// Subheading above curated 3-role accent palette presets.
  ///
  /// In en, this message translates to:
  /// **'Curated Presets'**
  String get accentPalettePresetsLabel;

  /// Subheading above live Primary/Secondary/Tertiary contrast preview badges.
  ///
  /// In en, this message translates to:
  /// **'Live WCAG AA Role Preview'**
  String get accentPaletteLiveContrastLabel;

  /// Default ruby crimson curated accent palette preset name.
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

  /// Button label restoring default theme mode, 3-role accent palette, and transparency preferences.
  ///
  /// In en, this message translates to:
  /// **'Reset Appearance to Default'**
  String get accentPaletteResetButton;

  /// Section title above Reduced Transparency controls.
  ///
  /// In en, this message translates to:
  /// **'Glass & Accessibility'**
  String get reducedTransparencySectionTitle;

  /// Title of the live Reduced Transparency accessibility toggle.
  ///
  /// In en, this message translates to:
  /// **'Reduced Transparency'**
  String get reducedTransparencySwitchTitle;

  /// Description explaining the effect of Reduced Transparency mode.
  ///
  /// In en, this message translates to:
  /// **'Disables Glass backdrop blur globally and switches all panes, cards, and the dock to high-contrast opaque surfaces.'**
  String get reducedTransparencySwitchSubtitle;

  /// Notice banner title shown when host OS high-contrast accessibility overrides Glass blur.
  ///
  /// In en, this message translates to:
  /// **'OS High Contrast Active'**
  String get osHighContrastBannerTitle;

  /// Notice banner body explaining automatic OS accessibility override.
  ///
  /// In en, this message translates to:
  /// **'Your operating system requests high-contrast / reduced transparency. Openfin automatically enforces 0-blur opaque surfaces.'**
  String get osHighContrastBannerMessage;

  /// Header above Level-1 page module feature flags.
  ///
  /// In en, this message translates to:
  /// **'Page Modules (Dock)'**
  String get modulesSectionHeaderTitle;

  /// Subtitle under Level-1 page module feature flags header.
  ///
  /// In en, this message translates to:
  /// **'Toggle primary destinations live in the Floating Glass Dock.'**
  String get modulesSectionHeaderSubtitle;

  /// Header above Level-2 UI section feature flags.
  ///
  /// In en, this message translates to:
  /// **'UI Sections (Slots)'**
  String get sectionsSectionHeaderTitle;

  /// Subtitle under Level-2 UI section feature flags header.
  ///
  /// In en, this message translates to:
  /// **'Toggle independent UI sections rendered inside screen slots.'**
  String get sectionsSectionHeaderSubtitle;

  /// Badge shown on core-required modules that cannot be disabled.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get featureFlagBadgeCore;

  /// Lifecycle badge for permanent user-configurable flags.
  ///
  /// In en, this message translates to:
  /// **'Permanent'**
  String get featureFlagBadgePermanent;

  /// Lifecycle badge for opt-in experimental flags.
  ///
  /// In en, this message translates to:
  /// **'Experimental'**
  String get featureFlagBadgeExperimental;

  /// Hint explaining why Settings cannot be toggled off.
  ///
  /// In en, this message translates to:
  /// **'Core — Always enabled so you can manage servers and re-enable modules.'**
  String get featureFlagCoreLockedHint;

  /// Hint shown when a child section is locked by a disabled parent module.
  ///
  /// In en, this message translates to:
  /// **'Inactive because a required parent module is turned off.'**
  String get featureFlagDependencyLockedHint;

  /// Button label resetting all feature flags to their default values.
  ///
  /// In en, this message translates to:
  /// **'Reset to Defaults'**
  String get featureFlagsResetButton;

  /// Display title for the module.catalogue feature flag.
  ///
  /// In en, this message translates to:
  /// **'Catalogue'**
  String get flagModuleCatalogueTitle;

  /// Description for the module.catalogue feature flag.
  ///
  /// In en, this message translates to:
  /// **'Seerr discovery and media request destination in the Floating Glass Dock.'**
  String get flagModuleCatalogueDescription;

  /// Display title for the module.library feature flag.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get flagModuleLibraryTitle;

  /// Description for the module.library feature flag.
  ///
  /// In en, this message translates to:
  /// **'Unified Jellyfin Movies and Series library destination in the Floating Glass Dock.'**
  String get flagModuleLibraryDescription;

  /// Display title for the module.settings feature flag.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get flagModuleSettingsTitle;

  /// Description for the module.settings feature flag.
  ///
  /// In en, this message translates to:
  /// **'Core application configuration, server integrations, and feature flags.'**
  String get flagModuleSettingsDescription;

  /// Display title for the section.settings.diagnostics feature flag.
  ///
  /// In en, this message translates to:
  /// **'Runtime Diagnostics'**
  String get flagSectionSettingsDiagnosticsTitle;

  /// Description for the section.settings.diagnostics feature flag.
  ///
  /// In en, this message translates to:
  /// **'Shows openfin_core greeting, active locale, breakpoint, and Glass mode in About & Diagnostics.'**
  String get flagSectionSettingsDiagnosticsDescription;

  /// Display title for the section.settings.glass_gallery feature flag.
  ///
  /// In en, this message translates to:
  /// **'Glass Surface Gallery'**
  String get flagSectionSettingsGlassGalleryTitle;

  /// Description for the section.settings.glass_gallery feature flag.
  ///
  /// In en, this message translates to:
  /// **'Appends an interactive preview of all four Liquid Glass surface tiers and atomic components in Appearance.'**
  String get flagSectionSettingsGlassGalleryDescription;

  /// Display title for the settings.integration.jellyfin feature flag.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin Integration'**
  String get flagSettingsIntegrationJellyfinTitle;

  /// Description for the settings.integration.jellyfin feature flag.
  ///
  /// In en, this message translates to:
  /// **'Connect your self-hosted Jellyfin media server in Settings → Integrations.'**
  String get flagSettingsIntegrationJellyfinDescription;

  /// Heading for the Jellyfin integration card in Settings → Integrations.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin'**
  String get jellyfinIntegrationTitle;

  /// Subtitle describing the Jellyfin integration card.
  ///
  /// In en, this message translates to:
  /// **'Connect your Jellyfin media server over HTTPS for Movies and Series libraries.'**
  String get jellyfinIntegrationSubtitle;

  /// Status badge label when no Jellyfin server is configured.
  ///
  /// In en, this message translates to:
  /// **'Not Configured'**
  String get jellyfinStatusUnconfigured;

  /// Status badge label while Jellyfin connection or validation is in flight.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get jellyfinStatusConnecting;

  /// Status badge label when Jellyfin session is active.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get jellyfinStatusConnected;

  /// Status badge label when Jellyfin rejected a persisted access token with 401.
  ///
  /// In en, this message translates to:
  /// **'Session Expired'**
  String get jellyfinStatusSessionExpired;

  /// Status badge label when the configured Jellyfin server is unreachable.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get jellyfinStatusOffline;

  /// Status badge label when reading or writing encrypted Jellyfin credentials failed.
  ///
  /// In en, this message translates to:
  /// **'Keyring Error'**
  String get jellyfinStatusVaultError;

  /// Form label for the Jellyfin server base URL input.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get jellyfinServerUrlLabel;

  /// Placeholder hint for the Jellyfin server URL field.
  ///
  /// In en, this message translates to:
  /// **'jellyfin.example.com or https://media.example.com:8920/jellyfin'**
  String get jellyfinServerUrlHint;

  /// Helper text explaining automatic HTTPS normalization and ADR-0005 security.
  ///
  /// In en, this message translates to:
  /// **'HTTPS is required. If you omit https://, Openfin adds it automatically.'**
  String get jellyfinServerUrlHelper;

  /// Input label for Jellyfin username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get jellyfinUsernameLabel;

  /// Input hint for Jellyfin username.
  ///
  /// In en, this message translates to:
  /// **'Enter your Jellyfin username'**
  String get jellyfinUsernameHint;

  /// Input label for transient Jellyfin sign-in password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get jellyfinPasswordLabel;

  /// Input hint for transient Jellyfin sign-in password.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get jellyfinPasswordHint;

  /// Helper text reassuring the user that passwords are never persisted.
  ///
  /// In en, this message translates to:
  /// **'Used only once to sign in and never stored on your device.'**
  String get jellyfinPasswordHelper;

  /// Tooltip to reveal masked Jellyfin password characters.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get jellyfinShowPasswordTooltip;

  /// Tooltip to mask visible Jellyfin password characters.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get jellyfinHidePasswordTooltip;

  /// Inline validation error when Jellyfin username is blank.
  ///
  /// In en, this message translates to:
  /// **'Enter your Jellyfin username.'**
  String get jellyfinValidationUsernameRequired;

  /// Inline validation error when Jellyfin password is blank.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get jellyfinValidationPasswordRequired;

  /// Primary submit button label for first-time Jellyfin sign-in.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get jellyfinConnectButton;

  /// Primary submit button label when re-authenticating an expired Jellyfin session.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get jellyfinReconnectButton;

  /// Button label while Jellyfin sign-in or health check is in progress.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get jellyfinConnectingButton;

  /// Action button triggering an on-demand Jellyfin health check.
  ///
  /// In en, this message translates to:
  /// **'Test Connection'**
  String get jellyfinTestConnectionButton;

  /// Action button retrying Jellyfin session validation when offline.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get jellyfinRetryConnectionButton;

  /// Action button opening the Jellyfin disconnect confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get jellyfinDisconnectButton;

  /// Metadata row label for the connected Jellyfin server name.
  ///
  /// In en, this message translates to:
  /// **'Server Name'**
  String get jellyfinSummaryServerNameLabel;

  /// Metadata row label for the connected Jellyfin server URL.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get jellyfinSummaryServerUrlLabel;

  /// Metadata row label for the signed-in Jellyfin username.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get jellyfinSummaryUserLabel;

  /// Metadata row label for the reported Jellyfin server version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get jellyfinSummaryVersionLabel;

  /// Notice banner title shown in Settings when the Jellyfin session expired.
  ///
  /// In en, this message translates to:
  /// **'Session expired'**
  String get jellyfinSessionExpiredBannerTitle;

  /// Notice banner message explaining how to reconnect an expired Jellyfin session.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin session has expired. Re-enter your password to reconnect.'**
  String get jellyfinSessionExpiredBannerMessage;

  /// Notice banner title shown when encrypted Jellyfin credentials cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Encrypted keyring unavailable'**
  String get jellyfinVaultErrorBannerTitle;

  /// Action button retrying reading Jellyfin credentials from the OS keyring.
  ///
  /// In en, this message translates to:
  /// **'Retry Keyring'**
  String get jellyfinVaultErrorRetryButton;

  /// Confirmation dialog title before signing out of Jellyfin.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Jellyfin?'**
  String get jellyfinDisconnectDialogTitle;

  /// Confirmation dialog body explaining local Jellyfin credential removal.
  ///
  /// In en, this message translates to:
  /// **'This signs out your Jellyfin session and removes Jellyfin credentials from this device. Seerr credentials and preferences remain untouched.'**
  String get jellyfinDisconnectDialogMessage;

  /// Confirm button label inside the Jellyfin disconnect dialog.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get jellyfinDisconnectDialogConfirm;

  /// Cancel button label inside the Jellyfin disconnect dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get jellyfinDisconnectDialogCancel;

  /// Display title for the settings.integration.seerr feature flag.
  ///
  /// In en, this message translates to:
  /// **'Seerr Integration'**
  String get flagSettingsIntegrationSeerrTitle;

  /// Description for the settings.integration.seerr feature flag.
  ///
  /// In en, this message translates to:
  /// **'Connect your Seerr, Jellyseerr, or Overseerr server in Settings → Integrations.'**
  String get flagSettingsIntegrationSeerrDescription;

  /// Heading for the Seerr integration card in Settings → Integrations.
  ///
  /// In en, this message translates to:
  /// **'Seerr'**
  String get seerrIntegrationTitle;

  /// Subtitle describing the Seerr integration card.
  ///
  /// In en, this message translates to:
  /// **'Connect Seerr, Jellyseerr, or Overseerr over HTTPS for discovery and media requests.'**
  String get seerrIntegrationSubtitle;

  /// Status badge label when no Seerr server is configured.
  ///
  /// In en, this message translates to:
  /// **'Unconfigured'**
  String get seerrStatusUnconfigured;

  /// Status badge label while Seerr connection or validation is in flight.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get seerrStatusConnecting;

  /// Status badge label when Seerr session is active.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get seerrStatusConnected;

  /// Status badge label when Seerr rejected a persisted session with 401.
  ///
  /// In en, this message translates to:
  /// **'Session Expired'**
  String get seerrStatusSessionExpired;

  /// Status badge label when the configured Seerr server is unreachable.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get seerrStatusOffline;

  /// Status badge label when reading or writing encrypted Seerr credentials failed.
  ///
  /// In en, this message translates to:
  /// **'Keyring Error'**
  String get seerrStatusVaultError;

  /// Form label for the Seerr server base URL input.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get seerrServerUrlLabel;

  /// Placeholder hint for the Seerr server URL field.
  ///
  /// In en, this message translates to:
  /// **'seerr.example.com or https://media.example.com/seerr'**
  String get seerrServerUrlHint;

  /// Helper text explaining automatic HTTPS normalization and ADR-0005 security.
  ///
  /// In en, this message translates to:
  /// **'HTTPS is required. If you omit https://, Openfin adds it automatically.'**
  String get seerrServerUrlHelper;

  /// Label above the Seerr authentication mode segmented selector.
  ///
  /// In en, this message translates to:
  /// **'Authentication Mode'**
  String get seerrAuthModeLabel;

  /// Auth mode label for linked Jellyfin account login.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin Account'**
  String get seerrAuthModeJellyfin;

  /// Auth mode label for local Seerr account login.
  ///
  /// In en, this message translates to:
  /// **'Local Account'**
  String get seerrAuthModeLocal;

  /// Input label for Jellyfin username when signing into Seerr.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin Username'**
  String get seerrUsernameLabel;

  /// Input hint for Jellyfin username.
  ///
  /// In en, this message translates to:
  /// **'Enter your Jellyfin username'**
  String get seerrUsernameHint;

  /// Input label for local Seerr account email.
  ///
  /// In en, this message translates to:
  /// **'Seerr Email'**
  String get seerrEmailLabel;

  /// Input hint for local Seerr account email.
  ///
  /// In en, this message translates to:
  /// **'user@example.com'**
  String get seerrEmailHint;

  /// Input label for transient Seerr sign-in password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get seerrPasswordLabel;

  /// Input hint for transient Seerr sign-in password.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get seerrPasswordHint;

  /// Helper text reassuring the user that passwords are never persisted.
  ///
  /// In en, this message translates to:
  /// **'Used only once to sign in and never stored on your device.'**
  String get seerrPasswordHelper;

  /// Tooltip to reveal masked password characters.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get seerrShowPasswordTooltip;

  /// Tooltip to mask visible password characters.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get seerrHidePasswordTooltip;

  /// Inline validation error when username or email is blank.
  ///
  /// In en, this message translates to:
  /// **'Enter your username or email address.'**
  String get seerrValidationIdentifierRequired;

  /// Inline validation error when password is blank.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get seerrValidationPasswordRequired;

  /// Primary submit button label for first-time Seerr sign-in.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get seerrConnectButton;

  /// Primary submit button label when re-authenticating an expired Seerr session.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get seerrReconnectButton;

  /// Button label while Seerr sign-in request is in progress.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get seerrConnectingButton;

  /// Action button triggering an on-demand Seerr health check.
  ///
  /// In en, this message translates to:
  /// **'Test Connection'**
  String get seerrTestConnectionButton;

  /// Action button retrying Seerr session validation when offline.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get seerrRetryConnectionButton;

  /// Action button opening the Seerr disconnect confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get seerrDisconnectButton;

  /// Metadata row label for the connected Seerr server URL.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get seerrSummaryServerLabel;

  /// Metadata row label for the signed-in Seerr username.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get seerrSummaryUserLabel;

  /// Metadata row label for the active Seerr auth mode.
  ///
  /// In en, this message translates to:
  /// **'Sign-In Mode'**
  String get seerrSummaryAuthModeLabel;

  /// Metadata row label for the reported Seerr server version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get seerrSummaryVersionLabel;

  /// Notice banner title shown in Settings when the Seerr session expired.
  ///
  /// In en, this message translates to:
  /// **'Session expired'**
  String get seerrSessionExpiredBannerTitle;

  /// Notice banner message explaining how to reconnect an expired Seerr session.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr session has expired. Re-enter your password to reconnect.'**
  String get seerrSessionExpiredBannerMessage;

  /// Notice banner title shown when encrypted Seerr credentials cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Encrypted keyring unavailable'**
  String get seerrVaultErrorBannerTitle;

  /// Action button retrying reading Seerr credentials from the OS keyring.
  ///
  /// In en, this message translates to:
  /// **'Retry Keyring'**
  String get seerrVaultErrorRetryButton;

  /// Confirmation dialog title before signing out of Seerr.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Seerr?'**
  String get seerrDisconnectDialogTitle;

  /// Confirmation dialog body explaining local Seerr credential removal.
  ///
  /// In en, this message translates to:
  /// **'This signs out your Seerr session and removes Seerr credentials from this device. Jellyfin credentials and preferences remain untouched.'**
  String get seerrDisconnectDialogMessage;

  /// Confirm button label inside the Seerr disconnect dialog.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get seerrDisconnectDialogConfirm;

  /// Cancel button label inside the Seerr disconnect dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get seerrDisconnectDialogCancel;

  /// Empty-state heading when settings.integrations slot has zero active sections.
  ///
  /// In en, this message translates to:
  /// **'No Integrations Installed Yet'**
  String get integrationsEmptyTitle;

  /// Empty-state explanation for settings.integrations slot.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin and Seerr server connectors will appear in this slot once connector modules are added.'**
  String get integrationsEmptyMessage;

  /// Empty-state heading when settings.components slot has zero active sections.
  ///
  /// In en, this message translates to:
  /// **'No UI Component Extensions Yet'**
  String get componentsEmptyTitle;

  /// Empty-state explanation for settings.components slot.
  ///
  /// In en, this message translates to:
  /// **'Dynamic UI component injectors and layout extensions will appear here when registered.'**
  String get componentsEmptyMessage;

  /// Notice title shown in About & Diagnostics when all diagnostic sections are toggled off.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics Sections Disabled'**
  String get diagnosticsEmptyTitle;

  /// Notice explanation shown when all diagnostic sections are disabled.
  ///
  /// In en, this message translates to:
  /// **'Runtime diagnostics sections are currently turned off in Modules & Feature Flags.'**
  String get diagnosticsEmptyMessage;

  /// Shortcut button opening Modules & Feature Flags from About & Diagnostics.
  ///
  /// In en, this message translates to:
  /// **'Open Modules & Flags'**
  String get diagnosticsEmptyAction;

  /// Primary localized greeting headline powered by openfin_core.
  ///
  /// In en, this message translates to:
  /// **'Hello, {applicationName}!'**
  String bootstrapGreetingHeadline(String applicationName);

  /// Subtitle confirming offline connection to openfin_core.
  ///
  /// In en, this message translates to:
  /// **'Connected locally to {corePackage}. Modular Liquid Glass runtime active.'**
  String bootstrapGreetingSubtitle(String corePackage);

  /// Badge displaying the active normalized language code resolved by openfin_core.
  ///
  /// In en, this message translates to:
  /// **'Locale: {localeCode}'**
  String bootstrapGreetingLocaleBadge(String localeCode);

  /// Notice shown when openfin_core falls back to English for an unsupported device locale.
  ///
  /// In en, this message translates to:
  /// **'Your device language is not supported yet. Displaying English fallback.'**
  String get bootstrapGreetingFallbackNotice;

  /// Banner heading above the unsupported device locale fallback notice.
  ///
  /// In en, this message translates to:
  /// **'Language Fallback Active'**
  String get bootstrapGreetingFallbackTitle;

  /// Accessibility label announced while resolving local diagnostics from openfin_core.
  ///
  /// In en, this message translates to:
  /// **'Loading Openfin diagnostics'**
  String get bootstrapGreetingLoadingLabel;

  /// Heading above viewport breakpoint and transparency mode readouts in Diagnostics.
  ///
  /// In en, this message translates to:
  /// **'Runtime Layout & Glass Status'**
  String get diagnosticsRuntimeSectionTitle;

  /// Diagnostic badge reporting the active OpenfinBreakpoint.
  ///
  /// In en, this message translates to:
  /// **'Breakpoint: {breakpointName}'**
  String diagnosticsBreakpointLabel(String breakpointName);

  /// Display label for OpenfinBreakpoint.compact.
  ///
  /// In en, this message translates to:
  /// **'Compact (< 600dp)'**
  String get diagnosticsBreakpointCompact;

  /// Display label for OpenfinBreakpoint.medium.
  ///
  /// In en, this message translates to:
  /// **'Medium (600–1024dp)'**
  String get diagnosticsBreakpointMedium;

  /// Display label for OpenfinBreakpoint.expanded.
  ///
  /// In en, this message translates to:
  /// **'Expanded (>= 1024dp)'**
  String get diagnosticsBreakpointExpanded;

  /// Diagnostic badge when full Liquid Glass translucency is active.
  ///
  /// In en, this message translates to:
  /// **'Mode: Liquid Glass'**
  String get diagnosticsTransparencyLiquidGlass;

  /// Diagnostic badge when user Reduced Transparency preference is active.
  ///
  /// In en, this message translates to:
  /// **'Mode: Reduced Transparency (User)'**
  String get diagnosticsTransparencyReducedUser;

  /// Diagnostic badge when OS high-contrast accessibility forces Reduced Transparency.
  ///
  /// In en, this message translates to:
  /// **'Mode: Reduced Transparency (OS)'**
  String get diagnosticsTransparencyReducedOs;

  /// Heading above the interactive Glass surface tier and atomic component gallery.
  ///
  /// In en, this message translates to:
  /// **'Liquid Glass Tiers & Components'**
  String get glassGallerySectionTitle;

  /// Subtitle explaining the Glass surface gallery and GPU blur discipline.
  ///
  /// In en, this message translates to:
  /// **'Preview all four surface tiers and atomic components. Nested gallery cards keep blur disabled to honor the <= 2 blur budget.'**
  String get glassGallerySectionSubtitle;

  /// Localized short badge label for GlassSurfaceLevel.subtle.
  ///
  /// In en, this message translates to:
  /// **'Subtle'**
  String get glassTierSubtleBadge;

  /// Localized short badge label for GlassSurfaceLevel.regular.
  ///
  /// In en, this message translates to:
  /// **'Regular'**
  String get glassTierRegularBadge;

  /// Localized short badge label for GlassSurfaceLevel.elevated.
  ///
  /// In en, this message translates to:
  /// **'Elevated'**
  String get glassTierElevatedBadge;

  /// Localized short badge label for GlassSurfaceLevel.dock.
  ///
  /// In en, this message translates to:
  /// **'Dock'**
  String get glassTierDockBadge;

  /// Gallery label for GlassSurfaceLevel.subtle.
  ///
  /// In en, this message translates to:
  /// **'Subtle Tier'**
  String get glassTierSubtleTitle;

  /// Gallery description for GlassSurfaceLevel.subtle.
  ///
  /// In en, this message translates to:
  /// **'0 blur • Scrolling cards & inline items'**
  String get glassTierSubtleDescription;

  /// Gallery label for GlassSurfaceLevel.regular.
  ///
  /// In en, this message translates to:
  /// **'Regular Tier'**
  String get glassTierRegularTitle;

  /// Gallery description for GlassSurfaceLevel.regular.
  ///
  /// In en, this message translates to:
  /// **'Blur 16 • Floating Master & Detail panes'**
  String get glassTierRegularDescription;

  /// Gallery label for GlassSurfaceLevel.elevated.
  ///
  /// In en, this message translates to:
  /// **'Elevated Tier'**
  String get glassTierElevatedTitle;

  /// Gallery description for GlassSurfaceLevel.elevated.
  ///
  /// In en, this message translates to:
  /// **'Blur 22 • Modals, sheets & HUD overlays'**
  String get glassTierElevatedDescription;

  /// Gallery label for GlassSurfaceLevel.dock.
  ///
  /// In en, this message translates to:
  /// **'Dock Tier'**
  String get glassTierDockTitle;

  /// Gallery description for GlassSurfaceLevel.dock.
  ///
  /// In en, this message translates to:
  /// **'Blur 26 • Floating bottom navigation pill'**
  String get glassTierDockDescription;

  /// Sample primary button label in the Glass component gallery.
  ///
  /// In en, this message translates to:
  /// **'Primary Action'**
  String get glassGallerySamplePrimaryButton;

  /// Sample secondary button label in the Glass component gallery.
  ///
  /// In en, this message translates to:
  /// **'Secondary Glass'**
  String get glassGallerySampleSecondaryButton;

  /// Sample chip label in the Glass component gallery.
  ///
  /// In en, this message translates to:
  /// **'Selected Chip'**
  String get glassGallerySampleChipLabel;

  /// Sample watch-progress accessibility label in the Glass surface gallery.
  ///
  /// In en, this message translates to:
  /// **'{percent}% watched'**
  String glassGallerySampleProgressLabel(int percent);

  /// Fallback heading shown when ModuleErrorBoundaryWidget isolates a section failure.
  ///
  /// In en, this message translates to:
  /// **'Section unavailable'**
  String get moduleErrorFallbackTitle;

  /// Fallback explanation shown when ModuleErrorBoundaryWidget isolates a section failure.
  ///
  /// In en, this message translates to:
  /// **'This section encountered an unexpected error and was safely isolated.'**
  String get moduleErrorFallbackMessage;

  /// Retry CTA button label inside ModuleErrorBoundaryWidget.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get moduleErrorRetryButton;

  /// Heading displayed on non-blocking Glass error banners.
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

  /// Display title for the settings.section.component_variants feature flag.
  ///
  /// In en, this message translates to:
  /// **'UI Component Customization'**
  String get flagSettingsSectionComponentVariantsTitle;

  /// Description for the settings.section.component_variants feature flag.
  ///
  /// In en, this message translates to:
  /// **'Enables live visual component variant customization and interactive preview in Settings → UI Components.'**
  String get flagSettingsSectionComponentVariantsDescription;

  /// Display title for the component.carousel.spotlight_backdrop feature flag.
  ///
  /// In en, this message translates to:
  /// **'Spotlight Backdrop Carousel (16:9)'**
  String get flagComponentCarouselSpotlightBackdropTitle;

  /// Description for the component.carousel.spotlight_backdrop feature flag.
  ///
  /// In en, this message translates to:
  /// **'Unlocks the wide 16:9 cinematic spotlight backdrop variant for Media Carousels.'**
  String get flagComponentCarouselSpotlightBackdropDescription;

  /// Display title for the media.carousel customizable component family.
  ///
  /// In en, this message translates to:
  /// **'Media Carousel'**
  String get componentSlotMediaCarouselTitle;

  /// Description for the media.carousel customizable component family.
  ///
  /// In en, this message translates to:
  /// **'Choose how horizontal media rails render across libraries, discovery rows, and home sections.'**
  String get componentSlotMediaCarouselDescription;

  /// Display title for the default 2:3 Classic Poster Rail carousel variant.
  ///
  /// In en, this message translates to:
  /// **'Classic Poster Rail'**
  String get componentVariantCarouselClassicPosterTitle;

  /// Description for the default 2:3 Classic Poster Rail carousel variant.
  ///
  /// In en, this message translates to:
  /// **'Dense horizontal scrolling rail with vertical 2:3 cinema posters, crisp specular borders, and compact metadata.'**
  String get componentVariantCarouselClassicPosterDescription;

  /// Aspect-ratio badge label for the Classic Poster Rail variant.
  ///
  /// In en, this message translates to:
  /// **'2:3 Poster'**
  String get componentVariantCarouselClassicPosterRatioBadge;

  /// Display title for the 16:9 Spotlight Backdrop Carousel variant.
  ///
  /// In en, this message translates to:
  /// **'Spotlight Backdrop Carousel'**
  String get componentVariantCarouselSpotlightBackdropTitle;

  /// Description for the 16:9 Spotlight Backdrop Carousel variant.
  ///
  /// In en, this message translates to:
  /// **'Wide 16:9 cinematic backdrop cards with calibrated readability scrims, prominent titles, and peeking focus scale.'**
  String get componentVariantCarouselSpotlightBackdropDescription;

  /// Aspect-ratio badge label for the Spotlight Backdrop Carousel variant.
  ///
  /// In en, this message translates to:
  /// **'16:9 Backdrop'**
  String get componentVariantCarouselSpotlightBackdropRatioBadge;

  /// Section heading for Settings → UI Components.
  ///
  /// In en, this message translates to:
  /// **'UI Components'**
  String get componentVariantsSectionTitle;

  /// Section subtitle explaining live component variant hot-swapping.
  ///
  /// In en, this message translates to:
  /// **'Hot-swap visual layouts live across Openfin without reloading data or losing state.'**
  String get componentVariantsSectionSubtitle;

  /// Badge marking the currently active component variant.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get componentVariantActiveBadge;

  /// Badge marking a component slot's built-in fallback default variant.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get componentVariantDefaultBadge;

  /// Button label resetting a component family back to its default variant.
  ///
  /// In en, this message translates to:
  /// **'Reset to Default'**
  String get componentVariantResetToDefaultButton;

  /// Recovery button label shown inside an error boundary when a non-default variant crashes.
  ///
  /// In en, this message translates to:
  /// **'Reset to Default Variant'**
  String get componentVariantErrorResetToDefaultButton;

  /// CTA button label in the UI Components empty state jumping to Modules & Feature Flags.
  ///
  /// In en, this message translates to:
  /// **'Open Modules & Flags'**
  String get componentsEmptyAction;

  /// Heading for the live Media Carousel preview card in Settings → UI Components.
  ///
  /// In en, this message translates to:
  /// **'Interactive Live Preview'**
  String get componentPreviewTitle;

  /// Helper subtitle explaining the interactive live preview.
  ///
  /// In en, this message translates to:
  /// **'Switch variants or preview states to inspect layout, skeletons, empty states, and tap behavior live.'**
  String get componentPreviewSubtitle;

  /// Segmented control label for the populated sample items preview state.
  ///
  /// In en, this message translates to:
  /// **'Populated'**
  String get componentPreviewModePopulated;

  /// Segmented control label for the loading skeleton preview state.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get componentPreviewModeLoading;

  /// Segmented control label for the empty-state preview mode.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get componentPreviewModeEmpty;

  /// Section title rendered inside the live preview Media Carousel.
  ///
  /// In en, this message translates to:
  /// **'Featured Library'**
  String get componentPreviewCarouselTitle;

  /// Section subtitle rendered inside the live preview Media Carousel.
  ///
  /// In en, this message translates to:
  /// **'Offline deterministic preview items'**
  String get componentPreviewCarouselSubtitle;

  /// Localized empty-state heading rendered inside the Media Carousel when items are empty.
  ///
  /// In en, this message translates to:
  /// **'No media items yet'**
  String get componentPreviewEmptyTitle;

  /// Localized empty-state body rendered inside the Media Carousel when items are empty.
  ///
  /// In en, this message translates to:
  /// **'Connect a Jellyfin or Seerr server or add items to this collection to populate the carousel.'**
  String get componentPreviewEmptyMessage;

  /// Trailing header button label inside the live preview Media Carousel.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get componentPreviewSeeAllLabel;

  /// Notice message shown when the user taps See All in the live preview.
  ///
  /// In en, this message translates to:
  /// **'Triggered See All callback from the active Media Carousel variant.'**
  String get componentPreviewSeeAllTappedMessage;

  /// Notice message shown when the user taps a sample media item in the live preview.
  ///
  /// In en, this message translates to:
  /// **'Selected \"{itemTitle}\" via the shared Media Carousel contract.'**
  String componentPreviewItemTappedMessage(String itemTitle);

  /// Title for deterministic sample media item 1 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'Solaris Horizon'**
  String get componentPreviewSampleOneTitle;

  /// Subtitle for deterministic sample media item 1 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'2024 • Sci-Fi'**
  String get componentPreviewSampleOneSubtitle;

  /// Status badge for deterministic sample media item 1 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get componentPreviewSampleOneBadge;

  /// Title for deterministic sample media item 2 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'Midnight Harbour'**
  String get componentPreviewSampleTwoTitle;

  /// Subtitle for deterministic sample media item 2 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'2023 • Thriller'**
  String get componentPreviewSampleTwoSubtitle;

  /// Status badge for deterministic sample media item 2 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get componentPreviewSampleTwoBadge;

  /// Title for deterministic sample media item 3 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'Glass Observatory'**
  String get componentPreviewSampleThreeTitle;

  /// Subtitle for deterministic sample media item 3 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'2025 • Documentary'**
  String get componentPreviewSampleThreeSubtitle;

  /// Status badge for deterministic sample media item 3 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get componentPreviewSampleThreeBadge;

  /// Title for deterministic sample media item 4 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'Velvet Orbit'**
  String get componentPreviewSampleFourTitle;

  /// Subtitle for deterministic sample media item 4 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'2022 • Drama'**
  String get componentPreviewSampleFourSubtitle;

  /// Status badge for deterministic sample media item 4 in the live preview.
  ///
  /// In en, this message translates to:
  /// **'4K HDR'**
  String get componentPreviewSampleFourBadge;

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

  /// Title for the Catalogue discovery filters feature flag.
  ///
  /// In en, this message translates to:
  /// **'Catalogue Discovery Filters'**
  String get flagSectionCatalogueFiltersTitle;

  /// Description for the Catalogue discovery filters feature flag.
  ///
  /// In en, this message translates to:
  /// **'Shows the Filter trigger button and Glass Filter Popup inside Catalogue Movies and Series tabs.'**
  String get flagSectionCatalogueFiltersDescription;

  /// Title for the Catalogue Trending section feature flag.
  ///
  /// In en, this message translates to:
  /// **'Catalogue For You — Trending'**
  String get flagSectionCatalogueTrendingTitle;

  /// Description for the Catalogue Trending section feature flag.
  ///
  /// In en, this message translates to:
  /// **'Displays Seerr Trending movies and series inside the Catalogue For You discovery hub.'**
  String get flagSectionCatalogueTrendingDescription;

  /// Title for the Library sort and filter popup feature flag.
  ///
  /// In en, this message translates to:
  /// **'Library Sort & Filters'**
  String get flagSectionLibraryFiltersTitle;

  /// Description for the Library sort and filter popup feature flag.
  ///
  /// In en, this message translates to:
  /// **'Shows the Filter trigger button and unified Glass Filter Popup inside the Jellyfin Library.'**
  String get flagSectionLibraryFiltersDescription;

  /// Display title for the section.detail.jellyfin_cross_link feature flag.
  ///
  /// In en, this message translates to:
  /// **'Detail — Jellyfin Availability & Quick Open'**
  String get flagSectionDetailJellyfinCrossLinkTitle;

  /// Description for the section.detail.jellyfin_cross_link feature flag.
  ///
  /// In en, this message translates to:
  /// **'Matches Seerr Catalogue items against your Jellyfin library to show an availability badge and Open on Jellyfin action.'**
  String get flagSectionDetailJellyfinCrossLinkDescription;

  /// Display title for the media.detail customizable component family.
  ///
  /// In en, this message translates to:
  /// **'Media Detail'**
  String get componentSlotMediaDetailTitle;

  /// Description for the media.detail customizable component family.
  ///
  /// In en, this message translates to:
  /// **'Choose how Movie and Series detail screens render across Library and Catalogue.'**
  String get componentSlotMediaDetailDescription;

  /// Display title for the default Standard Poster Media Detail layout variant.
  ///
  /// In en, this message translates to:
  /// **'Standard Poster Detail'**
  String get componentVariantDetailStandardPosterTitle;

  /// Description for the default Standard Poster Media Detail layout variant.
  ///
  /// In en, this message translates to:
  /// **'Clean horizontal 2:3 poster header paired with configurable metadata pills, contextual actions, and season/episode browsing.'**
  String get componentVariantDetailStandardPosterDescription;

  /// Layout badge label for the Standard Poster Media Detail variant.
  ///
  /// In en, this message translates to:
  /// **'2:3 Standard'**
  String get componentVariantDetailStandardPosterRatioBadge;

  /// Glass pill tab label for the General tab inside Settings → UI Components.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsComponentsTabGeneral;

  /// Glass pill tab label for the Catalogue tab inside Settings → UI Components.
  ///
  /// In en, this message translates to:
  /// **'Catalogue'**
  String get settingsComponentsTabCatalogue;

  /// Glass pill tab label for the Library tab inside Settings → UI Components.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get settingsComponentsTabLibrary;

  /// Glass pill tab label for the Media Detail tab inside Settings → UI Components.
  ///
  /// In en, this message translates to:
  /// **'Media Detail'**
  String get settingsComponentsTabMediaDetail;

  /// Glass pill tab label for the Theme tab inside Settings → Appearance & Language.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsAppearanceTabTheme;

  /// Glass pill tab label for the Language tab inside Settings → Appearance & Language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsAppearanceTabLanguage;

  /// Glass pill tab label for the Accessibility tab inside Settings → Appearance & Language.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get settingsAppearanceTabAccessibility;

  /// Glass pill tab label for the Modules tab inside Settings → Modules & Feature Flags.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get settingsModulesTabModules;

  /// Glass pill tab label for the Sections tab inside Settings → Modules & Feature Flags.
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get settingsModulesTabSections;

  /// Empty-state title inside Settings → UI Components → Catalogue when no slot entries are registered.
  ///
  /// In en, this message translates to:
  /// **'No Catalogue Components Yet'**
  String get componentsCatalogueEmptyTitle;

  /// Empty-state explanation inside Settings → UI Components → Catalogue.
  ///
  /// In en, this message translates to:
  /// **'Catalogue-specific layout variants and discovery component options will appear here once registered.'**
  String get componentsCatalogueEmptyMessage;

  /// Empty-state title inside Settings → UI Components → Library when no slot entries are registered.
  ///
  /// In en, this message translates to:
  /// **'No Library Components Yet'**
  String get componentsLibraryEmptyTitle;

  /// Empty-state explanation inside Settings → UI Components → Library.
  ///
  /// In en, this message translates to:
  /// **'Library-specific grid, poster, and collection component options will appear here once registered.'**
  String get componentsLibraryEmptyMessage;

  /// Section header title above the 10 live Media Detail metadata pill visibility switches.
  ///
  /// In en, this message translates to:
  /// **'Metadata Pills'**
  String get mediaDetailPillsSectionTitle;

  /// Section header subtitle explaining the 10 Media Detail metadata pill visibility toggles.
  ///
  /// In en, this message translates to:
  /// **'Choose which metadata and technical pills appear on Movie and Series detail screens.'**
  String get mediaDetailPillsSectionSubtitle;

  /// Switch title for toggling the Release Year / Premiere–End Year pill on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Release Year'**
  String get mediaDetailPillReleaseYearTitle;

  /// Switch subtitle for the Release Year pill toggle.
  ///
  /// In en, this message translates to:
  /// **'Shows the release year for movies or premiere–end year range for series.'**
  String get mediaDetailPillReleaseYearSubtitle;

  /// Switch title for toggling the Runtime / Seasons pill on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Runtime / Seasons'**
  String get mediaDetailPillRuntimeOrSeasonsTitle;

  /// Switch subtitle for the Runtime / Seasons pill toggle.
  ///
  /// In en, this message translates to:
  /// **'Shows movie runtime or series season count and average episode duration.'**
  String get mediaDetailPillRuntimeOrSeasonsSubtitle;

  /// Switch title for toggling the Community / TMDB rating pill on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get mediaDetailPillRatingTitle;

  /// Switch subtitle for the Rating pill toggle.
  ///
  /// In en, this message translates to:
  /// **'Shows the community or TMDB star rating score.'**
  String get mediaDetailPillRatingSubtitle;

  /// Switch title for toggling the Content Rating / age certification pill on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Content Rating'**
  String get mediaDetailPillContentRatingTitle;

  /// Switch subtitle for the Content Rating pill toggle.
  ///
  /// In en, this message translates to:
  /// **'Shows the age certification badge such as PG-13 or TV-MA.'**
  String get mediaDetailPillContentRatingSubtitle;

  /// Switch title for toggling the contextual Status pill on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get mediaDetailPillStatusTitle;

  /// Switch subtitle for the Status pill toggle.
  ///
  /// In en, this message translates to:
  /// **'Shows broadcast status, watched state, or Seerr availability status.'**
  String get mediaDetailPillStatusSubtitle;

  /// Switch title for toggling the Genres pill row on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get mediaDetailPillGenresTitle;

  /// Switch subtitle for the Genres pill toggle.
  ///
  /// In en, this message translates to:
  /// **'Shows the genre tags row under the header.'**
  String get mediaDetailPillGenresSubtitle;

  /// Switch title for toggling the Video Quality pill group on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Video Quality'**
  String get mediaDetailPillVideoQualityTitle;

  /// Switch subtitle for the Video Quality pill toggle.
  ///
  /// In en, this message translates to:
  /// **'Shows resolution, HDR/Dolby Vision, and video codec badges.'**
  String get mediaDetailPillVideoQualitySubtitle;

  /// Switch title for toggling the Audio Quality pill group on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Audio Quality'**
  String get mediaDetailPillAudioQualityTitle;

  /// Switch subtitle for the Audio Quality pill toggle.
  ///
  /// In en, this message translates to:
  /// **'Shows audio format and channel layout badges.'**
  String get mediaDetailPillAudioQualitySubtitle;

  /// Switch title for toggling the Audio Languages pill group on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Audio Languages'**
  String get mediaDetailPillAudioLanguagesTitle;

  /// Switch subtitle for the Audio Languages pill toggle.
  ///
  /// In en, this message translates to:
  /// **'Shows available audio track language pills independently from subtitles.'**
  String get mediaDetailPillAudioLanguagesSubtitle;

  /// Switch title for toggling the Subtitle Languages pill group on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Languages'**
  String get mediaDetailPillSubtitleLanguagesTitle;

  /// Switch subtitle for the Subtitle Languages pill toggle.
  ///
  /// In en, this message translates to:
  /// **'Shows available subtitle language pills independently from audio tracks.'**
  String get mediaDetailPillSubtitleLanguagesSubtitle;

  /// Scoped reset button label inside Settings → UI Components → General.
  ///
  /// In en, this message translates to:
  /// **'Reset General Components to Defaults'**
  String get componentsGeneralResetButton;

  /// Confirmation dialog title before resetting General UI component variants.
  ///
  /// In en, this message translates to:
  /// **'Reset General Components?'**
  String get componentsGeneralResetDialogTitle;

  /// Confirmation dialog message explaining the scope of resetting General UI components.
  ///
  /// In en, this message translates to:
  /// **'This resets the Media Carousel variant back to its default. Media Detail pills, Theme, Modules, and Integrations remain untouched.'**
  String get componentsGeneralResetDialogMessage;

  /// Scoped reset button label inside Settings → UI Components → Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Reset Media Detail to Defaults'**
  String get componentsMediaDetailResetButton;

  /// Confirmation dialog title before resetting Media Detail pills and variant.
  ///
  /// In en, this message translates to:
  /// **'Reset Media Detail Settings?'**
  String get componentsMediaDetailResetDialogTitle;

  /// Confirmation dialog message explaining the scope of resetting Media Detail settings.
  ///
  /// In en, this message translates to:
  /// **'This turns all Media Detail metadata pills, credits & cast toggles, and ambient trailer autoplay back ON, and resets the Media Detail layout variant to default. General components, Theme, Modules, and Integrations remain untouched.'**
  String get componentsMediaDetailResetDialogMessage;

  /// Confirm button label inside UI Components reset confirmation dialogs.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get componentsResetDialogConfirm;

  /// Cancel button label inside UI Components reset confirmation dialogs.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get componentsResetDialogCancel;

  /// Title for capability.player.enabled feature flag.
  ///
  /// In en, this message translates to:
  /// **'Integrated Video Player'**
  String get flagCapabilityPlayerEnabledTitle;

  /// Description for capability.player.enabled feature flag.
  ///
  /// In en, this message translates to:
  /// **'Enable the built-in fullscreen Jellyfin video player and Play, Resume, and Restart actions across Library and Media Detail.'**
  String get flagCapabilityPlayerEnabledDescription;

  /// Title for player.feature.skip_segments feature flag.
  ///
  /// In en, this message translates to:
  /// **'Skip Intro, Outro & Recap'**
  String get flagPlayerFeatureSkipSegmentsTitle;

  /// Description for player.feature.skip_segments feature flag.
  ///
  /// In en, this message translates to:
  /// **'Query Jellyfin MediaSegments and display floating Liquid Glass skip pills during Intro, Outro, and Recap segments.'**
  String get flagPlayerFeatureSkipSegmentsDescription;

  /// Title for player.feature.autoplay_next_episode feature flag.
  ///
  /// In en, this message translates to:
  /// **'Auto-Play Next Episode'**
  String get flagPlayerFeatureAutoplayNextEpisodeTitle;

  /// Description for player.feature.autoplay_next_episode feature flag.
  ///
  /// In en, this message translates to:
  /// **'Display the Up Next countdown card during episode outros and transition seamlessly to the next eligible episode.'**
  String get flagPlayerFeatureAutoplayNextEpisodeDescription;

  /// Tab label for the Player tab inside Settings → UI Components.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get settingsComponentsTabPlayer;

  /// Title for the video.player.hud injectable component slot.
  ///
  /// In en, this message translates to:
  /// **'Video Player HUD'**
  String get componentSlotVideoPlayerHudTitle;

  /// Description for the video.player.hud injectable component slot.
  ///
  /// In en, this message translates to:
  /// **'Choose the fullscreen playback overlay style displayed during Jellyfin video streaming.'**
  String get componentSlotVideoPlayerHudDescription;

  /// Title for the default player.hud.liquid_glass variant.
  ///
  /// In en, this message translates to:
  /// **'Liquid Glass HUD'**
  String get componentVariantPlayerHudLiquidGlassTitle;

  /// Description for the default player.hud.liquid_glass variant.
  ///
  /// In en, this message translates to:
  /// **'Round translucent glass controls, anchored bottom-right popovers, vertical swipe bars, and zero-blur auto-hide.'**
  String get componentVariantPlayerHudLiquidGlassDescription;

  /// Compact pill badge for the Liquid Glass HUD variant.
  ///
  /// In en, this message translates to:
  /// **'HUD'**
  String get componentVariantPlayerHudLiquidGlassRatioBadge;

  /// Section header for text subtitle appearance controls.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Appearance'**
  String get settingsPlayerSubtitleSectionTitle;

  /// Subtitle describing text subtitle appearance controls.
  ///
  /// In en, this message translates to:
  /// **'Customize text subtitle styling with a live cinema preview.'**
  String get settingsPlayerSubtitleSectionSubtitle;

  /// Switch label toggling the dark background box behind text subtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Background'**
  String get settingsPlayerSubtitleBackgroundTitle;

  /// Switch subtitle explaining the subtitle background toggle.
  ///
  /// In en, this message translates to:
  /// **'Display a translucent dark backdrop behind subtitle lines for improved contrast.'**
  String get settingsPlayerSubtitleBackgroundSubtitle;

  /// Slider label controlling subtitle background opacity.
  ///
  /// In en, this message translates to:
  /// **'Background Opacity'**
  String get settingsPlayerSubtitleOpacityTitle;

  /// Slider label controlling text subtitle font size.
  ///
  /// In en, this message translates to:
  /// **'Font Size'**
  String get settingsPlayerSubtitleFontSizeTitle;

  /// Heading above the live subtitle preview frame.
  ///
  /// In en, this message translates to:
  /// **'Live Preview'**
  String get settingsPlayerSubtitleLivePreviewTitle;

  /// Sample subtitle text rendered inside the live preview frame.
  ///
  /// In en, this message translates to:
  /// **'The truth is hidden beneath the glass.'**
  String get settingsPlayerSubtitleLivePreviewSample;

  /// Helper note explaining which subtitle formats respect styling overrides.
  ///
  /// In en, this message translates to:
  /// **'Applies to plain-text subtitles (SRT, VTT). Styled (ASS/SSA) and bitmap (PGS/VOBSUB) subtitles preserve their native rendering.'**
  String get settingsPlayerSubtitleFormatNote;

  /// Scoped reset button inside Settings → UI Components → Player.
  ///
  /// In en, this message translates to:
  /// **'Reset Player Settings to Defaults'**
  String get componentsPlayerResetButton;

  /// Confirmation dialog title before resetting Player HUD and subtitle appearance.
  ///
  /// In en, this message translates to:
  /// **'Reset Player Settings?'**
  String get componentsPlayerResetDialogTitle;

  /// Confirmation dialog message explaining the scope of resetting Player settings.
  ///
  /// In en, this message translates to:
  /// **'This resets subtitle appearance preferences and the Video Player HUD variant back to their defaults. Other tabs, Theme, Modules, and Integrations remain untouched.'**
  String get componentsPlayerResetDialogMessage;

  /// Display title for the section.catalogue.recommendations feature flag.
  ///
  /// In en, this message translates to:
  /// **'Catalogue For You — Recommended For You'**
  String get flagSectionCatalogueRecommendationsTitle;

  /// Description for the section.catalogue.recommendations feature flag.
  ///
  /// In en, this message translates to:
  /// **'Displays a contextualized recommendation rail seeded from recent Jellyfin watches/favorites or Seerr requests.'**
  String get flagSectionCatalogueRecommendationsDescription;

  /// Display title for the section.catalogue.watchlist feature flag.
  ///
  /// In en, this message translates to:
  /// **'Catalogue For You — My Wishlist'**
  String get flagSectionCatalogueWatchlistTitle;

  /// Description for the section.catalogue.watchlist feature flag.
  ///
  /// In en, this message translates to:
  /// **'Displays your native Seerr Watchlist carousel in the Catalogue For You hub.'**
  String get flagSectionCatalogueWatchlistDescription;

  /// Display title for the section.catalogue.recent_requests feature flag.
  ///
  /// In en, this message translates to:
  /// **'Catalogue For You — My Recent Requests'**
  String get flagSectionCatalogueRecentRequestsTitle;

  /// Description for the section.catalogue.recent_requests feature flag.
  ///
  /// In en, this message translates to:
  /// **'Displays your personal Seerr media requests with live status badges in the Catalogue For You hub.'**
  String get flagSectionCatalogueRecentRequestsDescription;

  /// Display title for the section.catalogue.popular_movies feature flag.
  ///
  /// In en, this message translates to:
  /// **'Catalogue For You — Popular Movies'**
  String get flagSectionCataloguePopularMoviesTitle;

  /// Description for the section.catalogue.popular_movies feature flag.
  ///
  /// In en, this message translates to:
  /// **'Displays the Popular Movies carousel with a See All shortcut in the Catalogue For You hub.'**
  String get flagSectionCataloguePopularMoviesDescription;

  /// Display title for the section.catalogue.popular_series feature flag.
  ///
  /// In en, this message translates to:
  /// **'Catalogue For You — Popular Series'**
  String get flagSectionCataloguePopularSeriesTitle;

  /// Description for the section.catalogue.popular_series feature flag.
  ///
  /// In en, this message translates to:
  /// **'Displays the Popular Series carousel with a See All shortcut in the Catalogue For You hub.'**
  String get flagSectionCataloguePopularSeriesDescription;

  /// Display title for the section.catalogue.upcoming_movies feature flag.
  ///
  /// In en, this message translates to:
  /// **'Catalogue For You — Upcoming Movies'**
  String get flagSectionCatalogueUpcomingMoviesTitle;

  /// Description for the section.catalogue.upcoming_movies feature flag.
  ///
  /// In en, this message translates to:
  /// **'Displays the Upcoming Movies carousel in the Catalogue For You hub.'**
  String get flagSectionCatalogueUpcomingMoviesDescription;

  /// Display title for the section.catalogue.upcoming_series feature flag.
  ///
  /// In en, this message translates to:
  /// **'Catalogue For You — Upcoming Series'**
  String get flagSectionCatalogueUpcomingSeriesTitle;

  /// Description for the section.catalogue.upcoming_series feature flag.
  ///
  /// In en, this message translates to:
  /// **'Displays the Upcoming Series carousel in the Catalogue For You hub.'**
  String get flagSectionCatalogueUpcomingSeriesDescription;

  /// Display title for the player.feature.cast feature flag.
  ///
  /// In en, this message translates to:
  /// **'Video Casting (Chromecast & AirPlay)'**
  String get flagPlayerFeatureCastTitle;

  /// Description for the player.feature.cast feature flag.
  ///
  /// In en, this message translates to:
  /// **'Enables the top-right Cast button in the video player to stream Jellyfin movies and episodes to Chromecast and AirPlay receivers.'**
  String get flagPlayerFeatureCastDescription;

  /// Display title for the capability.detail.trailers feature flag.
  ///
  /// In en, this message translates to:
  /// **'Media Detail Trailers'**
  String get flagCapabilityDetailTrailersTitle;

  /// Description for the capability.detail.trailers feature flag.
  ///
  /// In en, this message translates to:
  /// **'Enables trailer discovery, ambient header previews, and the fullscreen Watch Trailer action in Movie and Series detail views.'**
  String get flagCapabilityDetailTrailersDescription;

  /// Display title for the detail.feature.background_trailer_autoplay feature flag.
  ///
  /// In en, this message translates to:
  /// **'Ambient Background Trailer Preview'**
  String get flagDetailBackgroundTrailerAutoplayTitle;

  /// Description for the detail.feature.background_trailer_autoplay feature flag.
  ///
  /// In en, this message translates to:
  /// **'Automatically crossfades the detail backdrop into a muted, looping trailer preview after a brief settle delay.'**
  String get flagDetailBackgroundTrailerAutoplayDescription;

  /// Section header in Settings -> UI Components -> Media Detail for trailer playback preferences.
  ///
  /// In en, this message translates to:
  /// **'Trailers & Ambient Preview'**
  String get settingsMediaDetailTrailersSectionTitle;

  /// Section subtitle in Settings -> UI Components -> Media Detail for trailer playback preferences.
  ///
  /// In en, this message translates to:
  /// **'Control muted looping trailer previews inside Movie and Series detail headers.'**
  String get settingsMediaDetailTrailersSectionSubtitle;

  /// Hint shown on the disabled ambient trailer autoplay switch when capability.detail.trailers is turned off.
  ///
  /// In en, this message translates to:
  /// **'Enable Media Detail Trailers in Modules & Feature Flags to turn on ambient background previews.'**
  String get settingsMediaDetailTrailersCapabilityDisabledHint;

  /// Display title for capability.vpn.wireguard.enabled.
  ///
  /// In en, this message translates to:
  /// **'Isolated WireGuard VPN Transport'**
  String get flagCapabilityVpnWireguardTitle;

  /// Description for capability.vpn.wireguard.enabled.
  ///
  /// In en, this message translates to:
  /// **'Enables the embedded userspace WireGuard client, fail-closed VPN routing, and dual Web/VPN server URLs.'**
  String get flagCapabilityVpnWireguardDescription;

  /// Display title for section.settings.network_transport.enabled.
  ///
  /// In en, this message translates to:
  /// **'Network & VPN'**
  String get flagSectionSettingsNetworkTransportTitle;

  /// Description for section.settings.network_transport.enabled.
  ///
  /// In en, this message translates to:
  /// **'Shows the Network & VPN transport tab in Settings → Integrations.'**
  String get flagSectionSettingsNetworkTransportDescription;

  /// Heading and tab label for Tab #1 in Settings → Integrations.
  ///
  /// In en, this message translates to:
  /// **'Network & VPN'**
  String get networkTransportIntegrationTitle;

  /// Subtitle explaining Web vs isolated WireGuard VPN routing.
  ///
  /// In en, this message translates to:
  /// **'Route Jellyfin and Seerr directly over HTTPS or exclusively through an isolated in-app WireGuard tunnel.'**
  String get networkTransportIntegrationSubtitle;

  /// Label above the Web vs VPN segmented transport selector.
  ///
  /// In en, this message translates to:
  /// **'Active Transport Mode'**
  String get networkTransportModeLabel;

  /// Segmented option label for direct Web HTTPS transport.
  ///
  /// In en, this message translates to:
  /// **'Web (Direct HTTPS)'**
  String get networkTransportModeWeb;

  /// Segmented option label for isolated WireGuard VPN transport.
  ///
  /// In en, this message translates to:
  /// **'VPN (WireGuard)'**
  String get networkTransportModeVpn;

  /// Info card title displayed in Network & VPN when Web mode is active.
  ///
  /// In en, this message translates to:
  /// **'Direct Web HTTPS Active'**
  String get networkTransportWebModeCardTitle;

  /// Info card body displayed in Network & VPN when Web mode is active.
  ///
  /// In en, this message translates to:
  /// **'Openfin connects directly to your Jellyfin and Seerr servers over HTTPS without routing traffic through a VPN tunnel.'**
  String get networkTransportWebModeCardDescription;

  /// Active transport banner summary on Jellyfin/Seerr tabs when Web mode is selected.
  ///
  /// In en, this message translates to:
  /// **'Direct HTTPS transport is active. Server requests use your Web Mode URL.'**
  String get integrationTransportBannerWebActive;

  /// Active transport banner summary when VPN mode is connected.
  ///
  /// In en, this message translates to:
  /// **'Isolated WireGuard tunnel connected ({profileName}). All server traffic flows through the encrypted tunnel.'**
  String integrationTransportBannerVpnConnected(String profileName);

  /// Active transport banner summary while WireGuard handshake verification is running.
  ///
  /// In en, this message translates to:
  /// **'Verifying WireGuard peer handshake… Direct network traffic is blocked until connected.'**
  String get integrationTransportBannerVpnConnecting;

  /// Active transport banner summary while WireGuard is reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting WireGuard tunnel… Outbound requests remain safely paused.'**
  String get integrationTransportBannerVpnReconnecting;

  /// Active transport banner summary when WireGuard handshake failed.
  ///
  /// In en, this message translates to:
  /// **'WireGuard handshake timed out. All server traffic is blocked to prevent IP leaks.'**
  String get integrationTransportBannerVpnHandshakeFailed;

  /// Active transport banner summary when VPN mode is active and disconnected.
  ///
  /// In en, this message translates to:
  /// **'VPN mode is active while the tunnel is disconnected. Connect WireGuard or switch to Web mode.'**
  String get integrationTransportBannerVpnDisconnected;

  /// Active transport banner summary when VPN mode is active without a saved profile.
  ///
  /// In en, this message translates to:
  /// **'VPN mode is active without a WireGuard profile. Configure a tunnel before connecting servers.'**
  String get integrationTransportBannerVpnSetupRequired;

  /// Trailing button on the active transport banner jumping to Tab #1 Network & VPN.
  ///
  /// In en, this message translates to:
  /// **'Manage Network & VPN'**
  String get integrationTransportBannerManageAction;

  /// Section heading above the 4 WireGuard setup action tiles.
  ///
  /// In en, this message translates to:
  /// **'Configure WireGuard Tunnel'**
  String get wireguardSetupTitle;

  /// Section subtitle above the 4 WireGuard setup action tiles.
  ///
  /// In en, this message translates to:
  /// **'Your keys are encrypted exclusively inside your device keyring and never alter host OS routing.'**
  String get wireguardSetupSubtitle;

  /// Action tile title for importing a .conf file.
  ///
  /// In en, this message translates to:
  /// **'Import .conf File'**
  String get wireguardSetupImportFileTitle;

  /// Action tile subtitle for importing a .conf file.
  ///
  /// In en, this message translates to:
  /// **'Load a standard WireGuard configuration file directly into memory.'**
  String get wireguardSetupImportFileSubtitle;

  /// Action tile title for pasting a .conf text configuration.
  ///
  /// In en, this message translates to:
  /// **'Paste .conf Configuration'**
  String get wireguardSetupPasteTitle;

  /// Action tile subtitle for pasting a .conf text configuration.
  ///
  /// In en, this message translates to:
  /// **'Paste a wg-quick text configuration from your clipboard.'**
  String get wireguardSetupPasteSubtitle;

  /// Action tile title for scanning a WireGuard QR code.
  ///
  /// In en, this message translates to:
  /// **'Scan QR Code'**
  String get wireguardSetupScanQrTitle;

  /// Action tile subtitle when camera QR scanning is available.
  ///
  /// In en, this message translates to:
  /// **'Scan a WireGuard client QR code using your device camera.'**
  String get wireguardSetupScanQrSubtitle;

  /// Action tile subtitle when camera QR scanning is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera QR scanning is unavailable on this device. Import or paste a .conf configuration instead.'**
  String get wireguardSetupScanQrUnavailableSubtitle;

  /// Action tile title for opening the manual WireGuard profile form.
  ///
  /// In en, this message translates to:
  /// **'Enter Manually'**
  String get wireguardSetupManualTitle;

  /// Action tile subtitle for opening the manual WireGuard profile form.
  ///
  /// In en, this message translates to:
  /// **'Configure [Interface] and [Peer] parameters field by field.'**
  String get wireguardSetupManualSubtitle;

  /// Modal dialog heading for pasting a WireGuard .conf text configuration.
  ///
  /// In en, this message translates to:
  /// **'Paste WireGuard Configuration'**
  String get wireguardPasteDialogTitle;

  /// Close button tooltip on the paste WireGuard dialog.
  ///
  /// In en, this message translates to:
  /// **'Close dialog'**
  String get wireguardPasteDialogCloseTooltip;

  /// Multiline hint inside the paste WireGuard .conf text field.
  ///
  /// In en, this message translates to:
  /// **'[Interface]\nPrivateKey = ...\nAddress = 10.8.0.2/32\n\n[Peer]\nPublicKey = ...\nEndpoint = vpn.example.com:51820\nAllowedIPs = 10.8.0.0/24'**
  String get wireguardPasteDialogHint;

  /// Helper text inside the paste WireGuard dialog.
  ///
  /// In en, this message translates to:
  /// **'Comments and wg-quick hooks (PostUp/PostDown) are safely ignored. Temporary paste buffers are wiped on close.'**
  String get wireguardPasteDialogHelper;

  /// Button filling the multiline field from the system clipboard.
  ///
  /// In en, this message translates to:
  /// **'Paste from Clipboard'**
  String get wireguardPasteFromClipboardAction;

  /// Primary submit button inside the paste WireGuard dialog.
  ///
  /// In en, this message translates to:
  /// **'Save & Connect'**
  String get wireguardPasteImportAction;

  /// Cancel button inside the paste WireGuard dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get wireguardPasteCancelAction;

  /// Heading above the manual WireGuard profile creation form.
  ///
  /// In en, this message translates to:
  /// **'New WireGuard Profile'**
  String get wireguardFormCreateTitle;

  /// Heading above the WireGuard profile edit form.
  ///
  /// In en, this message translates to:
  /// **'Edit WireGuard Profile'**
  String get wireguardFormEditTitle;

  /// Field label for the WireGuard profile display name.
  ///
  /// In en, this message translates to:
  /// **'Profile Name'**
  String get wireguardProfileNameLabel;

  /// Hint text for the WireGuard profile display name.
  ///
  /// In en, this message translates to:
  /// **'Home Media VPN'**
  String get wireguardProfileNameHint;

  /// Subheading for [Interface] fields in the WireGuard form.
  ///
  /// In en, this message translates to:
  /// **'Client Interface'**
  String get wireguardInterfaceSectionTitle;

  /// Field label for [Interface] PrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Client Private Key'**
  String get wireguardPrivateKeyLabel;

  /// Hint text for [Interface] PrivateKey when creating a new profile.
  ///
  /// In en, this message translates to:
  /// **'44-character base64 Curve25519 key'**
  String get wireguardPrivateKeyHint;

  /// Masked placeholder shown for PrivateKey when editing an existing profile.
  ///
  /// In en, this message translates to:
  /// **'Saved in secure vault — leave blank to keep'**
  String get wireguardPrivateKeyEditPlaceholder;

  /// Tooltip revealing obscured WireGuard secret key input.
  ///
  /// In en, this message translates to:
  /// **'Show key'**
  String get wireguardShowSecretTooltip;

  /// Tooltip masking WireGuard secret key input.
  ///
  /// In en, this message translates to:
  /// **'Hide key'**
  String get wireguardHideSecretTooltip;

  /// Field label for [Interface] Address.
  ///
  /// In en, this message translates to:
  /// **'Tunnel Address (CIDR)'**
  String get wireguardAddressLabel;

  /// Hint text for [Interface] Address.
  ///
  /// In en, this message translates to:
  /// **'10.8.0.2/32, fd42:42:42::2/64'**
  String get wireguardAddressHint;

  /// Field label for [Interface] DNS.
  ///
  /// In en, this message translates to:
  /// **'Tunnel DNS Servers (Optional)'**
  String get wireguardDnsLabel;

  /// Hint text for [Interface] DNS.
  ///
  /// In en, this message translates to:
  /// **'10.8.0.1'**
  String get wireguardDnsHint;

  /// Field label for [Interface] MTU.
  ///
  /// In en, this message translates to:
  /// **'MTU (1280–1500)'**
  String get wireguardMtuLabel;

  /// Hint text for [Interface] MTU.
  ///
  /// In en, this message translates to:
  /// **'1280'**
  String get wireguardMtuHint;

  /// Subheading for [Peer] fields in the WireGuard form.
  ///
  /// In en, this message translates to:
  /// **'Server Peer'**
  String get wireguardPeerSectionTitle;

  /// Field label for [Peer] PublicKey.
  ///
  /// In en, this message translates to:
  /// **'Server Public Key'**
  String get wireguardPublicKeyLabel;

  /// Hint text for [Peer] PublicKey.
  ///
  /// In en, this message translates to:
  /// **'44-character base64 Curve25519 key'**
  String get wireguardPublicKeyHint;

  /// Field label for [Peer] PresharedKey.
  ///
  /// In en, this message translates to:
  /// **'Preshared Key (Optional)'**
  String get wireguardPresharedKeyLabel;

  /// Hint text for [Peer] PresharedKey.
  ///
  /// In en, this message translates to:
  /// **'Optional 44-character base64 symmetric key'**
  String get wireguardPresharedKeyHint;

  /// Masked placeholder shown for PresharedKey when editing a profile that has a stored PSK.
  ///
  /// In en, this message translates to:
  /// **'Saved in secure vault — leave blank to keep'**
  String get wireguardPresharedKeyEditPlaceholder;

  /// Field label for [Peer] Endpoint.
  ///
  /// In en, this message translates to:
  /// **'Peer Endpoint (host:port)'**
  String get wireguardEndpointLabel;

  /// Hint text for [Peer] Endpoint.
  ///
  /// In en, this message translates to:
  /// **'vpn.example.com:51820'**
  String get wireguardEndpointHint;

  /// Field label for [Peer] AllowedIPs.
  ///
  /// In en, this message translates to:
  /// **'Allowed IPs (CIDR)'**
  String get wireguardAllowedIpsLabel;

  /// Hint text for [Peer] AllowedIPs.
  ///
  /// In en, this message translates to:
  /// **'10.8.0.0/24, 192.168.1.0/24'**
  String get wireguardAllowedIpsHint;

  /// Field label for [Peer] PersistentKeepalive.
  ///
  /// In en, this message translates to:
  /// **'Persistent Keepalive (Seconds, Optional)'**
  String get wireguardKeepaliveLabel;

  /// Hint text for [Peer] PersistentKeepalive.
  ///
  /// In en, this message translates to:
  /// **'25'**
  String get wireguardKeepaliveHint;

  /// Primary submit button on the WireGuard profile form.
  ///
  /// In en, this message translates to:
  /// **'Save & Connect'**
  String get wireguardSaveAndConnectAction;

  /// In-flight button label while WireGuard verifies the peer handshake.
  ///
  /// In en, this message translates to:
  /// **'Verifying Handshake…'**
  String get wireguardConnectingVerifyingHandshakeLabel;

  /// Cancel button closing the WireGuard profile form.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get wireguardCancelEditAction;

  /// Badge label when direct Web HTTPS mode is active.
  ///
  /// In en, this message translates to:
  /// **'Web • Direct HTTPS'**
  String get wireguardStatusWebDirect;

  /// Badge label when WireGuard handshake is verified and connected.
  ///
  /// In en, this message translates to:
  /// **'VPN • Connected'**
  String get wireguardStatusConnected;

  /// Badge label while WireGuard tunnel is connecting.
  ///
  /// In en, this message translates to:
  /// **'VPN • Connecting…'**
  String get wireguardStatusConnecting;

  /// Badge label while WireGuard tunnel is reconnecting.
  ///
  /// In en, this message translates to:
  /// **'VPN • Reconnecting…'**
  String get wireguardStatusReconnecting;

  /// Badge label when WireGuard peer handshake failed.
  ///
  /// In en, this message translates to:
  /// **'VPN • Handshake Failed'**
  String get wireguardStatusHandshakeFailed;

  /// Badge label when WireGuard tunnel is disconnected.
  ///
  /// In en, this message translates to:
  /// **'VPN • Disconnected'**
  String get wireguardStatusDisconnected;

  /// Badge label when VPN mode has no stored profile.
  ///
  /// In en, this message translates to:
  /// **'VPN • Setup Required'**
  String get wireguardStatusSetupRequired;

  /// Badge label when encrypted WireGuard vault access failed.
  ///
  /// In en, this message translates to:
  /// **'VPN • Keyring Error'**
  String get wireguardStatusVaultError;

  /// Telemetry row label for the WireGuard profile name.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get wireguardSummaryProfileNameLabel;

  /// Telemetry row label for the remote UDP peer endpoint.
  ///
  /// In en, this message translates to:
  /// **'Peer Endpoint'**
  String get wireguardSummaryPeerEndpointLabel;

  /// Telemetry row label for client tunnel CIDR addresses.
  ///
  /// In en, this message translates to:
  /// **'Client Tunnel IP'**
  String get wireguardSummaryTunnelIpLabel;

  /// Telemetry row label for the latest verified handshake timestamp.
  ///
  /// In en, this message translates to:
  /// **'Last Handshake'**
  String get wireguardSummaryLastHandshakeLabel;

  /// Formatted handshake timestamp after Noise_IKpsk2 verification.
  ///
  /// In en, this message translates to:
  /// **'Verified ({timestamp})'**
  String wireguardSummaryHandshakeVerifiedValue(String timestamp);

  /// Value shown when no handshake has completed yet.
  ///
  /// In en, this message translates to:
  /// **'Not verified yet'**
  String get wireguardSummaryHandshakePendingValue;

  /// Telemetry row label for cumulative RX/TX bytes.
  ///
  /// In en, this message translates to:
  /// **'Tunnel Traffic'**
  String get wireguardSummaryTrafficLabel;

  /// Formatted RX and TX byte counters.
  ///
  /// In en, this message translates to:
  /// **'↓ {rxFormatted} • ↑ {txFormatted}'**
  String wireguardSummaryTrafficValue(String rxFormatted, String txFormatted);

  /// Button starting the stored WireGuard tunnel.
  ///
  /// In en, this message translates to:
  /// **'Connect Tunnel'**
  String get wireguardActionConnect;

  /// Button retrying handshake after failure or disconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get wireguardActionReconnect;

  /// Button re-verifying handshake and refreshing telemetry on an active tunnel.
  ///
  /// In en, this message translates to:
  /// **'Test Tunnel'**
  String get wireguardActionTestTunnel;

  /// Button opening the existing WireGuard profile in edit mode.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get wireguardActionEditProfile;

  /// Button stopping the active WireGuard tunnel without deleting the profile.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Tunnel'**
  String get wireguardActionDisconnect;

  /// Button opening confirmation to delete the stored WireGuard profile.
  ///
  /// In en, this message translates to:
  /// **'Delete Profile'**
  String get wireguardActionDeleteProfile;

  /// Recovery button switching transport mode from VPN to Web.
  ///
  /// In en, this message translates to:
  /// **'Switch to Web Mode'**
  String get wireguardActionSwitchToWeb;

  /// Confirmation dialog title before deleting the WireGuard profile.
  ///
  /// In en, this message translates to:
  /// **'Delete WireGuard Profile?'**
  String get wireguardDeleteDialogTitle;

  /// Confirmation dialog message before deleting the WireGuard profile.
  ///
  /// In en, this message translates to:
  /// **'This permanently erases the encrypted WireGuard profile and keys from this device. Jellyfin and Seerr credentials remain untouched.'**
  String get wireguardDeleteDialogMessage;

  /// Confirm button label inside the delete WireGuard profile dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete Profile'**
  String get wireguardDeleteDialogConfirm;

  /// Cancel button label inside the delete WireGuard profile dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get wireguardDeleteDialogCancel;

  /// Notice banner title when reading or writing the encrypted WireGuard vault fails.
  ///
  /// In en, this message translates to:
  /// **'Encrypted VPN keyring unavailable'**
  String get wireguardVaultErrorBannerTitle;

  /// Action button retrying WireGuard vault hydration.
  ///
  /// In en, this message translates to:
  /// **'Retry Keyring'**
  String get wireguardVaultErrorRetryButton;

  /// Notice banner title when WireGuard peer handshake times out.
  ///
  /// In en, this message translates to:
  /// **'WireGuard handshake failed'**
  String get wireguardHandshakeTimeoutBannerTitle;

  /// Switch title toggling shared vs separate Web and VPN server URLs.
  ///
  /// In en, this message translates to:
  /// **'Use same URL as Web mode'**
  String get serverUrlUseSameForVpnTitle;

  /// Switch subtitle explaining separate Web and VPN server URLs.
  ///
  /// In en, this message translates to:
  /// **'Turn off when your server uses a different private IP or hostname inside your WireGuard tunnel.'**
  String get serverUrlUseSameForVpnSubtitle;

  /// Field label for Web Mode HTTPS server URL when shared with VPN.
  ///
  /// In en, this message translates to:
  /// **'Web Mode Server URL (HTTPS)'**
  String get serverUrlWebModeLabel;

  /// Field label for Web Mode HTTPS server URL when separate VPN URL is enabled.
  ///
  /// In en, this message translates to:
  /// **'Web Mode Server URL (HTTPS, Optional for VPN-only)'**
  String get serverUrlWebModeOptionalLabel;

  /// Hint text for Web Mode server URL.
  ///
  /// In en, this message translates to:
  /// **'media.example.com or https://media.example.com/jellyfin'**
  String get serverUrlWebModeHint;

  /// Helper text for Web Mode server URL.
  ///
  /// In en, this message translates to:
  /// **'HTTPS is required in Web mode. Leave blank only for pure VPN-only servers.'**
  String get serverUrlWebModeHelper;

  /// Field label for dedicated VPN Mode server URL.
  ///
  /// In en, this message translates to:
  /// **'VPN Mode Server URL'**
  String get serverUrlVpnModeLabel;

  /// Hint text for dedicated VPN Mode server URL.
  ///
  /// In en, this message translates to:
  /// **'https://media.internal or http://10.8.0.10:8096'**
  String get serverUrlVpnModeHint;

  /// Helper text explaining allowed VPN Mode server URLs.
  ///
  /// In en, this message translates to:
  /// **'Supports HTTPS or private tunnel HTTP (RFC1918, CGNAT, IPv6 ULA, AllowedIPs, or tunnel DNS).'**
  String get serverUrlVpnModeHelper;

  /// Connected summary row label for the currently active server URL.
  ///
  /// In en, this message translates to:
  /// **'Active Endpoint'**
  String get serverSummaryActiveEndpointLabel;

  /// Connected summary row label for the configured Web Mode URL.
  ///
  /// In en, this message translates to:
  /// **'Web Mode URL'**
  String get serverSummaryWebEndpointLabel;

  /// Connected summary row label for the configured VPN Mode URL.
  ///
  /// In en, this message translates to:
  /// **'VPN Mode URL'**
  String get serverSummaryVpnEndpointLabel;

  /// Summary value shown when VPN mode reuses the Web Mode URL.
  ///
  /// In en, this message translates to:
  /// **'Same as Web mode'**
  String get serverSummarySameAsWebValue;

  /// Summary value shown when Web Mode URL is omitted for a pure VPN-only server.
  ///
  /// In en, this message translates to:
  /// **'Not configured (VPN-only)'**
  String get serverSummaryNotConfiguredValue;

  /// Button opening the passwordless Edit Server URLs modal dialog.
  ///
  /// In en, this message translates to:
  /// **'Edit Server URLs'**
  String get serverActionEditEndpoints;

  /// Modal dialog heading for editing Web and VPN server URLs.
  ///
  /// In en, this message translates to:
  /// **'Edit Server URLs'**
  String get serverEditEndpointsDialogTitle;

  /// Close button tooltip on the Edit Server URLs dialog.
  ///
  /// In en, this message translates to:
  /// **'Close dialog'**
  String get serverEditEndpointsCloseTooltip;

  /// Primary save button inside the Edit Server URLs dialog.
  ///
  /// In en, this message translates to:
  /// **'Save URLs'**
  String get serverEditEndpointsSaveAction;

  /// Cancel button inside the Edit Server URLs dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get serverEditEndpointsCancelAction;

  /// Banner title when Web mode is active on a VPN-only server configuration.
  ///
  /// In en, this message translates to:
  /// **'Web Mode URL required'**
  String get serverMissingWebUrlBannerTitle;

  /// Banner message when Web mode is active on a VPN-only server configuration.
  ///
  /// In en, this message translates to:
  /// **'This server is configured for VPN-only access. Add a Web Mode HTTPS URL or switch back to VPN mode.'**
  String get serverMissingWebUrlBannerMessage;

  /// Banner title when VPN mode is active without a configured VPN endpoint.
  ///
  /// In en, this message translates to:
  /// **'VPN Mode URL required'**
  String get serverMissingVpnUrlBannerTitle;

  /// Banner message when VPN mode is active without a configured VPN endpoint.
  ///
  /// In en, this message translates to:
  /// **'No VPN Mode URL is configured for this server. Set a VPN endpoint or enable \'Use same URL as Web mode\'.'**
  String get serverMissingVpnUrlBannerMessage;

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

  /// Display title for the player.feature.cast_vpn_relay capability feature flag.
  ///
  /// In en, this message translates to:
  /// **'Cast over WireGuard VPN'**
  String get flagPlayerFeatureCastVpnRelayTitle;

  /// Description for the player.feature.cast_vpn_relay capability feature flag.
  ///
  /// In en, this message translates to:
  /// **'Relay Jellyfin streams locally to Chromecast and AirPlay receivers while WireGuard VPN mode is active.'**
  String get flagPlayerFeatureCastVpnRelayDescription;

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

  /// Display title for the capability.detail.credits feature flag.
  ///
  /// In en, this message translates to:
  /// **'Media Detail Credits & Cast'**
  String get flagCapabilityDetailCreditsTitle;

  /// Description for the capability.detail.credits feature flag.
  ///
  /// In en, this message translates to:
  /// **'Displays directors, creators, writers, studios or networks, and the horizontal cast rail inside Movie and Series detail views.'**
  String get flagCapabilityDetailCreditsDescription;

  /// Section header title above the 3 Media Detail credits visibility switches.
  ///
  /// In en, this message translates to:
  /// **'Credits & Cast'**
  String get mediaDetailCreditsSectionTitle;

  /// Section header subtitle explaining the 3 Media Detail credits visibility toggles.
  ///
  /// In en, this message translates to:
  /// **'Choose which credits and cast sections appear below the synopsis on Media Detail screens.'**
  String get mediaDetailCreditsSectionSubtitle;

  /// Hint banner shown when capability.detail.credits is turned off in Modules & Feature Flags.
  ///
  /// In en, this message translates to:
  /// **'Enable Media Detail Credits & Cast in Modules & Feature Flags to customize these sections.'**
  String get settingsMediaDetailCreditsCapabilityDisabledHint;

  /// Switch title toggling Directors / Creators and Writers rows on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Directors, Creators & Writers'**
  String get mediaDetailCreditsCrewTitle;

  /// Switch subtitle for the Directors, Creators & Writers toggle.
  ///
  /// In en, this message translates to:
  /// **'Show movie directors, series creators, and writers.'**
  String get mediaDetailCreditsCrewSubtitle;

  /// Switch title toggling Studios & Networks rows on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Studios & Networks'**
  String get mediaDetailCreditsStudiosTitle;

  /// Switch subtitle for the Studios & Networks toggle.
  ///
  /// In en, this message translates to:
  /// **'Show production studios and television networks.'**
  String get mediaDetailCreditsStudiosSubtitle;

  /// Switch title toggling the horizontal Cast rail on Media Detail.
  ///
  /// In en, this message translates to:
  /// **'Cast'**
  String get mediaDetailCreditsCastTitle;

  /// Switch subtitle for the Cast rail toggle.
  ///
  /// In en, this message translates to:
  /// **'Show the horizontal cast rail with actor portraits and character roles.'**
  String get mediaDetailCreditsCastSubtitle;

  /// Display title for the tv.feature.overscan_safe_area feature flag.
  ///
  /// In en, this message translates to:
  /// **'TV Overscan Safe Area'**
  String get flagTvOverscanSafeAreaTitle;

  /// Description for the tv.feature.overscan_safe_area feature flag.
  ///
  /// In en, this message translates to:
  /// **'Adds a 5% safe margin (48dp × 27dp) around the TV interface to prevent edge clipping on television displays.'**
  String get flagTvOverscanSafeAreaDescription;

  /// Display title for the tv.feature.collapsible_navigation_rail feature flag.
  ///
  /// In en, this message translates to:
  /// **'Collapsible TV Navigation Rail'**
  String get flagTvCollapsibleNavigationRailTitle;

  /// Description for the tv.feature.collapsible_navigation_rail feature flag.
  ///
  /// In en, this message translates to:
  /// **'Automatically collapses the left navigation rail to compact icons while browsing content and expands it with labels when focused.'**
  String get flagTvCollapsibleNavigationRailDescription;

  /// Section title above the TV Overscan Safe Area toggle in Settings → Appearance → Accessibility.
  ///
  /// In en, this message translates to:
  /// **'TV Display Safe Area'**
  String get tvOverscanSectionTitle;

  /// Switch title toggling the 5% TV overscan safe margin.
  ///
  /// In en, this message translates to:
  /// **'TV Overscan Safe Area'**
  String get tvOverscanSwitchTitle;

  /// Switch subtitle explaining TV overscan margin and zero-overscan displays.
  ///
  /// In en, this message translates to:
  /// **'Keep a 5% margin (48dp × 27dp) around the screen. Turn off for zero-overscan TVs and emulators.'**
  String get tvOverscanSwitchSubtitle;

  /// Subtitle shown in WireGuard setup on TV when only Paste and Manual Entry methods are available.
  ///
  /// In en, this message translates to:
  /// **'Paste a WireGuard .conf configuration or enter your tunnel settings manually.'**
  String get wireguardSetupSubtitleManualOnly;

  /// Localized error shown when attempting to toggle a feature flag outside its supported platform.
  ///
  /// In en, this message translates to:
  /// **'This feature flag is not available on this platform.'**
  String get errorFeatureFlagUnsupportedOnPlatform;

  /// Display title for capability.onboarding.phone_companion feature flag.
  ///
  /// In en, this message translates to:
  /// **'Phone Companion Setup (QR)'**
  String get flagCapabilityOnboardingPhoneCompanionTitle;

  /// Description for capability.onboarding.phone_companion feature flag.
  ///
  /// In en, this message translates to:
  /// **'Hosts a temporary, single-use local Wi-Fi setup page unlocked by QR code so you can send WireGuard VPN, Jellyfin, and Seerr settings from your phone.'**
  String get flagCapabilityOnboardingPhoneCompanionDescription;

  /// Display title for capability.jellyfin.quick_connect feature flag.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin Quick Connect'**
  String get flagCapabilityJellyfinQuickConnectTitle;

  /// Description for capability.jellyfin.quick_connect feature flag.
  ///
  /// In en, this message translates to:
  /// **'Allows passwordless Jellyfin sign-in by approving a 6-digit code from another signed-in Jellyfin device.'**
  String get flagCapabilityJellyfinQuickConnectDescription;

  /// Button label starting passwordless Jellyfin Quick Connect authentication.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Quick Connect'**
  String get jellyfinQuickConnectButton;

  /// Modal dialog heading for Jellyfin Quick Connect pairing.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin Quick Connect'**
  String get jellyfinQuickConnectDialogTitle;

  /// Loading label shown while initiating a Jellyfin Quick Connect session.
  ///
  /// In en, this message translates to:
  /// **'Contacting Jellyfin server...'**
  String get jellyfinQuickConnectInitiatingStatus;

  /// Step-by-step instructions shown inside the Jellyfin Quick Connect modal.
  ///
  /// In en, this message translates to:
  /// **'Open Jellyfin on your phone, tablet, or browser, go to Settings → Quick Connect, and enter this code.'**
  String get jellyfinQuickConnectInstructions;

  /// Displays the verified Jellyfin server name inside the Quick Connect modal.
  ///
  /// In en, this message translates to:
  /// **'Server: {serverName}'**
  String jellyfinQuickConnectServerLabel(String serverName);

  /// Live status caption while polling Jellyfin Quick Connect every 3 seconds.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval on your other device...'**
  String get jellyfinQuickConnectWaitingStatus;

  /// Live status caption while exchanging the approved Quick Connect secret for an access token.
  ///
  /// In en, this message translates to:
  /// **'Approved! Signing in securely...'**
  String get jellyfinQuickConnectAuthenticatingStatus;

  /// Live status caption shown during transient offline/timeout retries while polling Quick Connect.
  ///
  /// In en, this message translates to:
  /// **'Temporary connection interruption — retrying...'**
  String get jellyfinQuickConnectRetryingStatus;

  /// Countdown badge showing remaining MM:SS lifetime of a Quick Connect code.
  ///
  /// In en, this message translates to:
  /// **'Expires in {timeRemaining}'**
  String jellyfinQuickConnectCountdownLabel(String timeRemaining);

  /// Heading shown when the 5-minute Quick Connect code expires.
  ///
  /// In en, this message translates to:
  /// **'Quick Connect Code Expired'**
  String get jellyfinQuickConnectExpiredTitle;

  /// Explanation shown when a Quick Connect code expires.
  ///
  /// In en, this message translates to:
  /// **'This 6-digit code has expired. Generate a fresh code to continue signing in.'**
  String get jellyfinQuickConnectExpiredMessage;

  /// CTA button generating a fresh 6-digit Quick Connect code after expiry.
  ///
  /// In en, this message translates to:
  /// **'Generate New Code'**
  String get jellyfinQuickConnectGenerateNewButton;

  /// Heading shown when the target Jellyfin server has Quick Connect turned off.
  ///
  /// In en, this message translates to:
  /// **'Quick Connect Is Disabled'**
  String get jellyfinQuickConnectDisabledTitle;

  /// Explanation shown when Jellyfin reports Quick Connect disabled.
  ///
  /// In en, this message translates to:
  /// **'Enable Quick Connect in your Jellyfin Dashboard (General → Quick Connect), or sign in using your username and password.'**
  String get jellyfinQuickConnectDisabledMessage;

  /// Fallback button returning from Quick Connect to standard password login.
  ///
  /// In en, this message translates to:
  /// **'Use Password Login'**
  String get jellyfinQuickConnectUsePasswordButton;

  /// Heading shown when Quick Connect is blocked by the fail-closed VPN gate.
  ///
  /// In en, this message translates to:
  /// **'VPN Tunnel Not Connected'**
  String get jellyfinQuickConnectVpnRequiredTitle;

  /// Message explaining fail-closed VPN blocking during Quick Connect.
  ///
  /// In en, this message translates to:
  /// **'VPN mode is active and your WireGuard tunnel is disconnected. Connect WireGuard first so no traffic leaves outside the tunnel.'**
  String get jellyfinQuickConnectVpnRequiredMessage;

  /// Deep-link button jumping to Settings → Integrations → Network & VPN.
  ///
  /// In en, this message translates to:
  /// **'Open Network & VPN'**
  String get jellyfinQuickConnectOpenNetworkButton;

  /// TV hint shown when Quick Connect is triggered without a valid Jellyfin server URL.
  ///
  /// In en, this message translates to:
  /// **'Enter your Jellyfin server URL first, or use Configure from Phone (QR) to send it effortlessly.'**
  String get jellyfinQuickConnectUrlRequiredHintTv;

  /// Cancel button inside the Jellyfin Quick Connect modal.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get jellyfinQuickConnectCancelButton;

  /// Retry button inside the Jellyfin Quick Connect modal after an error.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get jellyfinQuickConnectRetryButton;

  /// Headline on the reusable Phone Companion QR onboarding CTA banner.
  ///
  /// In en, this message translates to:
  /// **'Configure from Phone (QR)'**
  String get companionOnboardingBannerTitle;

  /// Subtitle on the reusable Phone Companion QR onboarding CTA banner.
  ///
  /// In en, this message translates to:
  /// **'Scan a QR code with your phone to send WireGuard VPN, Jellyfin, and Seerr settings over local Wi-Fi — no TV remote typing required.'**
  String get companionOnboardingBannerSubtitle;

  /// Primary action button label on the Phone Companion banner card.
  ///
  /// In en, this message translates to:
  /// **'Open QR Setup'**
  String get companionOnboardingActionLabel;

  /// Tile title inside WireGuard setup methods launching Phone Companion QR onboarding.
  ///
  /// In en, this message translates to:
  /// **'Configure from Phone (QR)'**
  String get companionOnboardingWireguardTileTitle;

  /// Tile subtitle inside WireGuard setup methods.
  ///
  /// In en, this message translates to:
  /// **'Send a WireGuard .conf file plus server URLs from your smartphone browser over local Wi-Fi.'**
  String get companionOnboardingWireguardTileSubtitle;

  /// Modal dialog heading for Phone Companion LAN QR onboarding.
  ///
  /// In en, this message translates to:
  /// **'Configure from Phone'**
  String get companionOnboardingDialogTitle;

  /// Loading label shown while binding the ephemeral RFC 1918 LAN listener.
  ///
  /// In en, this message translates to:
  /// **'Starting temporary local setup link...'**
  String get companionOnboardingStartingMessage;

  /// Instructions accompanying the Phone Companion QR code.
  ///
  /// In en, this message translates to:
  /// **'Scan this QR code with your phone camera (on the same Wi-Fi or LAN) to open the setup page.'**
  String get companionOnboardingScanInstructions;

  /// Accessibility semantics label describing the Phone Companion QR code.
  ///
  /// In en, this message translates to:
  /// **'QR code to open the Openfin local phone setup page'**
  String get companionOnboardingQrSemanticsLabel;

  /// Label above the readable http://<LAN_IP>:<PORT>/pair/<TOKEN> fallback URL.
  ///
  /// In en, this message translates to:
  /// **'Or open this local address on your phone:'**
  String get companionOnboardingFallbackUrlLabel;

  /// Countdown badge showing remaining MM:SS lifetime of the single-use LAN link.
  ///
  /// In en, this message translates to:
  /// **'Link expires in {timeRemaining}'**
  String companionOnboardingCountdownLabel(String timeRemaining);

  /// Privacy and security notice displayed under the Phone Companion QR code.
  ///
  /// In en, this message translates to:
  /// **'Local network only • Protected by a single-use 256-bit link • Closes automatically after setup.'**
  String get companionOnboardingPrivacyNotice;

  /// Troubleshooting hint shown below the QR code.
  ///
  /// In en, this message translates to:
  /// **'Make sure your phone and TV are connected to the same home Wi-Fi or router (guest Wi-Fi isolation can block direct pairing).'**
  String get companionOnboardingLanHint;

  /// Button creating a fresh single-use pairing QR code after expiry or LAN change.
  ///
  /// In en, this message translates to:
  /// **'Generate New QR Code'**
  String get companionOnboardingRegenerateButton;

  /// Cancel button closing the Phone Companion dialog and shutting down the LAN server.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get companionOnboardingCancelButton;

  /// Done button closing the Phone Companion dialog after automated Apply & Connect completes.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get companionOnboardingDoneButton;

  /// Button starting a fresh pairing session after an error or partial failure.
  ///
  /// In en, this message translates to:
  /// **'Retry Pairing'**
  String get companionOnboardingRetryButton;

  /// Primary post-apply handoff button when Jellyfin URL(s) were staged without credentials.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Quick Connect'**
  String get companionOnboardingContinueQuickConnectButton;

  /// Heading shown when the 5-minute Phone Companion TTL expires.
  ///
  /// In en, this message translates to:
  /// **'Pairing Link Expired'**
  String get companionOnboardingExpiredTitle;

  /// Explanation shown when the Phone Companion pairing session expires.
  ///
  /// In en, this message translates to:
  /// **'The temporary local link has expired and closed automatically. Generate a new QR code to continue.'**
  String get companionOnboardingExpiredMessage;

  /// Heading shown when the TV's LAN IP or Wi-Fi connection changes mid-pairing.
  ///
  /// In en, this message translates to:
  /// **'Local Network Changed'**
  String get companionOnboardingNetworkChangedTitle;

  /// Explanation shown after mid-pairing LAN change teardown.
  ///
  /// In en, this message translates to:
  /// **'Your TV\'s local network changed, so the previous QR link was closed for safety. Generate a new QR code on the active network.'**
  String get companionOnboardingNetworkChangedMessage;

  /// Heading shown while automated WireGuard → Jellyfin → Seerr Apply & Connect runs.
  ///
  /// In en, this message translates to:
  /// **'Applying Configuration...'**
  String get companionOnboardingApplyingTitle;

  /// Heading shown when all submitted Phone Companion steps succeed cleanly.
  ///
  /// In en, this message translates to:
  /// **'Configuration Applied'**
  String get companionOnboardingCompletedTitle;

  /// Heading shown when Phone Companion completes with at least one failed or skipped step.
  ///
  /// In en, this message translates to:
  /// **'Finished with Notices'**
  String get companionOnboardingPartialSuccessTitle;

  /// Step row title for WireGuard VPN in Phone Companion Apply & Connect.
  ///
  /// In en, this message translates to:
  /// **'WireGuard VPN'**
  String get companionOnboardingStepWireguardTitle;

  /// Step row title for Jellyfin in Phone Companion Apply & Connect.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin'**
  String get companionOnboardingStepJellyfinTitle;

  /// Step row title for Seerr in Phone Companion Apply & Connect.
  ///
  /// In en, this message translates to:
  /// **'Seerr'**
  String get companionOnboardingStepSeerrTitle;

  /// Step status badge when queued.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get companionOnboardingStepPending;

  /// Step status badge while applying.
  ///
  /// In en, this message translates to:
  /// **'Connecting...'**
  String get companionOnboardingStepInProgress;

  /// Step status badge when saved and verified connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get companionOnboardingStepConnected;

  /// Concise step status badge when Jellyfin or Seerr URL(s) were staged without sign-in credentials.
  ///
  /// In en, this message translates to:
  /// **'URL Saved'**
  String get companionOnboardingStepUrlSaved;

  /// Step detail copy when Jellyfin URL(s) were staged without credentials.
  ///
  /// In en, this message translates to:
  /// **'URL Saved — Ready for Quick Connect'**
  String get companionOnboardingStepStagedQuickConnect;

  /// Step detail copy when Seerr URL(s) were staged without credentials.
  ///
  /// In en, this message translates to:
  /// **'URL Saved — Sign-in Required'**
  String get companionOnboardingStepStagedSignIn;

  /// Concise step status badge when a step was skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get companionOnboardingStepSkipped;

  /// Step detail copy when fail-closed VPN gating skipped Jellyfin/Seerr authentication.
  ///
  /// In en, this message translates to:
  /// **'Skipped (VPN not connected)'**
  String get companionOnboardingStepSkippedVpn;

  /// Step status badge when a step failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get companionOnboardingStepFailed;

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

  /// Localized error when the TV's LAN connection changes mid-pairing.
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

class _FeatureSettingsLocalizationsDelegate
    extends LocalizationsDelegate<FeatureSettingsLocalizations> {
  const _FeatureSettingsLocalizationsDelegate();

  @override
  Future<FeatureSettingsLocalizations> load(Locale locale) {
    return SynchronousFuture<FeatureSettingsLocalizations>(
      lookupFeatureSettingsLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_FeatureSettingsLocalizationsDelegate old) => false;
}

FeatureSettingsLocalizations lookupFeatureSettingsLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return FeatureSettingsLocalizationsEn();
    case 'fr':
      return FeatureSettingsLocalizationsFr();
  }

  throw FlutterError(
    'FeatureSettingsLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
