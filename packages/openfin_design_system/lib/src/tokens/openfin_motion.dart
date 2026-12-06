import 'package:material_ui/material_ui.dart';

/// Centralized animation durations and easing curves for Openfin's Liquid Glass
/// transitions.
///
/// Widgets should check `context.isReducedMotionActive` and substitute
/// [instant] when the host OS requests reduced motion.
abstract final class OpenfinMotion {
  /// Zero duration used when OS reduced-motion accessibility is enabled.
  static const Duration instant = Duration.zero;

  /// Micro-interaction duration (`140ms`) for chip selection, press feedback,
  /// and opacity shifts.
  static const Duration fast = Duration(milliseconds: 140);

  /// Standard UI transition duration (`220ms`) for segmented pills and card
  /// selection highlights.
  static const Duration standard = Duration(milliseconds: 220);

  /// Smooth expansion/collapse duration (`260ms`) for the Floating Glass Dock
  /// active tab label and pill indicator.
  static const Duration dockTransition = Duration(milliseconds: 260);

  /// Fluid Master-to-Detail transition duration (`280ms`) on `compact`
  /// viewports.
  static const Duration paneTransition = Duration(milliseconds: 280);

  /// Gentle ambient backdrop color shift duration (`420ms`) when switching
  /// between selected media items or accent palettes.
  static const Duration ambientShift = Duration(milliseconds: 420);

  /// Balanced ease-out curve for general Glass state changes.
  static const Curve standardCurve = Curves.easeOutCubic;

  /// Expressive decelerating curve for Floating Glass Dock tab expansion.
  static const Curve dockExpandCurve = Curves.easeOutQuart;

  /// Smooth symmetrical curve for ambient backdrop tint cross-fades.
  static const Curve ambientCurve = Curves.easeInOut;
}
