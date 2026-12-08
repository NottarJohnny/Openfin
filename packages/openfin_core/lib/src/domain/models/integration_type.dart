/// External media server integration required by an Openfin module or section.
///
/// Modules declaring required integrations remain independently resilient:
/// missing or offline Jellyfin credentials never block Seerr modules and vice
/// versa.
enum IntegrationType {
  /// Jellyfin personal media library server (`Movies`, `Series`, playback).
  jellyfin,

  /// Seerr media discovery and request management server (`Catalogue`).
  seerr,
}
