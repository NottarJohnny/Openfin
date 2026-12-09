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
}
