// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_settings_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class FeatureSettingsLocalizationsEn extends FeatureSettingsLocalizations {
  FeatureSettingsLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get settingsCategoryAppearanceTitle => 'Appearance & Language';

  @override
  String get settingsCategoryModulesTitle => 'Modules & Feature Flags';

  @override
  String get settingsCategoryIntegrationsTitle => 'Integrations';

  @override
  String get settingsCategoryComponentsTitle => 'UI Components';

  @override
  String get settingsCategoryDiagnosticsTitle => 'About & Diagnostics';

  @override
  String get compactDetailBackLabel => 'Back';

  @override
  String get compactDetailBackTooltip => 'Return to settings categories';

  @override
  String get emptyDetailFallbackTitle => 'Select a Category';

  @override
  String get emptyDetailFallbackMessage =>
      'Choose a Settings category from the list to configure Openfin.';

  @override
  String get languageSectionTitle => 'Language';

  @override
  String get languageSectionSubtitle =>
      'Choose Openfin\'s interface language live without restarting.';

  @override
  String get languageOptionSystem => 'System';

  @override
  String get languageOptionEnglish => 'English';

  @override
  String get languageOptionFrench => 'Français';

  @override
  String get themeModeSectionTitle => 'Theme Mode';

  @override
  String get themeModeSectionSubtitle =>
      'Switch live between Dark Cinema and Light Pearlescent Glass themes.';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get accentPaletteSectionTitle => 'Accent Palette';

  @override
  String get accentPaletteSectionSubtitle =>
      'Customize Primary, Secondary, and Tertiary glows with automatic WCAG AA contrast.';

  @override
  String get accentPalettePresetsLabel => 'Curated Presets';

  @override
  String get accentPaletteLiveContrastLabel => 'Live WCAG AA Role Preview';

  @override
  String get accentPresetOpenfinCrimson => 'Openfin Crimson';

  @override
  String get accentPresetOpenfinAurora => 'Openfin Aurora';

  @override
  String get accentPresetCinemaViolet => 'Cinema Violet';

  @override
  String get accentPresetEmeraldStudio => 'Emerald Studio';

  @override
  String get accentPresetSunsetAmber => 'Sunset Amber';

  @override
  String get accentRolePrimary => 'Primary';

  @override
  String get accentRoleSecondary => 'Secondary';

  @override
  String get accentRoleTertiary => 'Tertiary';

  @override
  String accentSwatchSemantics(String roleLabel, String hexCode) {
    return '$roleLabel accent swatch $hexCode';
  }

  @override
  String get accentPaletteResetButton => 'Reset Appearance to Default';

  @override
  String get reducedTransparencySectionTitle => 'Glass & Accessibility';

  @override
  String get reducedTransparencySwitchTitle => 'Reduced Transparency';

  @override
  String get reducedTransparencySwitchSubtitle =>
      'Disables Glass backdrop blur globally and switches all panes, cards, and the dock to high-contrast opaque surfaces.';

  @override
  String get osHighContrastBannerTitle => 'OS High Contrast Active';

  @override
  String get osHighContrastBannerMessage =>
      'Your operating system requests high-contrast / reduced transparency. Openfin automatically enforces 0-blur opaque surfaces.';

  @override
  String get modulesSectionHeaderTitle => 'Page Modules (Dock)';

  @override
  String get modulesSectionHeaderSubtitle =>
      'Toggle primary destinations live in the Floating Glass Dock.';

  @override
  String get sectionsSectionHeaderTitle => 'UI Sections (Slots)';

  @override
  String get sectionsSectionHeaderSubtitle =>
      'Toggle independent UI sections rendered inside screen slots.';

  @override
  String get featureFlagBadgeCore => 'Core';

  @override
  String get featureFlagBadgePermanent => 'Permanent';

  @override
  String get featureFlagBadgeExperimental => 'Experimental';

  @override
  String get featureFlagCoreLockedHint =>
      'Core — Always enabled so you can manage servers and re-enable modules.';

  @override
  String get featureFlagDependencyLockedHint =>
      'Inactive because a required parent module is turned off.';

  @override
  String get featureFlagsResetButton => 'Reset to Defaults';

  @override
  String get flagModuleCatalogueTitle => 'Catalogue';

  @override
  String get flagModuleCatalogueDescription =>
      'Seerr discovery and media request destination in the Floating Glass Dock.';

  @override
  String get flagModuleLibraryTitle => 'Library';

  @override
  String get flagModuleLibraryDescription =>
      'Unified Jellyfin Movies and Series library destination in the Floating Glass Dock.';

  @override
  String get flagModuleSettingsTitle => 'Settings';

  @override
  String get flagModuleSettingsDescription =>
      'Core application configuration, server integrations, and feature flags.';

  @override
  String get flagSectionSettingsDiagnosticsTitle => 'Runtime Diagnostics';

  @override
  String get flagSectionSettingsDiagnosticsDescription =>
      'Shows openfin_core greeting, active locale, breakpoint, and Glass mode in About & Diagnostics.';

  @override
  String get flagSectionSettingsGlassGalleryTitle => 'Glass Surface Gallery';

  @override
  String get flagSectionSettingsGlassGalleryDescription =>
      'Appends an interactive preview of all four Liquid Glass surface tiers and atomic components in Appearance.';

  @override
  String get flagSettingsIntegrationJellyfinTitle => 'Jellyfin Integration';

  @override
  String get flagSettingsIntegrationJellyfinDescription =>
      'Connect your self-hosted Jellyfin media server in Settings → Integrations.';

  @override
  String get jellyfinIntegrationTitle => 'Jellyfin';

  @override
  String get jellyfinIntegrationSubtitle =>
      'Connect your Jellyfin media server over HTTPS for Movies and Series libraries.';

  @override
  String get jellyfinStatusUnconfigured => 'Not Configured';

  @override
  String get jellyfinStatusConnecting => 'Connecting…';

  @override
  String get jellyfinStatusConnected => 'Connected';

  @override
  String get jellyfinStatusSessionExpired => 'Session Expired';

  @override
  String get jellyfinStatusOffline => 'Offline';

  @override
  String get jellyfinStatusVaultError => 'Keyring Error';

  @override
  String get jellyfinServerUrlLabel => 'Server URL';

  @override
  String get jellyfinServerUrlHint =>
      'jellyfin.example.com or https://media.example.com:8920/jellyfin';

  @override
  String get jellyfinServerUrlHelper =>
      'HTTPS is required. If you omit https://, Openfin adds it automatically.';

  @override
  String get jellyfinUsernameLabel => 'Username';

  @override
  String get jellyfinUsernameHint => 'Enter your Jellyfin username';

  @override
  String get jellyfinPasswordLabel => 'Password';

  @override
  String get jellyfinPasswordHint => 'Enter your password';

  @override
  String get jellyfinPasswordHelper =>
      'Used only once to sign in and never stored on your device.';

  @override
  String get jellyfinShowPasswordTooltip => 'Show password';

  @override
  String get jellyfinHidePasswordTooltip => 'Hide password';

  @override
  String get jellyfinValidationUsernameRequired =>
      'Enter your Jellyfin username.';

  @override
  String get jellyfinValidationPasswordRequired => 'Enter your password.';

  @override
  String get jellyfinConnectButton => 'Connect';

  @override
  String get jellyfinReconnectButton => 'Reconnect';

  @override
  String get jellyfinConnectingButton => 'Connecting…';

  @override
  String get jellyfinTestConnectionButton => 'Test Connection';

  @override
  String get jellyfinRetryConnectionButton => 'Retry';

  @override
  String get jellyfinDisconnectButton => 'Disconnect';

  @override
  String get jellyfinSummaryServerNameLabel => 'Server Name';

  @override
  String get jellyfinSummaryServerUrlLabel => 'Server URL';

  @override
  String get jellyfinSummaryUserLabel => 'Account';

  @override
  String get jellyfinSummaryVersionLabel => 'Version';

  @override
  String get jellyfinSessionExpiredBannerTitle => 'Session expired';

  @override
  String get jellyfinSessionExpiredBannerMessage =>
      'Your Jellyfin session has expired. Re-enter your password to reconnect.';

  @override
  String get jellyfinVaultErrorBannerTitle => 'Encrypted keyring unavailable';

  @override
  String get jellyfinVaultErrorRetryButton => 'Retry Keyring';

  @override
  String get jellyfinDisconnectDialogTitle => 'Disconnect Jellyfin?';

  @override
  String get jellyfinDisconnectDialogMessage =>
      'This signs out your Jellyfin session and removes Jellyfin credentials from this device. Seerr credentials and preferences remain untouched.';

  @override
  String get jellyfinDisconnectDialogConfirm => 'Disconnect';

  @override
  String get jellyfinDisconnectDialogCancel => 'Cancel';

  @override
  String get flagSettingsIntegrationSeerrTitle => 'Seerr Integration';

  @override
  String get flagSettingsIntegrationSeerrDescription =>
      'Connect your Seerr, Jellyseerr, or Overseerr server in Settings → Integrations.';

  @override
  String get seerrIntegrationTitle => 'Seerr';

  @override
  String get seerrIntegrationSubtitle =>
      'Connect Seerr, Jellyseerr, or Overseerr over HTTPS for discovery and media requests.';

  @override
  String get seerrStatusUnconfigured => 'Unconfigured';

  @override
  String get seerrStatusConnecting => 'Connecting…';

  @override
  String get seerrStatusConnected => 'Connected';

  @override
  String get seerrStatusSessionExpired => 'Session Expired';

  @override
  String get seerrStatusOffline => 'Offline';

  @override
  String get seerrStatusVaultError => 'Keyring Error';

  @override
  String get seerrServerUrlLabel => 'Server URL';

  @override
  String get seerrServerUrlHint =>
      'seerr.example.com or https://media.example.com/seerr';

  @override
  String get seerrServerUrlHelper =>
      'HTTPS is required. If you omit https://, Openfin adds it automatically.';

  @override
  String get seerrAuthModeLabel => 'Authentication Mode';

  @override
  String get seerrAuthModeJellyfin => 'Jellyfin Account';

  @override
  String get seerrAuthModeLocal => 'Local Account';

  @override
  String get seerrUsernameLabel => 'Jellyfin Username';

  @override
  String get seerrUsernameHint => 'Enter your Jellyfin username';

  @override
  String get seerrEmailLabel => 'Seerr Email';

  @override
  String get seerrEmailHint => 'user@example.com';

  @override
  String get seerrPasswordLabel => 'Password';

  @override
  String get seerrPasswordHint => 'Enter your password';

  @override
  String get seerrPasswordHelper =>
      'Used only once to sign in and never stored on your device.';

  @override
  String get seerrShowPasswordTooltip => 'Show password';

  @override
  String get seerrHidePasswordTooltip => 'Hide password';

  @override
  String get seerrValidationIdentifierRequired =>
      'Enter your username or email address.';

  @override
  String get seerrValidationPasswordRequired => 'Enter your password.';

  @override
  String get seerrConnectButton => 'Connect';

  @override
  String get seerrReconnectButton => 'Reconnect';

  @override
  String get seerrConnectingButton => 'Connecting…';

  @override
  String get seerrTestConnectionButton => 'Test Connection';

  @override
  String get seerrRetryConnectionButton => 'Retry';

  @override
  String get seerrDisconnectButton => 'Disconnect';

  @override
  String get seerrSummaryServerLabel => 'Server';

  @override
  String get seerrSummaryUserLabel => 'Account';

  @override
  String get seerrSummaryAuthModeLabel => 'Sign-In Mode';

  @override
  String get seerrSummaryVersionLabel => 'Version';

  @override
  String get seerrSessionExpiredBannerTitle => 'Session expired';

  @override
  String get seerrSessionExpiredBannerMessage =>
      'Your Seerr session has expired. Re-enter your password to reconnect.';

  @override
  String get seerrVaultErrorBannerTitle => 'Encrypted keyring unavailable';

  @override
  String get seerrVaultErrorRetryButton => 'Retry Keyring';

  @override
  String get seerrDisconnectDialogTitle => 'Disconnect Seerr?';

  @override
  String get seerrDisconnectDialogMessage =>
      'This signs out your Seerr session and removes Seerr credentials from this device. Jellyfin credentials and preferences remain untouched.';

  @override
  String get seerrDisconnectDialogConfirm => 'Disconnect';

  @override
  String get seerrDisconnectDialogCancel => 'Cancel';

  @override
  String get integrationsEmptyTitle => 'No Integrations Installed Yet';

  @override
  String get integrationsEmptyMessage =>
      'Jellyfin and Seerr server connectors will appear in this slot once connector modules are added.';

  @override
  String get componentsEmptyTitle => 'No UI Component Extensions Yet';

  @override
  String get componentsEmptyMessage =>
      'Dynamic UI component injectors and layout extensions will appear here when registered.';

  @override
  String get diagnosticsEmptyTitle => 'Diagnostics Sections Disabled';

  @override
  String get diagnosticsEmptyMessage =>
      'Runtime diagnostics sections are currently turned off in Modules & Feature Flags.';

  @override
  String get diagnosticsEmptyAction => 'Open Modules & Flags';

  @override
  String bootstrapGreetingHeadline(String applicationName) {
    return 'Hello, $applicationName!';
  }

  @override
  String bootstrapGreetingSubtitle(String corePackage) {
    return 'Connected locally to $corePackage. Modular Liquid Glass runtime active.';
  }

  @override
  String bootstrapGreetingLocaleBadge(String localeCode) {
    return 'Locale: $localeCode';
  }

  @override
  String get bootstrapGreetingFallbackNotice =>
      'Your device language is not supported yet. Displaying English fallback.';

  @override
  String get bootstrapGreetingFallbackTitle => 'Language Fallback Active';

  @override
  String get bootstrapGreetingLoadingLabel => 'Loading Openfin diagnostics';

  @override
  String get diagnosticsRuntimeSectionTitle => 'Runtime Layout & Glass Status';

  @override
  String diagnosticsBreakpointLabel(String breakpointName) {
    return 'Breakpoint: $breakpointName';
  }

  @override
  String get diagnosticsBreakpointCompact => 'Compact (< 600dp)';

  @override
  String get diagnosticsBreakpointMedium => 'Medium (600–1024dp)';

  @override
  String get diagnosticsBreakpointExpanded => 'Expanded (>= 1024dp)';

  @override
  String get diagnosticsTransparencyLiquidGlass => 'Mode: Liquid Glass';

  @override
  String get diagnosticsTransparencyReducedUser =>
      'Mode: Reduced Transparency (User)';

  @override
  String get diagnosticsTransparencyReducedOs =>
      'Mode: Reduced Transparency (OS)';

  @override
  String get glassGallerySectionTitle => 'Liquid Glass Tiers & Components';

  @override
  String get glassGallerySectionSubtitle =>
      'Preview all four surface tiers and atomic components. Nested gallery cards keep blur disabled to honor the <= 2 blur budget.';

  @override
  String get glassTierSubtleBadge => 'Subtle';

  @override
  String get glassTierRegularBadge => 'Regular';

  @override
  String get glassTierElevatedBadge => 'Elevated';

  @override
  String get glassTierDockBadge => 'Dock';

  @override
  String get glassTierSubtleTitle => 'Subtle Tier';

  @override
  String get glassTierSubtleDescription =>
      '0 blur • Scrolling cards & inline items';

  @override
  String get glassTierRegularTitle => 'Regular Tier';

  @override
  String get glassTierRegularDescription =>
      'Blur 16 • Floating Master & Detail panes';

  @override
  String get glassTierElevatedTitle => 'Elevated Tier';

  @override
  String get glassTierElevatedDescription =>
      'Blur 22 • Modals, sheets & HUD overlays';

  @override
  String get glassTierDockTitle => 'Dock Tier';

  @override
  String get glassTierDockDescription =>
      'Blur 26 • Floating bottom navigation pill';

  @override
  String get glassGallerySamplePrimaryButton => 'Primary Action';

  @override
  String get glassGallerySampleSecondaryButton => 'Secondary Glass';

  @override
  String get glassGallerySampleChipLabel => 'Selected Chip';

  @override
  String glassGallerySampleProgressLabel(int percent) {
    return '$percent% watched';
  }

  @override
  String get moduleErrorFallbackTitle => 'Section unavailable';

  @override
  String get moduleErrorFallbackMessage =>
      'This section encountered an unexpected error and was safely isolated.';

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
  String get flagSettingsSectionComponentVariantsTitle =>
      'UI Component Customization';

  @override
  String get flagSettingsSectionComponentVariantsDescription =>
      'Enables live visual component variant customization and interactive preview in Settings → UI Components.';

  @override
  String get flagComponentCarouselSpotlightBackdropTitle =>
      'Spotlight Backdrop Carousel (16:9)';

  @override
  String get flagComponentCarouselSpotlightBackdropDescription =>
      'Unlocks the wide 16:9 cinematic spotlight backdrop variant for Media Carousels.';

  @override
  String get componentSlotMediaCarouselTitle => 'Media Carousel';

  @override
  String get componentSlotMediaCarouselDescription =>
      'Choose how horizontal media rails render across libraries, discovery rows, and home sections.';

  @override
  String get componentVariantCarouselClassicPosterTitle =>
      'Classic Poster Rail';

  @override
  String get componentVariantCarouselClassicPosterDescription =>
      'Dense horizontal scrolling rail with vertical 2:3 cinema posters, crisp specular borders, and compact metadata.';

  @override
  String get componentVariantCarouselClassicPosterRatioBadge => '2:3 Poster';

  @override
  String get componentVariantCarouselSpotlightBackdropTitle =>
      'Spotlight Backdrop Carousel';

  @override
  String get componentVariantCarouselSpotlightBackdropDescription =>
      'Wide 16:9 cinematic backdrop cards with calibrated readability scrims, prominent titles, and peeking focus scale.';

  @override
  String get componentVariantCarouselSpotlightBackdropRatioBadge =>
      '16:9 Backdrop';

  @override
  String get componentVariantsSectionTitle => 'UI Components';

  @override
  String get componentVariantsSectionSubtitle =>
      'Hot-swap visual layouts live across Openfin without reloading data or losing state.';

  @override
  String get componentVariantActiveBadge => 'Active';

  @override
  String get componentVariantDefaultBadge => 'Default';

  @override
  String get componentVariantResetToDefaultButton => 'Reset to Default';

  @override
  String get componentVariantErrorResetToDefaultButton =>
      'Reset to Default Variant';

  @override
  String get componentsEmptyAction => 'Open Modules & Flags';

  @override
  String get componentPreviewTitle => 'Interactive Live Preview';

  @override
  String get componentPreviewSubtitle =>
      'Switch variants or preview states to inspect layout, skeletons, empty states, and tap behavior live.';

  @override
  String get componentPreviewModePopulated => 'Populated';

  @override
  String get componentPreviewModeLoading => 'Loading';

  @override
  String get componentPreviewModeEmpty => 'Empty';

  @override
  String get componentPreviewCarouselTitle => 'Featured Library';

  @override
  String get componentPreviewCarouselSubtitle =>
      'Offline deterministic preview items';

  @override
  String get componentPreviewEmptyTitle => 'No media items yet';

  @override
  String get componentPreviewEmptyMessage =>
      'Connect a Jellyfin or Seerr server or add items to this collection to populate the carousel.';

  @override
  String get componentPreviewSeeAllLabel => 'See all';

  @override
  String get componentPreviewSeeAllTappedMessage =>
      'Triggered See All callback from the active Media Carousel variant.';

  @override
  String componentPreviewItemTappedMessage(String itemTitle) {
    return 'Selected \"$itemTitle\" via the shared Media Carousel contract.';
  }

  @override
  String get componentPreviewSampleOneTitle => 'Solaris Horizon';

  @override
  String get componentPreviewSampleOneSubtitle => '2024 • Sci-Fi';

  @override
  String get componentPreviewSampleOneBadge => 'Available';

  @override
  String get componentPreviewSampleTwoTitle => 'Midnight Harbour';

  @override
  String get componentPreviewSampleTwoSubtitle => '2023 • Thriller';

  @override
  String get componentPreviewSampleTwoBadge => 'In Progress';

  @override
  String get componentPreviewSampleThreeTitle => 'Glass Observatory';

  @override
  String get componentPreviewSampleThreeSubtitle => '2025 • Documentary';

  @override
  String get componentPreviewSampleThreeBadge => 'Requested';

  @override
  String get componentPreviewSampleFourTitle => 'Velvet Orbit';

  @override
  String get componentPreviewSampleFourSubtitle => '2022 • Drama';

  @override
  String get componentPreviewSampleFourBadge => '4K HDR';

  @override
  String get errorInvalidComponentSlotId =>
      'The selected UI component slot identifier is invalid.';

  @override
  String get errorInvalidComponentVariantId =>
      'The selected UI component variant identifier is invalid.';

  @override
  String get errorUnexpected =>
      'An unexpected error occurred. Safe defaults remain active.';

  @override
  String get flagSectionCatalogueFiltersTitle => 'Catalogue Discovery Filters';

  @override
  String get flagSectionCatalogueFiltersDescription =>
      'Shows the Filter trigger button and Glass Filter Popup inside Catalogue Movies and Series tabs.';

  @override
  String get flagSectionCatalogueTrendingTitle =>
      'Catalogue For You — Trending';

  @override
  String get flagSectionCatalogueTrendingDescription =>
      'Displays Seerr Trending movies and series inside the Catalogue For You discovery hub.';

  @override
  String get flagSectionLibraryFiltersTitle => 'Library Sort & Filters';

  @override
  String get flagSectionLibraryFiltersDescription =>
      'Shows the Filter trigger button and unified Glass Filter Popup inside the Jellyfin Library.';

  @override
  String get flagSectionDetailJellyfinCrossLinkTitle =>
      'Detail — Jellyfin Availability & Quick Open';

  @override
  String get flagSectionDetailJellyfinCrossLinkDescription =>
      'Matches Seerr Catalogue items against your Jellyfin library to show an availability badge and Open on Jellyfin action.';

  @override
  String get componentSlotMediaDetailTitle => 'Media Detail';

  @override
  String get componentSlotMediaDetailDescription =>
      'Choose how Movie and Series detail screens render across Library and Catalogue.';

  @override
  String get componentVariantDetailStandardPosterTitle =>
      'Standard Poster Detail';

  @override
  String get componentVariantDetailStandardPosterDescription =>
      'Clean horizontal 2:3 poster header paired with configurable metadata pills, contextual actions, and season/episode browsing.';

  @override
  String get componentVariantDetailStandardPosterRatioBadge => '2:3 Standard';

  @override
  String get settingsComponentsTabGeneral => 'General';

  @override
  String get settingsComponentsTabCatalogue => 'Catalogue';

  @override
  String get settingsComponentsTabLibrary => 'Library';

  @override
  String get settingsComponentsTabMediaDetail => 'Media Detail';

  @override
  String get settingsAppearanceTabTheme => 'Theme';

  @override
  String get settingsAppearanceTabLanguage => 'Language';

  @override
  String get settingsAppearanceTabAccessibility => 'Accessibility';

  @override
  String get settingsModulesTabModules => 'Modules';

  @override
  String get settingsModulesTabSections => 'Sections';

  @override
  String get componentsCatalogueEmptyTitle => 'No Catalogue Components Yet';

  @override
  String get componentsCatalogueEmptyMessage =>
      'Catalogue-specific layout variants and discovery component options will appear here once registered.';

  @override
  String get componentsLibraryEmptyTitle => 'No Library Components Yet';

  @override
  String get componentsLibraryEmptyMessage =>
      'Library-specific grid, poster, and collection component options will appear here once registered.';

  @override
  String get mediaDetailPillsSectionTitle => 'Metadata Pills';

  @override
  String get mediaDetailPillsSectionSubtitle =>
      'Choose which metadata and technical pills appear on Movie and Series detail screens.';

  @override
  String get mediaDetailPillReleaseYearTitle => 'Release Year';

  @override
  String get mediaDetailPillReleaseYearSubtitle =>
      'Shows the release year for movies or premiere–end year range for series.';

  @override
  String get mediaDetailPillRuntimeOrSeasonsTitle => 'Runtime / Seasons';

  @override
  String get mediaDetailPillRuntimeOrSeasonsSubtitle =>
      'Shows movie runtime or series season count and average episode duration.';

  @override
  String get mediaDetailPillRatingTitle => 'Rating';

  @override
  String get mediaDetailPillRatingSubtitle =>
      'Shows the community or TMDB star rating score.';

  @override
  String get mediaDetailPillContentRatingTitle => 'Content Rating';

  @override
  String get mediaDetailPillContentRatingSubtitle =>
      'Shows the age certification badge such as PG-13 or TV-MA.';

  @override
  String get mediaDetailPillStatusTitle => 'Status';

  @override
  String get mediaDetailPillStatusSubtitle =>
      'Shows broadcast status, watched state, or Seerr availability status.';

  @override
  String get mediaDetailPillGenresTitle => 'Genres';

  @override
  String get mediaDetailPillGenresSubtitle =>
      'Shows the genre tags row under the header.';

  @override
  String get mediaDetailPillVideoQualityTitle => 'Video Quality';

  @override
  String get mediaDetailPillVideoQualitySubtitle =>
      'Shows resolution, HDR/Dolby Vision, and video codec badges.';

  @override
  String get mediaDetailPillAudioQualityTitle => 'Audio Quality';

  @override
  String get mediaDetailPillAudioQualitySubtitle =>
      'Shows audio format and channel layout badges.';

  @override
  String get mediaDetailPillAudioLanguagesTitle => 'Audio Languages';

  @override
  String get mediaDetailPillAudioLanguagesSubtitle =>
      'Shows available audio track language pills independently from subtitles.';

  @override
  String get mediaDetailPillSubtitleLanguagesTitle => 'Subtitle Languages';

  @override
  String get mediaDetailPillSubtitleLanguagesSubtitle =>
      'Shows available subtitle language pills independently from audio tracks.';

  @override
  String get componentsGeneralResetButton =>
      'Reset General Components to Defaults';

  @override
  String get componentsGeneralResetDialogTitle => 'Reset General Components?';

  @override
  String get componentsGeneralResetDialogMessage =>
      'This resets the Media Carousel variant back to its default. Media Detail pills, Theme, Modules, and Integrations remain untouched.';

  @override
  String get componentsMediaDetailResetButton =>
      'Reset Media Detail to Defaults';

  @override
  String get componentsMediaDetailResetDialogTitle =>
      'Reset Media Detail Settings?';

  @override
  String get componentsMediaDetailResetDialogMessage =>
      'This turns all Media Detail metadata pills, credits & cast toggles, and ambient trailer autoplay back ON, and resets the Media Detail layout variant to default. General components, Theme, Modules, and Integrations remain untouched.';

  @override
  String get componentsResetDialogConfirm => 'Reset';

  @override
  String get componentsResetDialogCancel => 'Cancel';

  @override
  String get flagCapabilityPlayerEnabledTitle => 'Integrated Video Player';

  @override
  String get flagCapabilityPlayerEnabledDescription =>
      'Enable the built-in fullscreen Jellyfin video player and Play, Resume, and Restart actions across Library and Media Detail.';

  @override
  String get flagPlayerFeatureSkipSegmentsTitle => 'Skip Intro, Outro & Recap';

  @override
  String get flagPlayerFeatureSkipSegmentsDescription =>
      'Query Jellyfin MediaSegments and display floating Liquid Glass skip pills during Intro, Outro, and Recap segments.';

  @override
  String get flagPlayerFeatureAutoplayNextEpisodeTitle =>
      'Auto-Play Next Episode';

  @override
  String get flagPlayerFeatureAutoplayNextEpisodeDescription =>
      'Display the Up Next countdown card during episode outros and transition seamlessly to the next eligible episode.';

  @override
  String get settingsComponentsTabPlayer => 'Player';

  @override
  String get componentSlotVideoPlayerHudTitle => 'Video Player HUD';

  @override
  String get componentSlotVideoPlayerHudDescription =>
      'Choose the fullscreen playback overlay style displayed during Jellyfin video streaming.';

  @override
  String get componentVariantPlayerHudLiquidGlassTitle => 'Liquid Glass HUD';

  @override
  String get componentVariantPlayerHudLiquidGlassDescription =>
      'Round translucent glass controls, anchored bottom-right popovers, vertical swipe bars, and zero-blur auto-hide.';

  @override
  String get componentVariantPlayerHudLiquidGlassRatioBadge => 'HUD';

  @override
  String get settingsPlayerSubtitleSectionTitle => 'Subtitle Appearance';

  @override
  String get settingsPlayerSubtitleSectionSubtitle =>
      'Customize text subtitle styling with a live cinema preview.';

  @override
  String get settingsPlayerSubtitleBackgroundTitle => 'Subtitle Background';

  @override
  String get settingsPlayerSubtitleBackgroundSubtitle =>
      'Display a translucent dark backdrop behind subtitle lines for improved contrast.';

  @override
  String get settingsPlayerSubtitleOpacityTitle => 'Background Opacity';

  @override
  String get settingsPlayerSubtitleFontSizeTitle => 'Font Size';

  @override
  String get settingsPlayerSubtitleLivePreviewTitle => 'Live Preview';

  @override
  String get settingsPlayerSubtitleLivePreviewSample =>
      'The truth is hidden beneath the glass.';

  @override
  String get settingsPlayerSubtitleFormatNote =>
      'Applies to plain-text subtitles (SRT, VTT). Styled (ASS/SSA) and bitmap (PGS/VOBSUB) subtitles preserve their native rendering.';

  @override
  String get componentsPlayerResetButton => 'Reset Player Settings to Defaults';

  @override
  String get componentsPlayerResetDialogTitle => 'Reset Player Settings?';

  @override
  String get componentsPlayerResetDialogMessage =>
      'This resets subtitle appearance preferences and the Video Player HUD variant back to their defaults. Other tabs, Theme, Modules, and Integrations remain untouched.';

  @override
  String get flagSectionCatalogueRecommendationsTitle =>
      'Catalogue For You — Recommended For You';

  @override
  String get flagSectionCatalogueRecommendationsDescription =>
      'Displays a contextualized recommendation rail seeded from recent Jellyfin watches/favorites or Seerr requests.';

  @override
  String get flagSectionCatalogueWatchlistTitle =>
      'Catalogue For You — My Wishlist';

  @override
  String get flagSectionCatalogueWatchlistDescription =>
      'Displays your native Seerr Watchlist carousel in the Catalogue For You hub.';

  @override
  String get flagSectionCatalogueRecentRequestsTitle =>
      'Catalogue For You — My Recent Requests';

  @override
  String get flagSectionCatalogueRecentRequestsDescription =>
      'Displays your personal Seerr media requests with live status badges in the Catalogue For You hub.';

  @override
  String get flagSectionCataloguePopularMoviesTitle =>
      'Catalogue For You — Popular Movies';

  @override
  String get flagSectionCataloguePopularMoviesDescription =>
      'Displays the Popular Movies carousel with a See All shortcut in the Catalogue For You hub.';

  @override
  String get flagSectionCataloguePopularSeriesTitle =>
      'Catalogue For You — Popular Series';

  @override
  String get flagSectionCataloguePopularSeriesDescription =>
      'Displays the Popular Series carousel with a See All shortcut in the Catalogue For You hub.';

  @override
  String get flagSectionCatalogueUpcomingMoviesTitle =>
      'Catalogue For You — Upcoming Movies';

  @override
  String get flagSectionCatalogueUpcomingMoviesDescription =>
      'Displays the Upcoming Movies carousel in the Catalogue For You hub.';

  @override
  String get flagSectionCatalogueUpcomingSeriesTitle =>
      'Catalogue For You — Upcoming Series';

  @override
  String get flagSectionCatalogueUpcomingSeriesDescription =>
      'Displays the Upcoming Series carousel in the Catalogue For You hub.';

  @override
  String get flagPlayerFeatureCastTitle =>
      'Video Casting (Chromecast & AirPlay)';

  @override
  String get flagPlayerFeatureCastDescription =>
      'Enables the top-right Cast button in the video player to stream Jellyfin movies and episodes to Chromecast and AirPlay receivers.';

  @override
  String get flagCapabilityDetailTrailersTitle => 'Media Detail Trailers';

  @override
  String get flagCapabilityDetailTrailersDescription =>
      'Enables trailer discovery, ambient header previews, and the fullscreen Watch Trailer action in Movie and Series detail views.';

  @override
  String get flagDetailBackgroundTrailerAutoplayTitle =>
      'Ambient Background Trailer Preview';

  @override
  String get flagDetailBackgroundTrailerAutoplayDescription =>
      'Automatically crossfades the detail backdrop into a muted, looping trailer preview after a brief settle delay.';

  @override
  String get settingsMediaDetailTrailersSectionTitle =>
      'Trailers & Ambient Preview';

  @override
  String get settingsMediaDetailTrailersSectionSubtitle =>
      'Control muted looping trailer previews inside Movie and Series detail headers.';

  @override
  String get settingsMediaDetailTrailersCapabilityDisabledHint =>
      'Enable Media Detail Trailers in Modules & Feature Flags to turn on ambient background previews.';

  @override
  String get flagCapabilityVpnWireguardTitle =>
      'Isolated WireGuard VPN Transport';

  @override
  String get flagCapabilityVpnWireguardDescription =>
      'Enables the embedded userspace WireGuard client, fail-closed VPN routing, and dual Web/VPN server URLs.';

  @override
  String get flagSectionSettingsNetworkTransportTitle => 'Network & VPN';

  @override
  String get flagSectionSettingsNetworkTransportDescription =>
      'Shows the Network & VPN transport tab in Settings → Integrations.';

  @override
  String get networkTransportIntegrationTitle => 'Network & VPN';

  @override
  String get networkTransportIntegrationSubtitle =>
      'Route Jellyfin and Seerr directly over HTTPS or exclusively through an isolated in-app WireGuard tunnel.';

  @override
  String get networkTransportModeLabel => 'Active Transport Mode';

  @override
  String get networkTransportModeWeb => 'Web (Direct HTTPS)';

  @override
  String get networkTransportModeVpn => 'VPN (WireGuard)';

  @override
  String get networkTransportWebModeCardTitle => 'Direct Web HTTPS Active';

  @override
  String get networkTransportWebModeCardDescription =>
      'Openfin connects directly to your Jellyfin and Seerr servers over HTTPS without routing traffic through a VPN tunnel.';

  @override
  String get integrationTransportBannerWebActive =>
      'Direct HTTPS transport is active. Server requests use your Web Mode URL.';

  @override
  String integrationTransportBannerVpnConnected(String profileName) {
    return 'Isolated WireGuard tunnel connected ($profileName). All server traffic flows through the encrypted tunnel.';
  }

  @override
  String get integrationTransportBannerVpnConnecting =>
      'Verifying WireGuard peer handshake… Direct network traffic is blocked until connected.';

  @override
  String get integrationTransportBannerVpnReconnecting =>
      'Reconnecting WireGuard tunnel… Outbound requests remain safely paused.';

  @override
  String get integrationTransportBannerVpnHandshakeFailed =>
      'WireGuard handshake timed out. All server traffic is blocked to prevent IP leaks.';

  @override
  String get integrationTransportBannerVpnDisconnected =>
      'VPN mode is active while the tunnel is disconnected. Connect WireGuard or switch to Web mode.';

  @override
  String get integrationTransportBannerVpnSetupRequired =>
      'VPN mode is active without a WireGuard profile. Configure a tunnel before connecting servers.';

  @override
  String get integrationTransportBannerManageAction => 'Manage Network & VPN';

  @override
  String get wireguardSetupTitle => 'Configure WireGuard Tunnel';

  @override
  String get wireguardSetupSubtitle =>
      'Your keys are encrypted exclusively inside your device keyring and never alter host OS routing.';

  @override
  String get wireguardSetupImportFileTitle => 'Import .conf File';

  @override
  String get wireguardSetupImportFileSubtitle =>
      'Load a standard WireGuard configuration file directly into memory.';

  @override
  String get wireguardSetupPasteTitle => 'Paste .conf Configuration';

  @override
  String get wireguardSetupPasteSubtitle =>
      'Paste a wg-quick text configuration from your clipboard.';

  @override
  String get wireguardSetupScanQrTitle => 'Scan QR Code';

  @override
  String get wireguardSetupScanQrSubtitle =>
      'Scan a WireGuard client QR code using your device camera.';

  @override
  String get wireguardSetupScanQrUnavailableSubtitle =>
      'Camera QR scanning is unavailable on this device. Import or paste a .conf configuration instead.';

  @override
  String get wireguardSetupManualTitle => 'Enter Manually';

  @override
  String get wireguardSetupManualSubtitle =>
      'Configure [Interface] and [Peer] parameters field by field.';

  @override
  String get wireguardPasteDialogTitle => 'Paste WireGuard Configuration';

  @override
  String get wireguardPasteDialogCloseTooltip => 'Close dialog';

  @override
  String get wireguardPasteDialogHint =>
      '[Interface]\nPrivateKey = ...\nAddress = 10.8.0.2/32\n\n[Peer]\nPublicKey = ...\nEndpoint = vpn.example.com:51820\nAllowedIPs = 10.8.0.0/24';

  @override
  String get wireguardPasteDialogHelper =>
      'Comments and wg-quick hooks (PostUp/PostDown) are safely ignored. Temporary paste buffers are wiped on close.';

  @override
  String get wireguardPasteFromClipboardAction => 'Paste from Clipboard';

  @override
  String get wireguardPasteImportAction => 'Save & Connect';

  @override
  String get wireguardPasteCancelAction => 'Cancel';

  @override
  String get wireguardFormCreateTitle => 'New WireGuard Profile';

  @override
  String get wireguardFormEditTitle => 'Edit WireGuard Profile';

  @override
  String get wireguardProfileNameLabel => 'Profile Name';

  @override
  String get wireguardProfileNameHint => 'Home Media VPN';

  @override
  String get wireguardInterfaceSectionTitle => 'Client Interface';

  @override
  String get wireguardPrivateKeyLabel => 'Client Private Key';

  @override
  String get wireguardPrivateKeyHint => '44-character base64 Curve25519 key';

  @override
  String get wireguardPrivateKeyEditPlaceholder =>
      'Saved in secure vault — leave blank to keep';

  @override
  String get wireguardShowSecretTooltip => 'Show key';

  @override
  String get wireguardHideSecretTooltip => 'Hide key';

  @override
  String get wireguardAddressLabel => 'Tunnel Address (CIDR)';

  @override
  String get wireguardAddressHint => '10.8.0.2/32, fd42:42:42::2/64';

  @override
  String get wireguardDnsLabel => 'Tunnel DNS Servers (Optional)';

  @override
  String get wireguardDnsHint => '10.8.0.1';

  @override
  String get wireguardMtuLabel => 'MTU (1280–1500)';

  @override
  String get wireguardMtuHint => '1280';

  @override
  String get wireguardPeerSectionTitle => 'Server Peer';

  @override
  String get wireguardPublicKeyLabel => 'Server Public Key';

  @override
  String get wireguardPublicKeyHint => '44-character base64 Curve25519 key';

  @override
  String get wireguardPresharedKeyLabel => 'Preshared Key (Optional)';

  @override
  String get wireguardPresharedKeyHint =>
      'Optional 44-character base64 symmetric key';

  @override
  String get wireguardPresharedKeyEditPlaceholder =>
      'Saved in secure vault — leave blank to keep';

  @override
  String get wireguardEndpointLabel => 'Peer Endpoint (host:port)';

  @override
  String get wireguardEndpointHint => 'vpn.example.com:51820';

  @override
  String get wireguardAllowedIpsLabel => 'Allowed IPs (CIDR)';

  @override
  String get wireguardAllowedIpsHint => '10.8.0.0/24, 192.168.1.0/24';

  @override
  String get wireguardKeepaliveLabel =>
      'Persistent Keepalive (Seconds, Optional)';

  @override
  String get wireguardKeepaliveHint => '25';

  @override
  String get wireguardSaveAndConnectAction => 'Save & Connect';

  @override
  String get wireguardConnectingVerifyingHandshakeLabel =>
      'Verifying Handshake…';

  @override
  String get wireguardCancelEditAction => 'Cancel';

  @override
  String get wireguardStatusWebDirect => 'Web • Direct HTTPS';

  @override
  String get wireguardStatusConnected => 'VPN • Connected';

  @override
  String get wireguardStatusConnecting => 'VPN • Connecting…';

  @override
  String get wireguardStatusReconnecting => 'VPN • Reconnecting…';

  @override
  String get wireguardStatusHandshakeFailed => 'VPN • Handshake Failed';

  @override
  String get wireguardStatusDisconnected => 'VPN • Disconnected';

  @override
  String get wireguardStatusSetupRequired => 'VPN • Setup Required';

  @override
  String get wireguardStatusVaultError => 'VPN • Keyring Error';

  @override
  String get wireguardSummaryProfileNameLabel => 'Profile';

  @override
  String get wireguardSummaryPeerEndpointLabel => 'Peer Endpoint';

  @override
  String get wireguardSummaryTunnelIpLabel => 'Client Tunnel IP';

  @override
  String get wireguardSummaryLastHandshakeLabel => 'Last Handshake';

  @override
  String wireguardSummaryHandshakeVerifiedValue(String timestamp) {
    return 'Verified ($timestamp)';
  }

  @override
  String get wireguardSummaryHandshakePendingValue => 'Not verified yet';

  @override
  String get wireguardSummaryTrafficLabel => 'Tunnel Traffic';

  @override
  String wireguardSummaryTrafficValue(String rxFormatted, String txFormatted) {
    return '↓ $rxFormatted • ↑ $txFormatted';
  }

  @override
  String get wireguardActionConnect => 'Connect Tunnel';

  @override
  String get wireguardActionReconnect => 'Reconnect';

  @override
  String get wireguardActionTestTunnel => 'Test Tunnel';

  @override
  String get wireguardActionEditProfile => 'Edit Profile';

  @override
  String get wireguardActionDisconnect => 'Disconnect Tunnel';

  @override
  String get wireguardActionDeleteProfile => 'Delete Profile';

  @override
  String get wireguardActionSwitchToWeb => 'Switch to Web Mode';

  @override
  String get wireguardDeleteDialogTitle => 'Delete WireGuard Profile?';

  @override
  String get wireguardDeleteDialogMessage =>
      'This permanently erases the encrypted WireGuard profile and keys from this device. Jellyfin and Seerr credentials remain untouched.';

  @override
  String get wireguardDeleteDialogConfirm => 'Delete Profile';

  @override
  String get wireguardDeleteDialogCancel => 'Cancel';

  @override
  String get wireguardVaultErrorBannerTitle =>
      'Encrypted VPN keyring unavailable';

  @override
  String get wireguardVaultErrorRetryButton => 'Retry Keyring';

  @override
  String get wireguardHandshakeTimeoutBannerTitle =>
      'WireGuard handshake failed';

  @override
  String get serverUrlUseSameForVpnTitle => 'Use same URL as Web mode';

  @override
  String get serverUrlUseSameForVpnSubtitle =>
      'Turn off when your server uses a different private IP or hostname inside your WireGuard tunnel.';

  @override
  String get serverUrlWebModeLabel => 'Web Mode Server URL (HTTPS)';

  @override
  String get serverUrlWebModeOptionalLabel =>
      'Web Mode Server URL (HTTPS, Optional for VPN-only)';

  @override
  String get serverUrlWebModeHint =>
      'media.example.com or https://media.example.com/jellyfin';

  @override
  String get serverUrlWebModeHelper =>
      'HTTPS is required in Web mode. Leave blank only for pure VPN-only servers.';

  @override
  String get serverUrlVpnModeLabel => 'VPN Mode Server URL';

  @override
  String get serverUrlVpnModeHint =>
      'https://media.internal or http://10.8.0.10:8096';

  @override
  String get serverUrlVpnModeHelper =>
      'Supports HTTPS or private tunnel HTTP (RFC1918, CGNAT, IPv6 ULA, AllowedIPs, or tunnel DNS).';

  @override
  String get serverSummaryActiveEndpointLabel => 'Active Endpoint';

  @override
  String get serverSummaryWebEndpointLabel => 'Web Mode URL';

  @override
  String get serverSummaryVpnEndpointLabel => 'VPN Mode URL';

  @override
  String get serverSummarySameAsWebValue => 'Same as Web mode';

  @override
  String get serverSummaryNotConfiguredValue => 'Not configured (VPN-only)';

  @override
  String get serverActionEditEndpoints => 'Edit Server URLs';

  @override
  String get serverEditEndpointsDialogTitle => 'Edit Server URLs';

  @override
  String get serverEditEndpointsCloseTooltip => 'Close dialog';

  @override
  String get serverEditEndpointsSaveAction => 'Save URLs';

  @override
  String get serverEditEndpointsCancelAction => 'Cancel';

  @override
  String get serverMissingWebUrlBannerTitle => 'Web Mode URL required';

  @override
  String get serverMissingWebUrlBannerMessage =>
      'This server is configured for VPN-only access. Add a Web Mode HTTPS URL or switch back to VPN mode.';

  @override
  String get serverMissingVpnUrlBannerTitle => 'VPN Mode URL required';

  @override
  String get serverMissingVpnUrlBannerMessage =>
      'No VPN Mode URL is configured for this server. Set a VPN endpoint or enable \'Use same URL as Web mode\'.';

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
      'Could not read the selected WireGuard configuration. Ensure it is a valid UTF-8 .conf file or QR code.';

  @override
  String get errorWireguardCameraPermissionDenied =>
      'Camera access was denied. Allow camera permission or import/paste a .conf configuration instead.';

  @override
  String get errorWireguardQrScannerUnavailable =>
      'Camera QR scanning is unavailable on this device. Import or paste a .conf configuration instead.';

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
  String get flagPlayerFeatureCastVpnRelayTitle => 'Cast over WireGuard VPN';

  @override
  String get flagPlayerFeatureCastVpnRelayDescription =>
      'Relay Jellyfin streams locally to Chromecast and AirPlay receivers while WireGuard VPN mode is active.';

  @override
  String get errorPlayerCastVpnRelayNoLocalNetwork =>
      'Connect to the same Wi-Fi network as your Cast receiver to cast over WireGuard VPN.';

  @override
  String get errorPlayerCastVpnRelayUnavailable =>
      'VPN Cast relay is not available in this native build.';

  @override
  String get errorPlayerCastVpnRelayStartFailed =>
      'Couldn\'t start or maintain the local VPN Cast relay.';

  @override
  String get errorPlayerCastVpnRelayForegroundServiceFailed =>
      'Couldn\'t start the Android background relay service for VPN casting.';

  @override
  String get flagCapabilityDetailCreditsTitle => 'Media Detail Credits & Cast';

  @override
  String get flagCapabilityDetailCreditsDescription =>
      'Displays directors, creators, writers, studios or networks, and the horizontal cast rail inside Movie and Series detail views.';

  @override
  String get mediaDetailCreditsSectionTitle => 'Credits & Cast';

  @override
  String get mediaDetailCreditsSectionSubtitle =>
      'Choose which credits and cast sections appear below the synopsis on Media Detail screens.';

  @override
  String get settingsMediaDetailCreditsCapabilityDisabledHint =>
      'Enable Media Detail Credits & Cast in Modules & Feature Flags to customize these sections.';

  @override
  String get mediaDetailCreditsCrewTitle => 'Directors, Creators & Writers';

  @override
  String get mediaDetailCreditsCrewSubtitle =>
      'Show movie directors, series creators, and writers.';

  @override
  String get mediaDetailCreditsStudiosTitle => 'Studios & Networks';

  @override
  String get mediaDetailCreditsStudiosSubtitle =>
      'Show production studios and television networks.';

  @override
  String get mediaDetailCreditsCastTitle => 'Cast';

  @override
  String get mediaDetailCreditsCastSubtitle =>
      'Show the horizontal cast rail with actor portraits and character roles.';

  @override
  String get flagTvOverscanSafeAreaTitle => 'TV Overscan Safe Area';

  @override
  String get flagTvOverscanSafeAreaDescription =>
      'Adds a 5% safe margin (48dp × 27dp) around the TV interface to prevent edge clipping on television displays.';

  @override
  String get flagTvCollapsibleNavigationRailTitle =>
      'Collapsible TV Navigation Rail';

  @override
  String get flagTvCollapsibleNavigationRailDescription =>
      'Automatically collapses the left navigation rail to compact icons while browsing content and expands it with labels when focused.';

  @override
  String get tvOverscanSectionTitle => 'TV Display Safe Area';

  @override
  String get tvOverscanSwitchTitle => 'TV Overscan Safe Area';

  @override
  String get tvOverscanSwitchSubtitle =>
      'Keep a 5% margin (48dp × 27dp) around the screen. Turn off for zero-overscan TVs and emulators.';

  @override
  String get wireguardSetupSubtitleManualOnly =>
      'Paste a WireGuard .conf configuration or enter your tunnel settings manually.';

  @override
  String get errorFeatureFlagUnsupportedOnPlatform =>
      'This feature flag is not available on this platform.';

  @override
  String get flagCapabilityOnboardingPhoneCompanionTitle =>
      'Phone Companion Setup (QR)';

  @override
  String get flagCapabilityOnboardingPhoneCompanionDescription =>
      'Hosts a temporary, single-use local Wi-Fi setup page unlocked by QR code so you can send WireGuard VPN, Jellyfin, and Seerr settings from your phone.';

  @override
  String get flagCapabilityJellyfinQuickConnectTitle =>
      'Jellyfin Quick Connect';

  @override
  String get flagCapabilityJellyfinQuickConnectDescription =>
      'Allows passwordless Jellyfin sign-in by approving a 6-digit code from another signed-in Jellyfin device.';

  @override
  String get jellyfinQuickConnectButton => 'Sign in with Quick Connect';

  @override
  String get jellyfinQuickConnectDialogTitle => 'Jellyfin Quick Connect';

  @override
  String get jellyfinQuickConnectInitiatingStatus =>
      'Contacting Jellyfin server...';

  @override
  String get jellyfinQuickConnectInstructions =>
      'Open Jellyfin on your phone, tablet, or browser, go to Settings → Quick Connect, and enter this code.';

  @override
  String jellyfinQuickConnectServerLabel(String serverName) {
    return 'Server: $serverName';
  }

  @override
  String get jellyfinQuickConnectWaitingStatus =>
      'Waiting for approval on your other device...';

  @override
  String get jellyfinQuickConnectAuthenticatingStatus =>
      'Approved! Signing in securely...';

  @override
  String get jellyfinQuickConnectRetryingStatus =>
      'Temporary connection interruption — retrying...';

  @override
  String jellyfinQuickConnectCountdownLabel(String timeRemaining) {
    return 'Expires in $timeRemaining';
  }

  @override
  String get jellyfinQuickConnectExpiredTitle => 'Quick Connect Code Expired';

  @override
  String get jellyfinQuickConnectExpiredMessage =>
      'This 6-digit code has expired. Generate a fresh code to continue signing in.';

  @override
  String get jellyfinQuickConnectGenerateNewButton => 'Generate New Code';

  @override
  String get jellyfinQuickConnectDisabledTitle => 'Quick Connect Is Disabled';

  @override
  String get jellyfinQuickConnectDisabledMessage =>
      'Enable Quick Connect in your Jellyfin Dashboard (General → Quick Connect), or sign in using your username and password.';

  @override
  String get jellyfinQuickConnectUsePasswordButton => 'Use Password Login';

  @override
  String get jellyfinQuickConnectVpnRequiredTitle => 'VPN Tunnel Not Connected';

  @override
  String get jellyfinQuickConnectVpnRequiredMessage =>
      'VPN mode is active and your WireGuard tunnel is disconnected. Connect WireGuard first so no traffic leaves outside the tunnel.';

  @override
  String get jellyfinQuickConnectOpenNetworkButton => 'Open Network & VPN';

  @override
  String get jellyfinQuickConnectUrlRequiredHintTv =>
      'Enter your Jellyfin server URL first, or use Configure from Phone (QR) to send it effortlessly.';

  @override
  String get jellyfinQuickConnectCancelButton => 'Cancel';

  @override
  String get jellyfinQuickConnectRetryButton => 'Retry';

  @override
  String get companionOnboardingBannerTitle => 'Configure from Phone (QR)';

  @override
  String get companionOnboardingBannerSubtitle =>
      'Scan a QR code with your phone to send WireGuard VPN, Jellyfin, and Seerr settings over local Wi-Fi — no TV remote typing required.';

  @override
  String get companionOnboardingActionLabel => 'Open QR Setup';

  @override
  String get companionOnboardingWireguardTileTitle =>
      'Configure from Phone (QR)';

  @override
  String get companionOnboardingWireguardTileSubtitle =>
      'Send a WireGuard .conf file plus server URLs from your smartphone browser over local Wi-Fi.';

  @override
  String get companionOnboardingDialogTitle => 'Configure from Phone';

  @override
  String get companionOnboardingStartingMessage =>
      'Starting temporary local setup link...';

  @override
  String get companionOnboardingScanInstructions =>
      'Scan this QR code with your phone camera (on the same Wi-Fi or LAN) to open the setup page.';

  @override
  String get companionOnboardingQrSemanticsLabel =>
      'QR code to open the Openfin local phone setup page';

  @override
  String get companionOnboardingFallbackUrlLabel =>
      'Or open this local address on your phone:';

  @override
  String companionOnboardingCountdownLabel(String timeRemaining) {
    return 'Link expires in $timeRemaining';
  }

  @override
  String get companionOnboardingPrivacyNotice =>
      'Local network only • Protected by a single-use 256-bit link • Closes automatically after setup.';

  @override
  String get companionOnboardingLanHint =>
      'Make sure your phone and TV are connected to the same home Wi-Fi or router (guest Wi-Fi isolation can block direct pairing).';

  @override
  String get companionOnboardingRegenerateButton => 'Generate New QR Code';

  @override
  String get companionOnboardingCancelButton => 'Cancel';

  @override
  String get companionOnboardingDoneButton => 'Done';

  @override
  String get companionOnboardingRetryButton => 'Retry Pairing';

  @override
  String get companionOnboardingContinueQuickConnectButton =>
      'Sign in with Quick Connect';

  @override
  String get companionOnboardingExpiredTitle => 'Pairing Link Expired';

  @override
  String get companionOnboardingExpiredMessage =>
      'The temporary local link has expired and closed automatically. Generate a new QR code to continue.';

  @override
  String get companionOnboardingNetworkChangedTitle => 'Local Network Changed';

  @override
  String get companionOnboardingNetworkChangedMessage =>
      'Your TV\'s local network changed, so the previous QR link was closed for safety. Generate a new QR code on the active network.';

  @override
  String get companionOnboardingApplyingTitle => 'Applying Configuration...';

  @override
  String get companionOnboardingCompletedTitle => 'Configuration Applied';

  @override
  String get companionOnboardingPartialSuccessTitle => 'Finished with Notices';

  @override
  String get companionOnboardingStepWireguardTitle => 'WireGuard VPN';

  @override
  String get companionOnboardingStepJellyfinTitle => 'Jellyfin';

  @override
  String get companionOnboardingStepSeerrTitle => 'Seerr';

  @override
  String get companionOnboardingStepPending => 'Pending';

  @override
  String get companionOnboardingStepInProgress => 'Connecting...';

  @override
  String get companionOnboardingStepConnected => 'Connected';

  @override
  String get companionOnboardingStepUrlSaved => 'URL Saved';

  @override
  String get companionOnboardingStepStagedQuickConnect =>
      'URL Saved — Ready for Quick Connect';

  @override
  String get companionOnboardingStepStagedSignIn =>
      'URL Saved — Sign-in Required';

  @override
  String get companionOnboardingStepSkipped => 'Skipped';

  @override
  String get companionOnboardingStepSkippedVpn => 'Skipped (VPN not connected)';

  @override
  String get companionOnboardingStepFailed => 'Failed';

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
}
