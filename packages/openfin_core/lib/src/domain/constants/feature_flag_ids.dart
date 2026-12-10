/// Typed identifier constants for all registered Openfin feature flags.
///
/// Naming convention:
/// - `module.<name>` for Level-1 page modules (Floating Glass Dock targets).
/// - `section.<module>.<name>` for Level-2 independent UI slot sections.
abstract final class FeatureFlagIds {
  /// Level-1 module flag controlling the Catalogue (Seerr) destination.
  static const String moduleCatalogue = 'module.catalogue';

  /// Level-1 module flag controlling the Movies (Jellyfin) destination.
  static const String moduleMovies = 'module.movies';

  /// Level-1 module flag controlling the Series (Jellyfin) destination.
  static const String moduleSeries = 'module.series';

  /// Level-1 module flag for Settings (core-required; locked enabled).
  static const String moduleSettings = 'module.settings';

  /// Level-2 section flag controlling the Catalogue Filter button and Glass
  /// Filter Popup (`dependsOnFlags: [moduleCatalogue]`).
  static const String sectionCatalogueFilters = 'section.catalogue.filters';

  /// Level-2 section flag controlling the Seerr Trending section inside the
  /// Catalogue For You hub (`dependsOnFlags: [moduleCatalogue]`).
  static const String sectionCatalogueTrending = 'section.catalogue.trending';

  /// Level-2 section flag controlling the Movies Filter button and Glass
  /// Filter Popup (`dependsOnFlags: [moduleMovies]`).
  static const String sectionMoviesFilters = 'section.movies.filters';

  /// Level-2 section flag controlling the Series Filter button and Glass
  /// Filter Popup (`dependsOnFlags: [moduleSeries]`).
  static const String sectionSeriesFilters = 'section.series.filters';

  /// Level-2 section flag controlling Runtime Diagnostics inside Settings.
  static const String sectionSettingsDiagnostics =
      'section.settings.diagnostics';

  /// Level-2 experimental section flag controlling the Glass Surface Gallery
  /// inside Settings → Appearance & Language.
  static const String sectionSettingsGlassGallery =
      'section.settings.glass_gallery';

  /// Level-2 section flag controlling the Jellyfin integration card inside
  /// Settings → Integrations (`UiSlotIds.settingsIntegrations`).
  static const String settingsIntegrationJellyfin =
      'settings.integration.jellyfin';

  /// Level-2 section flag controlling the Seerr integration card inside
  /// Settings → Integrations (`UiSlotIds.settingsIntegrations`).
  static const String settingsIntegrationSeerr = 'settings.integration.seerr';

  /// Level-2 section flag controlling the UI Components customization section
  /// inside Settings → UI Components (`UiSlotIds.settingsComponents`) and
  /// enabling custom component variant resolution across all slots.
  static const String settingsSectionComponentVariants =
      'settings.section.component_variants';

  /// Capability flag controlling availability of the `16:9` Spotlight Backdrop
  /// Carousel variant for `ComponentSlotIds.mediaCarousel`.
  static const String componentCarouselSpotlightBackdrop =
      'component.carousel.spotlight_backdrop';
}
