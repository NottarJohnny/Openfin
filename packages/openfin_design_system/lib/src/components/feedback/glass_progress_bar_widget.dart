import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';

/// Translucent Glass track with an accent-colored watch-progress indicator bar
/// safely clamped to `0.0..1.0`.
final class GlassProgressBarWidget extends StatelessWidget {
  /// Creates a [GlassProgressBarWidget].
  const GlassProgressBarWidget({
    required this.progress,
    this.accentColor,
    this.semanticsLabel,
    super.key,
  });

  /// Watch progress fraction (`0.0` = unwatched, `1.0` = fully watched).
  final double progress;

  /// Optional fill color overriding `colorScheme.primary`.
  final Color? accentColor;

  /// Optional screen-reader description of playback progress.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;
    final double clampedProgress = progress.clamp(0.0, 1.0);

    final Color trackColor = glassTheme.subtleSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color borderColor = glassTheme.subtleSurface.resolveBorderColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color indicatorColor = accentColor ?? colorScheme.primary;

    return Semantics(
      label: semanticsLabel,
      value: '${(clampedProgress * 100).round()}%',
      child: ClipRRect(
        borderRadius: OpenfinRadius.pill,
        child: Container(
          height: OpenfinSpacing.progressBarHeight,
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: OpenfinRadius.pill,
            border: Border.all(color: borderColor),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: clampedProgress,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: indicatorColor,
                  borderRadius: OpenfinRadius.pill,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
