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

  /// Primary title at the top of the Settings Master category list.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsHeaderTitle;

  /// Subtitle under the Settings Master header.
  ///
  /// In en, this message translates to:
  /// **'Appearance, modules, integrations & diagnostics'**
  String get settingsHeaderSubtitle;

  /// Settings category title for Language, Theme Mode, Accent Palette, and Reduced Transparency.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Language'**
  String get settingsCategoryAppearanceTitle;

  /// Settings category subtitle for Appearance & Language.
  ///
  /// In en, this message translates to:
  /// **'Language, theme mode, 3-role accents & Reduced Transparency'**
  String get settingsCategoryAppearanceSubtitle;

  /// Settings category title for live module and UI section toggles.
  ///
  /// In en, this message translates to:
  /// **'Modules & Feature Flags'**
  String get settingsCategoryModulesTitle;

  /// Settings category subtitle for Modules & Feature Flags.
  ///
  /// In en, this message translates to:
  /// **'Enable or disable pages and UI sections live'**
  String get settingsCategoryModulesSubtitle;

  /// Settings category title for Jellyfin & Seerr server connectors.
  ///
  /// In en, this message translates to:
  /// **'Integrations'**
  String get settingsCategoryIntegrationsTitle;

  /// Settings category subtitle for Integrations.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin & Seerr server connections'**
  String get settingsCategoryIntegrationsSubtitle;

  /// Settings category title for dynamic UI component injection.
  ///
  /// In en, this message translates to:
  /// **'UI Components'**
  String get settingsCategoryComponentsTitle;

  /// Settings category subtitle for UI Components.
  ///
  /// In en, this message translates to:
  /// **'Dynamic interface extensions and layout components'**
  String get settingsCategoryComponentsSubtitle;

  /// Settings category title for runtime diagnostics and core status.
  ///
  /// In en, this message translates to:
  /// **'About & Diagnostics'**
  String get settingsCategoryDiagnosticsTitle;

  /// Settings category subtitle for About & Diagnostics.
  ///
  /// In en, this message translates to:
  /// **'Core status, locale fallback & viewport breakpoint'**
  String get settingsCategoryDiagnosticsSubtitle;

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

  /// Display title for the module.movies feature flag.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get flagModuleMoviesTitle;

  /// Description for the module.movies feature flag.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin movies library destination in the Floating Glass Dock.'**
  String get flagModuleMoviesDescription;

  /// Display title for the module.series feature flag.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get flagModuleSeriesTitle;

  /// Description for the module.series feature flag.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin TV series library destination in the Floating Glass Dock.'**
  String get flagModuleSeriesDescription;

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

  /// Fallback localized error message for unclassified Openfin errors.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Safe defaults remain active.'**
  String get errorUnexpected;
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
