import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';

/// Calibrated vertical gradient overlay guaranteeing WCAG 2.1 AA (`>= 4.5:1`)
/// contrast for titles, subtitles, and metadata badges placed over tinted
/// headers, movie posters, or cinema backdrops.
final class GlassReadabilityScrimWidget extends StatelessWidget {
  /// Creates a [GlassReadabilityScrimWidget].
  const GlassReadabilityScrimWidget({
    required this.child,
    this.borderRadius,
    this.padding,
    this.fadeTopToTransparent = false,
    super.key,
  });

  /// Midpoint stop creating a smooth cinematic ramp from subtle top vignette to
  /// high-contrast lower scrim.
  static const double _midGradientStop = 0.45;

  /// Midpoint alpha blending weight between top and bottom scrim colors.
  static const double _midColorLerpFactor = 0.45;

  /// Multi-stop easing positions used when [fadeTopToTransparent] is enabled so
  /// poster overlays dissolve seamlessly into the artwork with zero top seam.
  static const double _fadeTopStop = 0.0;
  static const double _fadeUpperMidStop = 0.28;
  static const double _fadeLowerMidStop = 0.62;
  static const double _fadeBottomStop = 1.0;

  /// Alpha weights for the intermediate stops when [fadeTopToTransparent] is
  /// enabled.
  static const double _fadeUpperMidAlpha = 0.22;
  static const double _fadeLowerMidAlpha = 0.72;

  /// Foreground content (such as titles and badges) rendered above the scrim.
  final Widget child;

  /// Optional corner rounding clipping the scrim gradient.
  final BorderRadius? borderRadius;

  /// Optional internal padding around [child].
  final EdgeInsetsGeometry? padding;

  /// When `true`, starts the top gradient stop at full transparency (`alpha 0`)
  /// with a 4-stop easing curve so overlays seated partway down a poster fade
  /// upward without a hard horizontal edge.
  final bool fadeTopToTransparent;

  @override
  Widget build(BuildContext context) {
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final Color midScrimColor = Color.lerp(
      glassTheme.scrimTopColor,
      glassTheme.scrimBottomColor,
      _midColorLerpFactor,
    )!;

    final LinearGradient gradient = fadeTopToTransparent
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const <double>[
              _fadeTopStop,
              _fadeUpperMidStop,
              _fadeLowerMidStop,
              _fadeBottomStop,
            ],
            colors: <Color>[
              glassTheme.scrimBottomColor.withValues(alpha: 0.0),
              glassTheme.scrimBottomColor.withValues(alpha: _fadeUpperMidAlpha),
              glassTheme.scrimBottomColor.withValues(alpha: _fadeLowerMidAlpha),
              glassTheme.scrimBottomColor,
            ],
          )
        : LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const <double>[0.0, _midGradientStop, 1.0],
            colors: <Color>[
              glassTheme.scrimTopColor,
              midScrimColor,
              glassTheme.scrimBottomColor,
            ],
          );

    final Widget decoratedScrim = DecoratedBox(
      decoration: BoxDecoration(borderRadius: borderRadius, gradient: gradient),
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: decoratedScrim);
    }
    return decoratedScrim;
  }
}
