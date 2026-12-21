/// Centralized spacing, border, touch-target, floating-dock, and split-pane
/// geometry tokens shared across all Openfin Glass UI surfaces.
abstract final class OpenfinSpacing {
  /// Extra-extra-small spacing (`4dp`) for tight icon/label separation.
  static const double extraExtraSmall = 4.0;

  /// Extra-small spacing (`8dp`) for compact inline clusters and chip gaps.
  static const double extraSmall = 8.0;

  /// Small spacing (`12dp`) for card internal rhythm and pane gutters.
  static const double small = 12.0;

  /// Medium spacing (`16dp`) for standard screen edges and card padding.
  static const double medium = 16.0;

  /// Large spacing (`20dp`) for spacious Detail panels and medium shell edges.
  static const double large = 20.0;

  /// Extra-large spacing (`24dp`) for major section breaks and expanded margins.
  static const double extraLarge = 24.0;

  /// Extra-extra-large spacing (`32dp`) for hero breathing room on large displays.
  static const double extraExtraLarge = 32.0;

  /// Minimum interactive touch target (`48dp x 48dp`) per WCAG & Material 3
  /// accessibility guidelines.
  static const double minimumTouchTarget = 48.0;

  /// Crisp hairline width (`1.0dp`) used for specular Liquid Glass rims.
  static const double glassBorderWidth = 1.0;

  /// Subtle selected border width (`1.5dp`) highlighting active Glass cards and
  /// accent swatches.
  static const double selectedBorderWidth = 1.5;

  /// Height of the ultra-compact Floating Glass Dock pill (`60dp`).
  static const double floatingDockHeight = 60.0;

  /// Vertical margin keeping the Floating Glass Dock lifted above bottom safe
  /// areas (`12dp`).
  static const double floatingDockBottomMargin = 12.0;

  /// Extra scroll clearance above the Floating Glass Dock so the last list
  /// item or button is never visually clipped or hard to tap (`20dp`).
  static const double floatingDockScrollClearance = 20.0;

  /// Horizontal internal padding inside the Floating Glass Dock shell (`8dp`).
  static const double floatingDockHorizontalPadding = 8.0;

  /// Vertical internal padding inside the Floating Glass Dock shell (`6dp`).
  static const double floatingDockVerticalPadding = 6.0;

  /// Horizontal spacing between the active dock icon and its expanded label.
  static const double floatingDockIconLabelGap = 8.0;

  /// Horizontal padding inside an active expanded dock tab pill (`14dp`).
  static const double floatingDockActiveItemHorizontalPadding = 14.0;

  /// Horizontal padding inside an inactive icon-only dock tab (`10dp`).
  static const double floatingDockInactiveItemHorizontalPadding = 10.0;

  /// Proportional flex weight for the Master pane in side-by-side layouts
  /// (`38%` Master / `62%` Detail).
  static const int masterPaneFlex = 38;

  /// Proportional flex weight for the Detail pane in side-by-side layouts
  /// (`38%` Master / `62%` Detail).
  static const int detailPaneFlex = 62;

  /// Maximum content width (`1440dp`) applied on ultra-wide `expanded`
  /// displays so split Master-Detail panes remain comfortable to scan.
  static const double expandedMaxContentWidth = 1440.0;

  /// Standard glass progress bar track height (`6dp`).
  static const double progressBarHeight = 6.0;

  /// Standard icon size for dock tabs and primary section headers (`22dp`).
  static const double standardIconSize = 22.0;

  /// Compact icon size for chips, status badges, and inline metadata (`16dp`).
  static const double compactIconSize = 16.0;

  /// Horizontal 5% TV overscan safe-area inset (`48dp` on canonical `960×540dp`
  /// 10-foot displays).
  static const double tvOverscanHorizontal = 48.0;

  /// Vertical 5% TV overscan safe-area inset (`27dp` on canonical `960×540dp`
  /// 10-foot displays).
  static const double tvOverscanVertical = 27.0;

  /// Compact icon-only width (`76dp`) of the collapsed Left Glass Navigation
  /// Rail while browsing content on TV.
  static const double tvNavigationRailCollapsedWidth = 76.0;

  /// Expanded width (`228dp`) of the Left Glass Navigation Rail displaying
  /// icons and localized destination labels on TV.
  static const double tvNavigationRailExpandedWidth = 228.0;

  /// Crisp luminous focus ring stroke width (`2.5dp`) highlighting D-Pad and
  /// keyboard focus across all interactive Glass controls.
  static const double focusRingWidth = 2.5;
}
