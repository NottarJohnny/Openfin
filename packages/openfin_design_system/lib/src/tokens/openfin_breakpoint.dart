/// Viewport width classifications powering Openfin's unified Adaptive
/// Master-Detail layout across smartphones, foldables, tablets, desktop, and
/// TV screens.
///
/// Side-by-side split Master-Detail (`38% / 62%`) is **exclusive to landscape
/// viewports** (`viewportWidth > viewportHeight`) of at least [medium] width
/// (`>= 600dp`). Portrait tablets therefore always use single-pane stacked
/// Master -> Detail navigation with Back controls.
///
/// Feature packages and app shells MUST read viewport tiers and split-layout
/// eligibility through [OpenfinBreakpoint] rather than writing ad-hoc width or
/// orientation comparisons.
enum OpenfinBreakpoint {
  /// Narrow smartphone viewports (`width < 600dp`) using single-pane
  /// Master -> Detail navigation.
  compact,

  /// Tablet, foldable, and landscape smartphone widths
  /// (`600dp <= width < 1024dp`), entering side-by-side split layout only when
  /// in landscape orientation (`width > height`).
  medium,

  /// Large tablet landscape, desktop, and TV widths (`width >= 1024dp`),
  /// entering generous side-by-side split layout when in landscape orientation
  /// (`width > height`).
  expanded;

  /// Upper exclusive logical-pixel threshold for [compact] viewports.
  static const double compactMaxWidth = 600.0;

  /// Upper exclusive logical-pixel threshold for [medium] viewports.
  static const double mediumMaxWidth = 1024.0;

  /// Classifies [viewportWidth] (in logical pixels) into an
  /// [OpenfinBreakpoint] tier.
  static OpenfinBreakpoint fromWidth(double viewportWidth) {
    if (viewportWidth < compactMaxWidth) {
      return OpenfinBreakpoint.compact;
    }
    if (viewportWidth < mediumMaxWidth) {
      return OpenfinBreakpoint.medium;
    }
    return OpenfinBreakpoint.expanded;
  }

  /// Returns `true` when this width tier is wide enough to host a side-by-side
  /// split layout (`medium` or `expanded`).
  ///
  /// To determine whether the active viewport should actually render side by
  /// side, combine width and orientation through [isSplitLayoutForViewport].
  bool get supportsSplitWidth =>
      this == OpenfinBreakpoint.medium || this == OpenfinBreakpoint.expanded;

  /// Returns `true` when [viewportWidth] and [viewportHeight] qualify for
  /// side-by-side Master-Detail panes (`38% / 62%`).
  ///
  /// Split layout is strictly **exclusive to landscape viewports**
  /// (`viewportWidth > viewportHeight`) whose width is at least [medium]
  /// (`>= 600dp`), keeping portrait tablets in comfortable single-pane
  /// Master -> Detail navigation.
  static bool isSplitLayoutForViewport({
    required double viewportWidth,
    required double viewportHeight,
  }) {
    return viewportWidth > viewportHeight &&
        fromWidth(viewportWidth).supportsSplitWidth;
  }
}
