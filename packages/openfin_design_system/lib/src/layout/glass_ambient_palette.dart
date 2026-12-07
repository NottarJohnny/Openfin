import 'package:material_ui/material_ui.dart';

/// Immutable 3-point radial glow color specification driving
/// `GlassAmbientBackdropWidget`.
///
/// The three glows correspond to upper-left (Primary), upper-right (Secondary),
/// and lower-center (Tertiary) ambient light sources behind translucent Glass
/// panes.
@immutable
final class GlassAmbientPalette {
  /// Creates a [GlassAmbientPalette].
  const GlassAmbientPalette({
    required this.primaryGlowColor,
    required this.secondaryGlowColor,
    required this.tertiaryGlowColor,
  });

  /// Ambient glow color anchored near the top-left corner of the viewport.
  final Color primaryGlowColor;

  /// Ambient glow color anchored near the top-right corner of the viewport.
  final Color secondaryGlowColor;

  /// Ambient glow color anchored near the lower floating dock region.
  final Color tertiaryGlowColor;

  /// Linearly interpolates between [first] and [second] ambient palettes.
  static GlassAmbientPalette lerp(
    GlassAmbientPalette first,
    GlassAmbientPalette second,
    double factor,
  ) {
    return GlassAmbientPalette(
      primaryGlowColor: Color.lerp(
        first.primaryGlowColor,
        second.primaryGlowColor,
        factor,
      )!,
      secondaryGlowColor: Color.lerp(
        first.secondaryGlowColor,
        second.secondaryGlowColor,
        factor,
      )!,
      tertiaryGlowColor: Color.lerp(
        first.tertiaryGlowColor,
        second.tertiaryGlowColor,
        factor,
      )!,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GlassAmbientPalette &&
        other.primaryGlowColor == primaryGlowColor &&
        other.secondaryGlowColor == secondaryGlowColor &&
        other.tertiaryGlowColor == tertiaryGlowColor;
  }

  @override
  int get hashCode =>
      Object.hash(primaryGlowColor, secondaryGlowColor, tertiaryGlowColor);
}
