/// Centralized viewport width breakpoints aligned with Openfin's adaptive
/// layout specification (`compact`, `medium`, `expanded`).
///
/// Widgets read these thresholds instead of scattering raw width comparisons.
abstract final class OpenfinMobileBreakpoints {
  /// Upper bound (exclusive) for compact portrait smartphone layouts (`600dp`).
  static const double compactMaxWidth = 600.0;

  /// Upper bound (exclusive) for medium tablet / foldable / landscape layouts
  /// (`1024dp`). Viewports at or above this width are classified as expanded.
  static const double mediumMaxWidth = 1024.0;

  /// Returns `true` when [viewportWidth] falls within the compact breakpoint.
  static bool isCompact(double viewportWidth) {
    return viewportWidth < compactMaxWidth;
  }

  /// Returns `true` when [viewportWidth] falls within the medium breakpoint.
  static bool isMedium(double viewportWidth) {
    return viewportWidth >= compactMaxWidth && viewportWidth < mediumMaxWidth;
  }

  /// Returns `true` when [viewportWidth] is at or above the expanded threshold.
  static bool isExpanded(double viewportWidth) {
    return viewportWidth >= mediumMaxWidth;
  }
}
