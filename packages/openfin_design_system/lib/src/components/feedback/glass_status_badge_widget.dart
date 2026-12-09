import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';

/// Compact semantic Glass badge used for media availability (`Available`,
/// `Requested`, `4K HDR`), playback states, and diagnostic metadata.
///
/// Computes its foreground ink through [OpenfinContrastResolver] so badge text
/// always satisfies WCAG 2.1 AA (`>= 4.5:1`) regardless of the active theme or
/// custom accent palette.
final class GlassStatusBadgeWidget extends StatelessWidget {
  /// Creates a [GlassStatusBadgeWidget].
  const GlassStatusBadgeWidget({
    required this.label,
    this.tone = GlassStatusTone.neutral,
    this.icon,
    super.key,
  });

  /// Localized badge text.
  final String label;

  /// Semantic color tone controlling the badge tint and rim.
  final GlassStatusTone tone;

  /// Optional compact leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;

    final Color toneColor = glassTheme.resolveStatusColor(
      tone: tone,
      colorScheme: colorScheme,
    );

    final Color effectiveBackgroundColor = tone == GlassStatusTone.neutral
        ? glassTheme.subtleSurface.resolveFillColor(
            isReducedTransparencyActive: isReducedTransparencyActive,
          )
        : toneColor;
    final Color effectiveForegroundColor = tone == GlassStatusTone.neutral
        ? colorScheme.onSurface
        : OpenfinContrastResolver.selectAccessibleForegroundColor(toneColor);
    final Color effectiveBorderColor = tone == GlassStatusTone.neutral
        ? glassTheme.subtleSurface.resolveBorderColor(
            isReducedTransparencyActive: isReducedTransparencyActive,
          )
        : toneColor;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: effectiveBackgroundColor,
        borderRadius: OpenfinRadius.extraSmall,
        border: Border.all(color: effectiveBorderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OpenfinSpacing.extraSmall,
          vertical: OpenfinSpacing.extraExtraSmall,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(
                icon,
                size: OpenfinSpacing.compactIconSize,
                color: effectiveForegroundColor,
              ),
              const SizedBox(width: OpenfinSpacing.extraExtraSmall),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: effectiveForegroundColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
