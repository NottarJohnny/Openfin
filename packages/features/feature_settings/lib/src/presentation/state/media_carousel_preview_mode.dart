/// Interactive preview state selector for `MediaCarouselLivePreviewWidget` in
/// Settings → UI Components.
enum MediaCarouselPreviewMode {
  /// Renders deterministic, localized sample media items.
  populated,

  /// Renders geometry-matched loading skeletons (`2:3` vs `16:9`).
  loading,

  /// Renders the localized Glass empty state card.
  empty,
}
