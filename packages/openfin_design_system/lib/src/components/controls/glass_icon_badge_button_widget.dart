import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';

/// Zero-blur `>= 48dp` Glass icon/label trigger button with an optional active
/// numeric badge pill and localized enabled/disabled tooltips.
final class GlassIconBadgeButtonWidget extends StatelessWidget {
  /// Creates a [GlassIconBadgeButtonWidget].
  const GlassIconBadgeButtonWidget({
    required this.icon,
    required this.tooltip,
    this.label,
    this.badgeCount = 0,
    this.disabledTooltip,
    this.onPressed,
    this.enabled = true,
    super.key,
  });

  /// Opacity applied when the button is disabled.
  static const double _disabledOpacity = 0.52;

  /// Minimum width/height of the numeric badge pill (`20dp`).
  static const double _badgeMinSize = 20.0;

  /// Leading icon displayed inside the button.
  final IconData icon;

  /// Localized tooltip and semantic label used when the button is enabled.
  final String tooltip;

  /// Optional localized visible text label beside [icon].
  final String? label;

  /// Optional active count badge; hidden when `<= 0`.
  final int badgeCount;

  /// Optional localized tooltip explaining why the button is disabled.
  final String? disabledTooltip;

  /// Callback invoked when tapped while [enabled] is `true`.
  final VoidCallback? onPressed;

  /// Controls whether the button accepts taps.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isInteractive = enabled && onPressed != null;
    final String effectiveTooltip = isInteractive
        ? tooltip
        : (disabledTooltip ?? tooltip);
    final bool hasBadge = badgeCount > 0;
    final Color badgeForegroundColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(
          colorScheme.primary,
        );

    return Semantics(
      button: true,
      enabled: isInteractive,
      label: effectiveTooltip,
      child: Tooltip(
        message: effectiveTooltip,
        child: Opacity(
          opacity: isInteractive ? 1.0 : _disabledOpacity,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: OpenfinRadius.pill,
              onTap: isInteractive ? onPressed : null,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: OpenfinSpacing.minimumTouchTarget,
                  minHeight: OpenfinSpacing.minimumTouchTarget,
                ),
                child: GlassSurfaceWidget(
                  level: GlassSurfaceLevel.subtle,
                  enableBlur: false,
                  borderRadius: OpenfinRadius.pill,
                  borderColorOverride: hasBadge && isInteractive
                      ? colorScheme.primary
                      : glassTheme.subtleSurface.resolveBorderColor(
                          isReducedTransparencyActive:
                              context.isReducedTransparencyActive,
                        ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: OpenfinSpacing.small,
                    vertical: OpenfinSpacing.extraSmall,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        icon,
                        size: OpenfinSpacing.standardIconSize,
                        color: hasBadge && isInteractive
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                      ),
                      if (label != null &&
                          label!.trim().isNotEmpty) ...<Widget>[
                        const SizedBox(width: OpenfinSpacing.extraSmall),
                        Text(
                          label!,
                          style: textTheme.labelLarge?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                      if (hasBadge) ...<Widget>[
                        const SizedBox(width: OpenfinSpacing.extraSmall),
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: _badgeMinSize,
                            minHeight: _badgeMinSize,
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: OpenfinRadius.pill,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: OpenfinSpacing.extraExtraSmall + 2,
                                vertical: 2,
                              ),
                              child: Center(
                                child: Text(
                                  '$badgeCount',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: badgeForegroundColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
