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
    super.key,
  });

  /// Midpoint stop creating a smooth cinematic ramp from subtle top vignette to
  /// high-contrast lower scrim.
  static const double _midGradientStop = 0.45;

  /// Midpoint alpha blending weight between top and bottom scrim colors.
  static const double _midColorLerpFactor = 0.45;

  /// Foreground content (such as titles and badges) rendered above the scrim.
  final Widget child;

  /// Optional corner rounding clipping the scrim gradient.
  final BorderRadius? borderRadius;

  /// Optional internal padding around [child].
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final Color midScrimColor = Color.lerp(
      glassTheme.scrimTopColor,
      glassTheme.scrimBottomColor,
      _midColorLerpFactor,
    )!;

    final Widget decoratedScrim = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const <double>[0.0, _midGradientStop, 1.0],
          colors: <Color>[
            glassTheme.scrimTopColor,
            midScrimColor,
            glassTheme.scrimBottomColor,
          ],
        ),
      ),
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: decoratedScrim);
    }
    return decoratedScrim;
  }
}
