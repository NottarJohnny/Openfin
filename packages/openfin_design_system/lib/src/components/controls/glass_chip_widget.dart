import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_motion.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';

/// Accessible (`>= 48dp` hit height), zero-blur selectable Glass pill used for
/// accent palette presets, filter chips, and tag selectors.
final class GlassChipWidget extends StatelessWidget {
  /// Creates a [GlassChipWidget].
  const GlassChipWidget({
    required this.label,
    required this.isSelected,
    required this.onSelected,
    this.leading,
    this.selectedColor,
    this.semanticsLabel,
    super.key,
  });

  /// Localized chip label.
  final String label;

  /// Whether this chip is currently active/selected.
  final bool isSelected;

  /// Callback invoked when the user taps the chip.
  final VoidCallback? onSelected;

  /// Optional leading widget (for example, an icon or 3-dot palette swatch).
  final Widget? leading;

  /// Optional accent fill color applied when [isSelected] is `true`; defaults
  /// to `colorScheme.primary`.
  final Color? selectedColor;

  /// Optional screen-reader label; defaults to [label].
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;
    final Duration transitionDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.fast;

    final Color activeFillColor = selectedColor ?? colorScheme.primary;
    final Color backgroundColor = isSelected
        ? activeFillColor
        : glassTheme.subtleSurface.resolveFillColor(
            isReducedTransparencyActive: isReducedTransparencyActive,
          );
    final Color foregroundColor = isSelected
        ? OpenfinContrastResolver.selectAccessibleForegroundColor(
            activeFillColor,
          )
        : colorScheme.onSurface;
    final Color borderColor = isSelected
        ? activeFillColor
        : glassTheme.subtleSurface.resolveBorderColor(
            isReducedTransparencyActive: isReducedTransparencyActive,
          );

    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticsLabel ?? label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onSelected,
          borderRadius: OpenfinRadius.pill,
          child: AnimatedContainer(
            duration: transitionDuration,
            curve: OpenfinMotion.standardCurve,
            constraints: const BoxConstraints(
              minWidth: OpenfinSpacing.minimumTouchTarget,
              minHeight: OpenfinSpacing.minimumTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: OpenfinSpacing.medium,
              vertical: OpenfinSpacing.extraSmall,
            ),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: OpenfinRadius.pill,
              border: Border.all(
                color: borderColor,
                width: isSelected
                    ? OpenfinSpacing.selectedBorderWidth
                    : OpenfinSpacing.glassBorderWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (leading != null) ...<Widget>[
                  leading!,
                  const SizedBox(width: OpenfinSpacing.extraSmall),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      color: foregroundColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
