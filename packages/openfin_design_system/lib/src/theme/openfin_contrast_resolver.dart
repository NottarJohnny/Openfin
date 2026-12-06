import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// WCAG 2.1 AA (`>= 4.5:1`) contrast calculator and 3-step foreground ink
/// resolver shared across Openfin's theme builder and Glass components.
abstract final class OpenfinContrastResolver {
  /// Pure white ink preferred on deeper saturated or dark fills.
  static const Color lightInkForeground = Color(0xFFFFFFFF);

  /// Midnight-slate dark ink preferred on bright or pastel fills whenever it
  /// satisfies WCAG 2.1 AA (`>= 4.5:1`).
  static const Color darkInkForeground = Color(0xFF0B1220);

  /// Pure black ink fallback reserved for narrow mid-luminance fills where
  /// neither pure white nor midnight-slate reaches `4.5:1`.
  static const Color pureBlackInkForeground = Color(0xFF000000);

  /// Minimum WCAG 2.1 AA contrast ratio for normal body and label text.
  static const double wcagAaMinimumContrastRatio = 4.5;

  /// WCAG 2.1 relative-luminance offset added to numerator and denominator.
  static const double _wcagLuminanceOffset = 0.05;

  /// Selects an accessible foreground ink color for [backgroundColor] while
  /// mathematically guaranteeing WCAG 2.1 AA (`>= 4.5:1`) across every opaque
  /// RGB color:
  ///
  /// 1. Compare [lightInkForeground] (`#FFFFFF`) and [darkInkForeground]
  ///    (`#0B1220`) and pick the higher-contrast brand candidate.
  /// 2. Return that candidate immediately if its contrast ratio is `>= 4.5:1`.
  /// 3. For narrow mid-luminance fills (such as `#7A7A7A`) where neither white
  ///    nor midnight-slate reaches `4.5:1`, fall back to
  ///    [pureBlackInkForeground] (`#000000`), which guarantees `>= sqrt(21) ≈
  ///    4.58:1` against every opaque RGB color.
  static Color selectAccessibleForegroundColor(Color backgroundColor) {
    final double darkContrast = calculateContrastRatio(
      backgroundColor,
      darkInkForeground,
    );
    final double lightContrast = calculateContrastRatio(
      backgroundColor,
      lightInkForeground,
    );

    final Color preferredForeground = lightContrast >= darkContrast
        ? lightInkForeground
        : darkInkForeground;
    final double preferredContrast = math.max(lightContrast, darkContrast);

    if (preferredContrast >= wcagAaMinimumContrastRatio) {
      return preferredForeground;
    }

    // Mid-luminance edge zone: neither pure white (L = 1.0) nor midnight-slate
    // (L ≈ 0.0061) reaches 4.5:1, so fall back to pure black (L = 0.0), which
    // guarantees > 4.66:1 across the entire gap above L ≈ 0.1833.
    return pureBlackInkForeground;
  }

  /// Calculates the WCAG 2.1 relative-luminance contrast ratio (`1.0` to
  /// `21.0`) between [firstColor] and [secondColor].
  static double calculateContrastRatio(Color firstColor, Color secondColor) {
    final double firstLuminance = firstColor.computeLuminance();
    final double secondLuminance = secondColor.computeLuminance();
    final double brighterLuminance = math.max(firstLuminance, secondLuminance);
    final double darkerLuminance = math.min(firstLuminance, secondLuminance);
    return (brighterLuminance + _wcagLuminanceOffset) /
        (darkerLuminance + _wcagLuminanceOffset);
  }
}
