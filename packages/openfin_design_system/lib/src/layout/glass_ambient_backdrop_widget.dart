import 'package:material_ui/material_ui.dart';

import '../theme/openfin_glass_theme_extension.dart';
import '../theme/openfin_theme_context_extension.dart';
import '../tokens/openfin_motion.dart';
import 'glass_ambient_palette.dart';

/// Zero-blur, GPU-friendly ambient cinema backdrop sitting beneath Openfin's
/// translucent Glass panes and Floating Glass Dock (`Layer 0` of the GPU blur
/// budget).
///
/// Renders subtle, multi-point radial glows derived from the active 3-role
/// accent palette (or an optional [overridePalette] tinted from the currently
/// selected media item). When Reduced Transparency is active, radial glows are
/// suppressed so opaque high-contrast surfaces sit on a distraction-free
/// canvas.
final class GlassAmbientBackdropWidget extends StatelessWidget {
  /// Creates a [GlassAmbientBackdropWidget].
  const GlassAmbientBackdropWidget({
    required this.child,
    this.overridePalette,
    super.key,
  });

  /// Radial gradient radius for the upper-left primary ambient light source.
  static const double _primaryGlowRadius = 1.15;

  /// Radial gradient radius for the upper-right secondary ambient light source.
  static const double _secondaryGlowRadius = 1.05;

  /// Radial gradient radius for the lower floating-dock balancing light source.
  static const double _tertiaryGlowRadius = 0.95;

  /// Mid-stop falloff for smooth, banding-free radial glow diffusion.
  static const double _glowMidStop = 0.42;

  /// Mid-stop alpha retention ratio relative to the peak glow color.
  static const double _glowMidAlphaRatio = 0.35;

  /// Foreground application shell rendered over the ambient canvas.
  final Widget child;

  /// Optional contextual palette (for example, derived from the selected
  /// movie/series artwork) overriding the default accent-driven ambient glows.
  final GlassAmbientPalette? overridePalette;

  @override
  Widget build(BuildContext context) {
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;
    final Duration transitionDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.ambientShift;
    final GlassAmbientPalette effectivePalette =
        overridePalette ?? glassTheme.ambientPalette;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // WHY: Isolate the static/slow-transitioning ambient canvas and 3
        // radial glow gradients into their own compositor layer so scrolling
        // foreground grids and dock animations never repaint backdrop glows.
        RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              // Base near-OLED dark or misty pearlescent canvas.
              AnimatedContainer(
                duration: transitionDuration,
                curve: OpenfinMotion.ambientCurve,
                color: glassTheme.canvasColor,
              ),
              // Suppress ambient glows in Reduced Transparency mode so
              // high-contrast surfaces sit against a calm, uniform background.
              if (!isReducedTransparencyActive) ...<Widget>[
                _buildRadialGlowLayer(
                  alignment: const Alignment(-0.85, -0.9),
                  radius: _primaryGlowRadius,
                  glowColor: effectivePalette.primaryGlowColor,
                  duration: transitionDuration,
                ),
                _buildRadialGlowLayer(
                  alignment: const Alignment(0.9, -0.55),
                  radius: _secondaryGlowRadius,
                  glowColor: effectivePalette.secondaryGlowColor,
                  duration: transitionDuration,
                ),
                _buildRadialGlowLayer(
                  alignment: const Alignment(0.0, 0.95),
                  radius: _tertiaryGlowRadius,
                  glowColor: effectivePalette.tertiaryGlowColor,
                  duration: transitionDuration,
                ),
              ],
            ],
          ),
        ),
        child,
      ],
    );
  }

  Widget _buildRadialGlowLayer({
    required Alignment alignment,
    required double radius,
    required Color glowColor,
    required Duration duration,
  }) {
    return IgnorePointer(
      child: AnimatedContainer(
        duration: duration,
        curve: OpenfinMotion.ambientCurve,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: alignment,
            radius: radius,
            stops: const <double>[0.0, _glowMidStop, 1.0],
            colors: <Color>[
              glowColor,
              glowColor.withValues(alpha: glowColor.a * _glowMidAlphaRatio),
              glowColor.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }
}
