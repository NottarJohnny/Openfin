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
  String get compactDetailBackLabel => 'Back';

  @override
  String get compactDetailBackTooltip => 'Return to list';

  @override
  String get showcaseOfflinePreviewBadge => 'Offline Preview';

  @override
  String get showcaseOfflinePreviewCaption =>
      'Curated local showcase data. Live Jellyfin and Seerr servers will be connected in Settings in a future phase.';

  @override
  String get showcaseCatalogueSubtitle => 'Seerr discovery preview';

  @override
  String get showcaseMoviesSubtitle => 'Jellyfin cinema library preview';

  @override
  String get showcaseSeriesSubtitle => 'Jellyfin series library preview';

  @override
  String get showcaseSettingsSubtitle =>
      'Appearance, Liquid Glass & diagnostics';

  @override
  String get showcaseStatusAvailable => 'Available';

  @override
  String get showcaseStatusRequested => 'Requested';

  @override
  String get showcaseStatusNotRequested => 'Not Requested';

  @override
  String get showcaseStatusContinueWatching => 'Continue Watching';

  @override
  String get showcaseStatusWatched => 'Watched';

  @override
  String get showcaseStatusInProgress => 'In Progress';

  @override
  String get showcaseSpec4kHdr => '4K HDR';

  @override
  String get showcaseSpecDolbyAtmos => 'Dolby Atmos';

  @override
  String get showcaseSpecFullHd => '1080p';

  @override
  String get showcaseSynopsisHeader => 'Synopsis';

  @override
  String get showcaseEpisodesHeader => 'Episodes';

  @override
  String showcaseWatchProgressLabel(int percent) {
    return '$percent% watched';
  }

  @override
  String get showcaseActionPlayPreview => 'Play Preview';

  @override
  String get showcaseActionResumePreview => 'Resume Preview';

  @override
  String get showcaseActionRequestPreview => 'Request Preview';

  @override
  String get showcaseActionCancelRequestPreview => 'Cancel Preview Request';

  @override
  String get showcaseActionAvailableReady => 'Ready in Library';

  @override
  String get showcasePlaybackPreviewTitle => 'Player Preview';

  @override
  String showcasePlaybackPreviewMessage(String mediaTitle) {
    return '\"$mediaTitle\" is queued in offline showcase mode. Video playback integration arrives in a later phase.';
  }

  @override
  String get showcaseCatalogueItem1Title => 'Eclipse Horizon';

  @override
  String get showcaseCatalogueItem1Meta => '2026 • Sci-Fi • 2h 14m';

  @override
  String get showcaseCatalogueItem1Synopsis =>
      'A deep-space cartographer decodes a luminous gravitational lens near Europa, revealing a silent relay left by an extinct orbital civilization.';

  @override
  String get showcaseCatalogueItem2Title => 'Starfall Protocol';

  @override
  String get showcaseCatalogueItem2Meta => '2025 • Thriller • 1h 58m';

  @override
  String get showcaseCatalogueItem2Synopsis =>
      'When an atmospheric observatory loses contact with three polar listening posts, an acoustic analyst races a 12-hour solar blackout to uncover the breach.';

  @override
  String get showcaseCatalogueItem3Title => 'Midnight Archive';

  @override
  String get showcaseCatalogueItem3Meta => '2026 • Mystery • 2h 06m';

  @override
  String get showcaseCatalogueItem3Synopsis =>
      'Inside an underground film preservation vault in Lyon, a restorer discovers an unindexed 70mm reel whose scenes mirror real-world disappearances.';

  @override
  String get showcaseMovieItem1Title => 'Neon Meridian';

  @override
  String get showcaseMovieItem1Meta => '2025 • Neo-Noir • 2h 08m';

  @override
  String get showcaseMovieItem1Synopsis =>
      'Across rain-slicked elevated rail lines at midnight, a retired sound designer tracks an elusive broadcast weaving through the city\'s transit network.';

  @override
  String get showcaseMovieItem2Title => 'Solaris Echo';

  @override
  String get showcaseMovieItem2Meta => '2024 • Drama • 1h 52m';

  @override
  String get showcaseMovieItem2Synopsis =>
      'Two estranged siblings reunite at a desert radio telescope to record a final astronomical transit before the facility closes forever.';

  @override
  String get showcaseMovieItem3Title => 'Velvet Noir';

  @override
  String get showcaseMovieItem3Meta => '2023 • Crime • 1h 46m';

  @override
  String get showcaseMovieItem3Synopsis =>
      'In a snowbound alpine cinema festival, a projectionist pieces together a high-stakes heist hidden inside a classic film\'s spliced frames.';

  @override
  String get showcaseSeriesItem1Title => 'Chronicle of Glass';

  @override
  String get showcaseSeriesItem1Meta => '2025 • 2 Seasons • 16 Episodes';

  @override
  String get showcaseSeriesItem1Synopsis =>
      'Architects designing a floating oceanic sanctuary uncover political rivalries and hidden maritime technology beneath the refractive glass domes.';

  @override
  String get showcaseSeriesItem1Ep1Code => 'S01E01';

  @override
  String get showcaseSeriesItem1Ep1Title => 'Refraction Point';

  @override
  String get showcaseSeriesItem1Ep1Duration => '52m';

  @override
  String get showcaseSeriesItem1Ep2Code => 'S01E02';

  @override
  String get showcaseSeriesItem1Ep2Title => 'Tidal Foundations';

  @override
  String get showcaseSeriesItem1Ep2Duration => '48m';

  @override
  String get showcaseSeriesItem1Ep3Code => 'S01E03';

  @override
  String get showcaseSeriesItem1Ep3Title => 'Deep Current';

  @override
  String get showcaseSeriesItem1Ep3Duration => '55m';

  @override
  String get showcaseSeriesItem2Title => 'Orbital Drift';

  @override
  String get showcaseSeriesItem2Meta => '2024 • 1 Season • 10 Episodes';

  @override
  String get showcaseSeriesItem2Synopsis =>
      'A salvage crew drifting beyond Mars must negotiate fragile alliances with an autonomous station AI while conserving dwindling fuel reserves.';

  @override
  String get showcaseSeriesItem2Ep1Code => 'S01E01';

  @override
  String get showcaseSeriesItem2Ep1Title => 'Apogee Burn';

  @override
  String get showcaseSeriesItem2Ep1Duration => '49m';

  @override
  String get showcaseSeriesItem2Ep2Code => 'S01E02';

  @override
  String get showcaseSeriesItem2Ep2Title => 'Silent Telemetry';

  @override
  String get showcaseSeriesItem2Ep2Duration => '51m';

  @override
  String get showcaseSeriesItem3Title => 'The Quiet Signal';

  @override
  String get showcaseSeriesItem3Meta => '2026 • 1 Season • 8 Episodes';

  @override
  String get showcaseSeriesItem3Synopsis =>
      'In a coastal Nordic fjord town, a marine biologist and a lighthouse technician trace an unexplained sub-surface harmonic recurring every winter solstice.';

  @override
  String get showcaseSeriesItem3Ep1Code => 'S01E01';

  @override
  String get showcaseSeriesItem3Ep1Title => 'Winter Solstice';

  @override
  String get showcaseSeriesItem3Ep1Duration => '54m';

  @override
  String get showcaseSeriesItem3Ep2Code => 'S01E02';

  @override
  String get showcaseSeriesItem3Ep2Title => 'Submerged Beacon';

  @override
  String get showcaseSeriesItem3Ep2Duration => '50m';

  @override
  String get settingsCategoryAppearanceTitle => 'Appearance';

  @override
  String get settingsCategoryAppearanceSubtitle =>
      'Theme mode, curated presets & 3-role accents';

  @override
  String get settingsCategoryGlassTitle => 'Glass & Accessibility';

  @override
  String get settingsCategoryGlassSubtitle =>
      'Reduced Transparency, blur budget & component gallery';

  @override
  String get settingsCategoryDiagnosticsTitle => 'About & Diagnostics';

  @override
  String get settingsCategoryDiagnosticsSubtitle =>
      'Core status, locale fallback & viewport breakpoint';

  @override
  String bootstrapGreetingHeadline(String applicationName) {
    return 'Hello, $applicationName!';
  }

  @override
  String bootstrapGreetingSubtitle(String corePackage) {
    return 'Connected locally to $corePackage. Dark Cinema Liquid Glass shell active.';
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
  String get accentPaletteResetButton => 'Reset to default';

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
  String get emptyStatePreviewSectionTitle => 'Empty State Preview';

  @override
  String get emptyStatePreviewTitle => 'No Servers Configured Yet';

  @override
  String get emptyStatePreviewMessage =>
      'Jellyfin and Seerr integration setup will appear here once connector modules are added.';

  @override
  String get emptyDetailFallbackTitle => 'Select an Item';

  @override
  String get emptyDetailFallbackMessage =>
      'Choose any item from the Master list to inspect its Glass details.';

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
  String get errorUnexpected =>
      'An unexpected error occurred. Default appearance remains active.';
}
