/// Semantic availability and playback status states for curated offline
/// showcase media entries across `Catalogue`, `Movies`, and `Series`.
enum ShowcaseMediaStatus {
  /// Item is available in the local library preview.
  available,

  /// Discovery item has been requested in the Seerr preview.
  requested,

  /// Discovery item has not yet been requested in the Seerr preview.
  notRequested,

  /// Partially watched movie or series ready to resume.
  continueWatching,

  /// Completed movie or series.
  watched,

  /// Multi-episode series currently in progress.
  inProgress,
}
