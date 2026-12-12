/// Categorized error states presented by `TrailerPlayerErrorRecoveryWidget`
/// when fullscreen trailer stream resolution or native playback fails.
enum TrailerPlayerErrorKind {
  /// Generic stream extraction, format, or decoder failure.
  streamUnavailable,

  /// Remote YouTube trailer is age-restricted, geo-blocked, private, removed,
  /// or requires purchase.
  restricted,

  /// Device is offline or trailer resolution timed out.
  networkUnavailable,

  /// Jellyfin server rejected local trailer credentials (`401` / `403`).
  unauthorized,
}
