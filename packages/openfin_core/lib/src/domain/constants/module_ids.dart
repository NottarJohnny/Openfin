/// Typed identifier constants for Openfin Level-1 page modules registered in
/// `ModuleRegistry`.
///
/// Using centralized constants prevents typo-prone raw strings across app
/// shells, routers, and feature manifests.
abstract final class ModuleIds {
  /// Seerr discovery and request catalogue module.
  static const String catalogue = 'catalogue';

  /// Jellyfin movies library module.
  static const String movies = 'movies';

  /// Jellyfin series library module.
  static const String series = 'series';

  /// Core-required Settings module (`isCoreRequired: true`).
  static const String settings = 'settings';
}
