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

  /// Floating Glass Dock label for the Catalogue preview destination.
  ///
  /// In en, this message translates to:
  /// **'Catalogue'**
  String get dockDestinationCatalogue;

  /// Floating Glass Dock label for the Movies preview destination.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get dockDestinationMovies;

  /// Floating Glass Dock label for the Series preview destination.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get dockDestinationSeries;

  /// Floating Glass Dock label for the Settings destination.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get dockDestinationSettings;

  /// Accessibility label for a Floating Glass Dock destination.
  ///
  /// In en, this message translates to:
  /// **'{label} tab'**
  String dockDestinationSemantics(String label);

  /// Compact viewport Back button label returning from Detail to Master.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get compactDetailBackLabel;

  /// Accessibility tooltip for the compact Detail Back button.
  ///
  /// In en, this message translates to:
  /// **'Return to list'**
  String get compactDetailBackTooltip;

  /// Badge indicating that media items are static offline showcase entries.
  ///
  /// In en, this message translates to:
  /// **'Offline Preview'**
  String get showcaseOfflinePreviewBadge;

  /// Informational caption clarifying that showcase tabs run 100% offline.
  ///
  /// In en, this message translates to:
  /// **'Curated local showcase data. Live Jellyfin and Seerr servers will be connected in Settings in a future phase.'**
  String get showcaseOfflinePreviewCaption;

  /// Master list subtitle for the Catalogue preview tab.
  ///
  /// In en, this message translates to:
  /// **'Seerr discovery preview'**
  String get showcaseCatalogueSubtitle;

  /// Master list subtitle for the Movies preview tab.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin cinema library preview'**
  String get showcaseMoviesSubtitle;

  /// Master list subtitle for the Series preview tab.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin series library preview'**
  String get showcaseSeriesSubtitle;

  /// Master list subtitle for the Settings tab.
  ///
  /// In en, this message translates to:
  /// **'Appearance, Liquid Glass & diagnostics'**
  String get showcaseSettingsSubtitle;

  /// Status badge for media available in the library.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get showcaseStatusAvailable;

  /// Status badge for catalogue media already requested on Seerr.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get showcaseStatusRequested;

  /// Status badge for catalogue media not yet requested.
  ///
  /// In en, this message translates to:
  /// **'Not Requested'**
  String get showcaseStatusNotRequested;

  /// Status badge for partially watched movies or series.
  ///
  /// In en, this message translates to:
  /// **'Continue Watching'**
  String get showcaseStatusContinueWatching;

  /// Status badge for completed movies or series.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get showcaseStatusWatched;

  /// Status badge for multi-episode series currently in progress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get showcaseStatusInProgress;

  /// Video specification badge for 4K HDR content.
  ///
  /// In en, this message translates to:
  /// **'4K HDR'**
  String get showcaseSpec4kHdr;

  /// Audio specification badge for Dolby Atmos tracks.
  ///
  /// In en, this message translates to:
  /// **'Dolby Atmos'**
  String get showcaseSpecDolbyAtmos;

  /// Video specification badge for Full HD content.
  ///
  /// In en, this message translates to:
  /// **'1080p'**
  String get showcaseSpecFullHd;

  /// Section title above a media item's synopsis.
  ///
  /// In en, this message translates to:
  /// **'Synopsis'**
  String get showcaseSynopsisHeader;

  /// Section title above a series item's interactive episode list.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get showcaseEpisodesHeader;

  /// Caption and accessibility text showing watch completion percentage.
  ///
  /// In en, this message translates to:
  /// **'{percent}% watched'**
  String showcaseWatchProgressLabel(int percent);

  /// Primary CTA button on Movies and Series detail views.
  ///
  /// In en, this message translates to:
  /// **'Play Preview'**
  String get showcaseActionPlayPreview;

  /// Primary CTA button on partially watched Movies and Series detail views.
  ///
  /// In en, this message translates to:
  /// **'Resume Preview'**
  String get showcaseActionResumePreview;

  /// Primary CTA button toggling a local preview Seerr request ON.
  ///
  /// In en, this message translates to:
  /// **'Request Preview'**
  String get showcaseActionRequestPreview;

  /// Secondary CTA button toggling a local preview Seerr request OFF.
  ///
  /// In en, this message translates to:
  /// **'Cancel Preview Request'**
  String get showcaseActionCancelRequestPreview;

  /// Primary CTA label for Catalogue items already available on Jellyfin.
  ///
  /// In en, this message translates to:
  /// **'Ready in Library'**
  String get showcaseActionAvailableReady;

  /// Title of the non-destructive Glass notice displayed when tapping Play or an episode.
  ///
  /// In en, this message translates to:
  /// **'Player Preview'**
  String get showcasePlaybackPreviewTitle;

  /// Message explaining that playback is simulated in the Phase 1 Glass showcase.
  ///
  /// In en, this message translates to:
  /// **'\"{mediaTitle}\" is queued in offline showcase mode. Video playback integration arrives in a later phase.'**
  String showcasePlaybackPreviewMessage(String mediaTitle);

  /// Curated Catalogue showcase item 1 title.
  ///
  /// In en, this message translates to:
  /// **'Eclipse Horizon'**
  String get showcaseCatalogueItem1Title;

  /// Curated Catalogue showcase item 1 metadata line.
  ///
  /// In en, this message translates to:
  /// **'2026 • Sci-Fi • 2h 14m'**
  String get showcaseCatalogueItem1Meta;

  /// Curated Catalogue showcase item 1 synopsis.
  ///
  /// In en, this message translates to:
  /// **'A deep-space cartographer decodes a luminous gravitational lens near Europa, revealing a silent relay left by an extinct orbital civilization.'**
  String get showcaseCatalogueItem1Synopsis;

  /// Curated Catalogue showcase item 2 title.
  ///
  /// In en, this message translates to:
  /// **'Starfall Protocol'**
  String get showcaseCatalogueItem2Title;

  /// Curated Catalogue showcase item 2 metadata line.
  ///
  /// In en, this message translates to:
  /// **'2025 • Thriller • 1h 58m'**
  String get showcaseCatalogueItem2Meta;

  /// Curated Catalogue showcase item 2 synopsis.
  ///
  /// In en, this message translates to:
  /// **'When an atmospheric observatory loses contact with three polar listening posts, an acoustic analyst races a 12-hour solar blackout to uncover the breach.'**
  String get showcaseCatalogueItem2Synopsis;

  /// Curated Catalogue showcase item 3 title.
  ///
  /// In en, this message translates to:
  /// **'Midnight Archive'**
  String get showcaseCatalogueItem3Title;

  /// Curated Catalogue showcase item 3 metadata line.
  ///
  /// In en, this message translates to:
  /// **'2026 • Mystery • 2h 06m'**
  String get showcaseCatalogueItem3Meta;

  /// Curated Catalogue showcase item 3 synopsis.
  ///
  /// In en, this message translates to:
  /// **'Inside an underground film preservation vault in Lyon, a restorer discovers an unindexed 70mm reel whose scenes mirror real-world disappearances.'**
  String get showcaseCatalogueItem3Synopsis;

  /// Curated Movies showcase item 1 title.
  ///
  /// In en, this message translates to:
  /// **'Neon Meridian'**
  String get showcaseMovieItem1Title;

  /// Curated Movies showcase item 1 metadata line.
  ///
  /// In en, this message translates to:
  /// **'2025 • Neo-Noir • 2h 08m'**
  String get showcaseMovieItem1Meta;

  /// Curated Movies showcase item 1 synopsis.
  ///
  /// In en, this message translates to:
  /// **'Across rain-slicked elevated rail lines at midnight, a retired sound designer tracks an elusive broadcast weaving through the city\'s transit network.'**
  String get showcaseMovieItem1Synopsis;

  /// Curated Movies showcase item 2 title.
  ///
  /// In en, this message translates to:
  /// **'Solaris Echo'**
  String get showcaseMovieItem2Title;

  /// Curated Movies showcase item 2 metadata line.
  ///
  /// In en, this message translates to:
  /// **'2024 • Drama • 1h 52m'**
  String get showcaseMovieItem2Meta;

  /// Curated Movies showcase item 2 synopsis.
  ///
  /// In en, this message translates to:
  /// **'Two estranged siblings reunite at a desert radio telescope to record a final astronomical transit before the facility closes forever.'**
  String get showcaseMovieItem2Synopsis;

  /// Curated Movies showcase item 3 title.
  ///
  /// In en, this message translates to:
  /// **'Velvet Noir'**
  String get showcaseMovieItem3Title;

  /// Curated Movies showcase item 3 metadata line.
  ///
  /// In en, this message translates to:
  /// **'2023 • Crime • 1h 46m'**
  String get showcaseMovieItem3Meta;

  /// Curated Movies showcase item 3 synopsis.
  ///
  /// In en, this message translates to:
  /// **'In a snowbound alpine cinema festival, a projectionist pieces together a high-stakes heist hidden inside a classic film\'s spliced frames.'**
  String get showcaseMovieItem3Synopsis;

  /// Curated Series showcase item 1 title.
  ///
  /// In en, this message translates to:
  /// **'Chronicle of Glass'**
  String get showcaseSeriesItem1Title;

  /// Curated Series showcase item 1 metadata line.
  ///
  /// In en, this message translates to:
  /// **'2025 • 2 Seasons • 16 Episodes'**
  String get showcaseSeriesItem1Meta;

  /// Curated Series showcase item 1 synopsis.
  ///
  /// In en, this message translates to:
  /// **'Architects designing a floating oceanic sanctuary uncover political rivalries and hidden maritime technology beneath the refractive glass domes.'**
  String get showcaseSeriesItem1Synopsis;

  /// Series 1 episode 1 code.
  ///
  /// In en, this message translates to:
  /// **'S01E01'**
  String get showcaseSeriesItem1Ep1Code;

  /// Series 1 episode 1 title.
  ///
  /// In en, this message translates to:
  /// **'Refraction Point'**
  String get showcaseSeriesItem1Ep1Title;

  /// Series 1 episode 1 duration.
  ///
  /// In en, this message translates to:
  /// **'52m'**
  String get showcaseSeriesItem1Ep1Duration;

  /// Series 1 episode 2 code.
  ///
  /// In en, this message translates to:
  /// **'S01E02'**
  String get showcaseSeriesItem1Ep2Code;

  /// Series 1 episode 2 title.
  ///
  /// In en, this message translates to:
  /// **'Tidal Foundations'**
  String get showcaseSeriesItem1Ep2Title;

  /// Series 1 episode 2 duration.
  ///
  /// In en, this message translates to:
  /// **'48m'**
  String get showcaseSeriesItem1Ep2Duration;

  /// Series 1 episode 3 code.
  ///
  /// In en, this message translates to:
  /// **'S01E03'**
  String get showcaseSeriesItem1Ep3Code;

  /// Series 1 episode 3 title.
  ///
  /// In en, this message translates to:
  /// **'Deep Current'**
  String get showcaseSeriesItem1Ep3Title;

  /// Series 1 episode 3 duration.
  ///
  /// In en, this message translates to:
  /// **'55m'**
  String get showcaseSeriesItem1Ep3Duration;

  /// Curated Series showcase item 2 title.
  ///
  /// In en, this message translates to:
  /// **'Orbital Drift'**
  String get showcaseSeriesItem2Title;

  /// Curated Series showcase item 2 metadata line.
  ///
  /// In en, this message translates to:
  /// **'2024 • 1 Season • 10 Episodes'**
  String get showcaseSeriesItem2Meta;

  /// Curated Series showcase item 2 synopsis.
  ///
  /// In en, this message translates to:
  /// **'A salvage crew drifting beyond Mars must negotiate fragile alliances with an autonomous station AI while conserving dwindling fuel reserves.'**
  String get showcaseSeriesItem2Synopsis;

  /// Series 2 episode 1 code.
  ///
  /// In en, this message translates to:
  /// **'S01E01'**
  String get showcaseSeriesItem2Ep1Code;

  /// Series 2 episode 1 title.
  ///
  /// In en, this message translates to:
  /// **'Apogee Burn'**
  String get showcaseSeriesItem2Ep1Title;

  /// Series 2 episode 1 duration.
  ///
  /// In en, this message translates to:
  /// **'49m'**
  String get showcaseSeriesItem2Ep1Duration;

  /// Series 2 episode 2 code.
  ///
  /// In en, this message translates to:
  /// **'S01E02'**
  String get showcaseSeriesItem2Ep2Code;

  /// Series 2 episode 2 title.
  ///
  /// In en, this message translates to:
  /// **'Silent Telemetry'**
  String get showcaseSeriesItem2Ep2Title;

  /// Series 2 episode 2 duration.
  ///
  /// In en, this message translates to:
  /// **'51m'**
  String get showcaseSeriesItem2Ep2Duration;

  /// Curated Series showcase item 3 title.
  ///
  /// In en, this message translates to:
  /// **'The Quiet Signal'**
  String get showcaseSeriesItem3Title;

  /// Curated Series showcase item 3 metadata line.
  ///
  /// In en, this message translates to:
  /// **'2026 • 1 Season • 8 Episodes'**
  String get showcaseSeriesItem3Meta;

  /// Curated Series showcase item 3 synopsis.
  ///
  /// In en, this message translates to:
  /// **'In a coastal Nordic fjord town, a marine biologist and a lighthouse technician trace an unexplained sub-surface harmonic recurring every winter solstice.'**
  String get showcaseSeriesItem3Synopsis;

  /// Series 3 episode 1 code.
  ///
  /// In en, this message translates to:
  /// **'S01E01'**
  String get showcaseSeriesItem3Ep1Code;

  /// Series 3 episode 1 title.
  ///
  /// In en, this message translates to:
  /// **'Winter Solstice'**
  String get showcaseSeriesItem3Ep1Title;

  /// Series 3 episode 1 duration.
  ///
  /// In en, this message translates to:
  /// **'54m'**
  String get showcaseSeriesItem3Ep1Duration;

  /// Series 3 episode 2 code.
  ///
  /// In en, this message translates to:
  /// **'S01E02'**
  String get showcaseSeriesItem3Ep2Code;

  /// Series 3 episode 2 title.
  ///
  /// In en, this message translates to:
  /// **'Submerged Beacon'**
  String get showcaseSeriesItem3Ep2Title;

  /// Series 3 episode 2 duration.
  ///
  /// In en, this message translates to:
  /// **'50m'**
  String get showcaseSeriesItem3Ep2Duration;

  /// Settings Master category title for Theme Mode and 3-Role Accent Palette.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsCategoryAppearanceTitle;

  /// Settings Master category subtitle for Appearance.
  ///
  /// In en, this message translates to:
  /// **'Theme mode, curated presets & 3-role accents'**
  String get settingsCategoryAppearanceSubtitle;

  /// Settings Master category title for Reduced Transparency and Glass surface gallery.
  ///
  /// In en, this message translates to:
  /// **'Glass & Accessibility'**
  String get settingsCategoryGlassTitle;

  /// Settings Master category subtitle for Glass & Accessibility.
  ///
  /// In en, this message translates to:
  /// **'Reduced Transparency, blur budget & component gallery'**
  String get settingsCategoryGlassSubtitle;

  /// Settings Master category title for openfin_core diagnostics and locale status.
  ///
  /// In en, this message translates to:
  /// **'About & Diagnostics'**
  String get settingsCategoryDiagnosticsTitle;

  /// Settings Master category subtitle for About & Diagnostics.
  ///
  /// In en, this message translates to:
  /// **'Core status, locale fallback & viewport breakpoint'**
  String get settingsCategoryDiagnosticsSubtitle;

  /// Primary localized greeting headline powered by openfin_core.
  ///
  /// In en, this message translates to:
  /// **'Hello, {applicationName}!'**
  String bootstrapGreetingHeadline(String applicationName);

  /// Subtitle confirming offline connection to the shared core package.
  ///
  /// In en, this message translates to:
  /// **'Connected locally to {corePackage}. Dark Cinema Liquid Glass shell active.'**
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

  /// Banner heading shown above the unsupported device locale fallback notice.
  ///
  /// In en, this message translates to:
  /// **'Language Fallback Active'**
  String get bootstrapGreetingFallbackTitle;

  /// Accessibility label announced while resolving local diagnostics from openfin_core.
  ///
  /// In en, this message translates to:
  /// **'Loading Openfin diagnostics'**
  String get bootstrapGreetingLoadingLabel;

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

  /// Subheading above the live Primary/Secondary/Tertiary contrast preview badges.
  ///
  /// In en, this message translates to:
  /// **'Live WCAG AA Role Preview'**
  String get accentPaletteLiveContrastLabel;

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

  /// Button label restoring default theme mode, 3-role accent palette, and transparency preferences.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get accentPaletteResetButton;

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

  /// Section title above the reusable GlassEmptyStateWidget preview in Diagnostics.
  ///
  /// In en, this message translates to:
  /// **'Empty State Preview'**
  String get emptyStatePreviewSectionTitle;

  /// Reusable GlassEmptyStateWidget sample title.
  ///
  /// In en, this message translates to:
  /// **'No Servers Configured Yet'**
  String get emptyStatePreviewTitle;

  /// Reusable GlassEmptyStateWidget sample message.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin and Seerr integration setup will appear here once connector modules are added.'**
  String get emptyStatePreviewMessage;

  /// Fallback title displayed in a split Detail pane when no item is selected.
  ///
  /// In en, this message translates to:
  /// **'Select an Item'**
  String get emptyDetailFallbackTitle;

  /// Fallback message displayed in a split Detail pane when no item is selected.
  ///
  /// In en, this message translates to:
  /// **'Choose any item from the Master list to inspect its Glass details.'**
  String get emptyDetailFallbackMessage;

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
