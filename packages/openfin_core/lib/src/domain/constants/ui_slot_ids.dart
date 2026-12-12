/// Typed identifier constants for named extensible UI slots across Openfin.
///
/// Level-2 `OpenfinSectionDescriptor` entries target one of these slot IDs so
/// features can enrich screens without direct horizontal imports.
abstract final class UiSlotIds {
  /// Extensible slot rendered below core Appearance & Language controls.
  static const String settingsAppearance = 'settings.appearance';

  /// Extensible slot rendered below core Modules & Feature Flags controls.
  static const String settingsModules = 'settings.modules';

  /// Extensible slot hosting Jellyfin, Seerr, and future connector settings.
  static const String settingsIntegrations = 'settings.integrations';

  /// Extensible slot hosting future dynamic UI component injection settings.
  static const String settingsComponents = 'settings.components';

  /// Extensible slot rendered inside the **UI Components → General** Settings
  /// tab below built-in general component selectors.
  static const String settingsComponentsGeneral = 'settings.components.general';

  /// Extensible slot rendered inside the **UI Components → Catalogue** Settings
  /// tab for future Catalogue-specific component customization controls.
  static const String settingsComponentsCatalogue =
      'settings.components.catalogue';

  /// Extensible slot rendered inside the **UI Components → Library** Settings
  /// tab for future Library-specific component customization controls.
  static const String settingsComponentsLibrary = 'settings.components.library';

  /// Extensible slot rendered inside the **UI Components → Media Detail**
  /// Settings tab below built-in metadata pill toggles and variant controls.
  static const String settingsComponentsMediaDetail =
      'settings.components.media_detail';

  /// Extensible slot rendered inside the **UI Components → Player** Settings
  /// tab below the Player HUD selector and Subtitle Appearance controls.
  static const String settingsComponentsPlayer = 'settings.components.player';

  /// Extensible slot hosting runtime diagnostics and health readouts.
  static const String settingsDiagnostics = 'settings.diagnostics';

  /// Reserved cross-module slot for media detail actions (for example, Seerr
  /// request actions contributed into Jellyfin detail screens).
  static const String mediaDetailActions = 'media.detail.actions';

  /// Extensible slot hosting discovery sections inside the Catalogue **For You**
  /// tab (populated by the Seerr Trending section by default).
  static const String catalogueForYouSections = 'catalogue.for_you.sections';

  /// Official injectable Detail container slot rendered inside the Catalogue
  /// split Detail pane (landscape) or Glass Detail Popup (portrait/compact).
  static const String catalogueDetail = 'catalogue.detail';

  /// Official injectable Detail container slot rendered inside the unified
  /// Library split Detail pane (landscape) or Glass Detail Popup
  /// (portrait/compact) for both Movie and Series items.
  static const String libraryDetail = 'library.detail';
}
