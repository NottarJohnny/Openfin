import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Immutable styling specification for a single `GlassSurfaceLevel` tier in
/// both normal Liquid Glass and Reduced Transparency modes.
@immutable
final class GlassSurfaceStyle {
  /// Creates a [GlassSurfaceStyle].
  const GlassSurfaceStyle({
    required this.translucentFillColor,
    required this.opaqueFillColor,
    required this.borderColor,
    required this.opaqueBorderColor,
    required this.innerHighlightColor,
    required this.shadowColor,
    required this.blurSigma,
    required this.borderWidth,
    required this.shadowBlurRadius,
    required this.shadowOffset,
  });

  /// Translucent Glass surface fill used when blur/transparency is active.
  final Color translucentFillColor;

  /// High-contrast opaque frosted fill used when Reduced Transparency is active.
  final Color opaqueFillColor;

  /// Specular 1px Glass rim border color used in normal mode.
  final Color borderColor;

  /// Higher-contrast solid border color used in Reduced Transparency mode.
  final Color opaqueBorderColor;

  /// Subtle top-edge specular inner highlight simulating curved glass refraction.
  final Color innerHighlightColor;

  /// Ambient elevation shadow color beneath floating panes and the dock.
  final Color shadowColor;

  /// Gaussian blur sigma applied by `BackdropFilter` (`0.0` for `subtle`).
  final double blurSigma;

  /// Border stroke width (normally `OpenfinSpacing.glassBorderWidth`).
  final double borderWidth;

  /// Elevation shadow blur radius (`0.0` for flat `subtle` cards).
  final double shadowBlurRadius;

  /// Elevation shadow vertical offset.
  final Offset shadowOffset;

  /// Resolves the active fill color according to [isReducedTransparencyActive].
  Color resolveFillColor({required bool isReducedTransparencyActive}) {
    return isReducedTransparencyActive ? opaqueFillColor : translucentFillColor;
  }

  /// Resolves the active border color according to
  /// [isReducedTransparencyActive].
  Color resolveBorderColor({required bool isReducedTransparencyActive}) {
    return isReducedTransparencyActive ? opaqueBorderColor : borderColor;
  }

  /// Linearly interpolates between two [GlassSurfaceStyle] tiers for smooth
  /// theme transitions.
  static GlassSurfaceStyle lerp(
    GlassSurfaceStyle first,
    GlassSurfaceStyle second,
    double factor,
  ) {
    return GlassSurfaceStyle(
      translucentFillColor: Color.lerp(
        first.translucentFillColor,
        second.translucentFillColor,
        factor,
      )!,
      opaqueFillColor: Color.lerp(
        first.opaqueFillColor,
        second.opaqueFillColor,
        factor,
      )!,
      borderColor: Color.lerp(first.borderColor, second.borderColor, factor)!,
      opaqueBorderColor: Color.lerp(
        first.opaqueBorderColor,
        second.opaqueBorderColor,
        factor,
      )!,
      innerHighlightColor: Color.lerp(
        first.innerHighlightColor,
        second.innerHighlightColor,
        factor,
      )!,
      shadowColor: Color.lerp(first.shadowColor, second.shadowColor, factor)!,
      blurSigma: lerpDouble(first.blurSigma, second.blurSigma, factor)!,
      borderWidth: lerpDouble(first.borderWidth, second.borderWidth, factor)!,
      shadowBlurRadius: lerpDouble(
        first.shadowBlurRadius,
        second.shadowBlurRadius,
        factor,
      )!,
      shadowOffset: Offset.lerp(
        first.shadowOffset,
        second.shadowOffset,
        factor,
      )!,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GlassSurfaceStyle &&
        other.translucentFillColor == translucentFillColor &&
        other.opaqueFillColor == opaqueFillColor &&
        other.borderColor == borderColor &&
        other.opaqueBorderColor == opaqueBorderColor &&
        other.innerHighlightColor == innerHighlightColor &&
        other.shadowColor == shadowColor &&
        other.blurSigma == blurSigma &&
        other.borderWidth == borderWidth &&
        other.shadowBlurRadius == shadowBlurRadius &&
        other.shadowOffset == shadowOffset;
  }

  @override
  int get hashCode => Object.hash(
    translucentFillColor,
    opaqueFillColor,
    borderColor,
    opaqueBorderColor,
    innerHighlightColor,
    shadowColor,
    blurSigma,
    borderWidth,
    shadowBlurRadius,
    shadowOffset,
  );
}
