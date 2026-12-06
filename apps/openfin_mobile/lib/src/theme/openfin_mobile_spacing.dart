/// Centralized spacing, sizing, and layout constraint tokens for
/// `openfin_mobile` during Phase 1 bootstrap.
///
/// These tokens will migrate into `packages/openfin_design_system` once the
/// Glass design-system package is introduced in the next Phase 1 issue.
abstract final class OpenfinMobileSpacing {
  /// Extra-small spacing increment (`4dp`).
  static const double extraSmall = 4.0;

  /// Small spacing increment (`8dp`).
  static const double small = 8.0;

  /// Medium spacing increment (`12dp`).
  static const double medium = 12.0;

  /// Standard page and card padding (`16dp`).
  static const double regular = 16.0;

  /// Generous section padding (`20dp`).
  static const double large = 20.0;

  /// Extra-large spacing between major layout sections (`24dp`).
  static const double extraLarge = 24.0;

  /// Minimum accessible touch target size (`48dp` x `48dp`).
  static const double minimumTouchTarget = 48.0;

  /// Inner visual diameter of color swatch circles inside the 48dp hit target.
  static const double colorSwatchDiameter = 36.0;

  /// Standard border stroke width (`1dp`) for crisp card and badge outlines.
  static const double hairlineBorderWidth = 1.0;

  /// Emphasized border stroke width (`2.5dp`) highlighting active selections.
  static const double activeBorderWidth = 2.5;

  /// Standard icon size (`20dp`) used inside badges, buttons, and banners.
  static const double compactIconSize = 20.0;

  /// Leading status icon size (`24dp`) for error banners and card headers.
  static const double standardIconSize = 24.0;

  /// Openfin brand icon size (`52dp` x `52dp`) rendered in the greeting header.
  static const double brandIconSize = 52.0;

  /// Maximum readable content width (`760dp`) on medium and expanded viewports.
  static const double maximumContentWidth = 760.0;
}
