/// Viewport width classifications powering Openfin's unified Adaptive
/// Master-Detail layout across smartphones, foldables, tablets, desktop, and
/// TV screens.
///
/// Feature packages and app shells MUST read viewport tiers through
/// [OpenfinBreakpoint] rather than writing ad-hoc width comparisons.
enum OpenfinBreakpoint {
  /// Narrow portrait smartphone viewports (`width < 600dp`) using single-pane
  /// Master -> Detail navigation.
  compact,

  /// Tablet, foldable, and landscape smartphone viewports
  /// (`600dp <= width < 1024dp`) using side-by-side floating Glass panes.
  medium,

  /// Large tablet landscape, desktop, and TV viewports (`width >= 1024dp`)
  /// using generous side-by-side floating Glass panes.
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

  /// Returns `true` when Master and Detail panes should render side by side.
  bool get isSplitLayout =>
      this == OpenfinBreakpoint.medium || this == OpenfinBreakpoint.expanded;
}
