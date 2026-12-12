/// Controls how `AdaptiveExpandableDetailScaffold` presents the selected
/// detail subtree across viewport breakpoints.
enum AdaptiveDetailPresentationMode {
  /// Default responsive presentation: renders a `38% / 62%` side-by-side split
  /// in landscape viewports (`width >= 600dp && width > height`) and a
  /// centered elevated Glass popup on compact or portrait viewports.
  adaptive,

  /// Always keeps the master pane full-width across every breakpoint and
  /// presents the selected detail subtree inside the centered elevated Glass
  /// popup (with card-to-popup morph transition when an origin rect is
  /// supplied).
  popupAlways,
}
