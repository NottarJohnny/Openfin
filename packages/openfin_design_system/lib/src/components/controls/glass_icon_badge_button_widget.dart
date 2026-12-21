import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../focus/glass_focus_frame_widget.dart';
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
    this.isCircular = false,
    this.isActive = false,
    this.focusNode,
    this.autofocus = false,
    super.key,
  });

  /// Opacity applied when the button is disabled.
  static const double _disabledOpacity = 0.52;

  /// Minimum width/height of the numeric badge pill (`20dp`).
  static const double _badgeMinSize = 20.0;

  /// Horizontal internal padding inside the numeric badge pill.
  static const double _badgeHorizontalPadding = 6.0;

  /// Vertical internal padding inside the numeric badge pill.
  static const double _badgeVerticalPadding = 2.0;

  /// Corner overhang offset placing the count badge on circular icon buttons.
  static const double _circularBadgeOffset = -4.0;

  /// Subtle primary fill alpha used when a circular toggle button is active.
  static const double _activeFillAlpha = 0.22;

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

  /// When `true`, renders a compact `48dp x 48dp` circular icon button with any
  /// active [badgeCount] overlaid in the top-right corner.
  final bool isCircular;

  /// Highlights the button as an active toggle (for example, when an inline
  /// search input is expanded).
  final bool isActive;

  /// Optional focus node allowing callers to manage focus programmatically.
  final FocusNode? focusNode;

  /// Requests focus automatically on mount when `true`.
  final bool autofocus;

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
    final bool isHighlighted = (hasBadge || isActive) && isInteractive;
    final Color badgeForegroundColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(
          colorScheme.primary,
        );
    final Color resolvedBorderColor = isHighlighted
        ? colorScheme.primary
        : glassTheme.subtleSurface.resolveBorderColor(
            isReducedTransparencyActive: context.isReducedTransparencyActive,
          );
    final Color resolvedIconColor = isHighlighted
        ? colorScheme.primary
        : colorScheme.onSurface;

    final Widget badgePill = ConstrainedBox(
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
            horizontal: _badgeHorizontalPadding,
            vertical: _badgeVerticalPadding,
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
    );

    final Widget buttonSurface = isCircular
        ? Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              SizedBox(
                width: OpenfinSpacing.minimumTouchTarget,
                height: OpenfinSpacing.minimumTouchTarget,
                child: GlassSurfaceWidget(
                  level: GlassSurfaceLevel.subtle,
                  enableBlur: false,
                  borderRadius: OpenfinRadius.pill,
                  borderColorOverride: resolvedBorderColor,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isActive && isInteractive
                          ? colorScheme.primary.withValues(
                              alpha: _activeFillAlpha,
                            )
                          : Colors.transparent,
                      borderRadius: OpenfinRadius.pill,
                    ),
                    child: Center(
                      child: Icon(
                        icon,
                        size: OpenfinSpacing.standardIconSize,
                        color: resolvedIconColor,
                      ),
                    ),
                  ),
                ),
              ),
              if (hasBadge)
                Positioned(
                  top: _circularBadgeOffset,
                  right: _circularBadgeOffset,
                  child: IgnorePointer(child: badgePill),
                ),
            ],
          )
        : ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: OpenfinSpacing.minimumTouchTarget,
              minHeight: OpenfinSpacing.minimumTouchTarget,
            ),
            child: GlassSurfaceWidget(
              level: GlassSurfaceLevel.subtle,
              enableBlur: false,
              borderRadius: OpenfinRadius.pill,
              borderColorOverride: resolvedBorderColor,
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
                    color: resolvedIconColor,
                  ),
                  if (label != null && label!.trim().isNotEmpty) ...<Widget>[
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
                    badgePill,
                  ],
                ],
              ),
            ),
          );

    return Semantics(
      button: true,
      enabled: isInteractive,
      selected: isActive,
      label: effectiveTooltip,
      child: Tooltip(
        message: effectiveTooltip,
        child: Opacity(
          opacity: isInteractive ? 1.0 : _disabledOpacity,
          child: GlassFocusFrameWidget(
            shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: OpenfinRadius.pill,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                focusNode: focusNode,
                autofocus: autofocus,
                borderRadius: OpenfinRadius.pill,
                customBorder: isCircular ? const CircleBorder() : null,
                onTap: isInteractive ? onPressed : null,
                child: buttonSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
