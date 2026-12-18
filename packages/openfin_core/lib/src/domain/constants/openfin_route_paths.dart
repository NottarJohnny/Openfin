/// Typed GoRouter route path constants for Openfin's top-level modules and
/// deep-linked sub-routes.
abstract final class OpenfinRoutePaths {
  /// Root route path for the Catalogue (Seerr) module.
  static const String catalogue = '/catalogue';

  /// Root route path for the unified Library (Jellyfin) module.
  static const String library = '/library';

  /// Top-level fullscreen route path for the integrated Video Player module.
  static const String player = '/player';

  /// Top-level fullscreen route path for the in-app **Watch Trailer** player.
  static const String trailerPlayer = '/trailer';

  /// Root route path for the Settings module.
  static const String settings = '/settings';

  /// Parameterized route pattern for deep-linking directly to a Settings
  /// category (for example, `/settings/integrations`).
  static const String settingsCategoryPattern = '/settings/:categoryId';

  /// Direct deep-link path to Settings → Integrations.
  static const String settingsIntegrations = '/settings/integrations';

  /// Query parameter name selecting a specific sub-tab inside Settings →
  /// Integrations (for example, `?tab=network`).
  static const String settingsIntegrationsTabQueryParameter = 'tab';

  /// Query parameter value targeting Tab #1 (`Network & VPN`, `priority: 5`)
  /// inside Settings → Integrations.
  static const String settingsIntegrationsNetworkTabValue = 'network';

  /// Direct deep-link path opening Settings → Integrations focused on the
  /// `Network & VPN` tab.
  static const String settingsIntegrationsNetwork =
      '/settings/integrations?tab=network';

  /// Direct deep-link path to Settings → Modules & Feature Flags.
  static const String settingsModules = '/settings/modules';

  /// Builds a concrete deep-link route path targeting [categoryId] inside the
  /// Settings module.
  static String settingsCategory(String categoryId) => '/settings/$categoryId';
}
