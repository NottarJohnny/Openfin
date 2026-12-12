/// Typed identifier constants for Openfin Level-1 page modules registered in
/// `ModuleRegistry`.
///
/// Using centralized constants prevents typo-prone raw strings across app
/// shells, routers, and feature manifests.
abstract final class ModuleIds {
  /// Seerr discovery and request catalogue module.
  static const String catalogue = 'catalogue';

  /// Unified Jellyfin personal media library module (Movies & Series).
  static const String library = 'library';

  /// Integrated fullscreen video player module.
  static const String player = 'player';

  /// Core-required Settings module (`isCoreRequired: true`).
  static const String settings = 'settings';
}
