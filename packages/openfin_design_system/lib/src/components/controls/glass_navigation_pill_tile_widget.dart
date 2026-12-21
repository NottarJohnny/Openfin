import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_motion.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../focus/glass_focus_frame_widget.dart';

/// Zero-blur capsule-pill navigation item (`>= 48dp` height) for Master
/// navigation lists such as Settings categories.
///
/// Renders a single-line icon + label inside a full-pill (`OpenfinRadius.pill`)
/// highlight matching `FloatingGlassDockWidget` and `GlassSegmentedControlWidget`
/// without subtitles, trailing chevrons, or `BackdropFilter` GPU cost.
final class GlassNavigationPillTileWidget extends StatelessWidget {
  /// Creates a [GlassNavigationPillTileWidget].
  const GlassNavigationPillTileWidget({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.selectedIcon,
    super.key,
  });

  /// Primary localized single-line label of the navigation destination.
  final String label;

  /// Leading icon displayed when [isSelected] is `false` (and as fallback when
  /// [selectedIcon] is omitted).
  final IconData icon;

  /// Optional filled/active leading icon displayed when [isSelected] is `true`.
  final IconData? selectedIcon;

  /// Whether this navigation pill is currently selected.
  final bool isSelected;

  /// Callback invoked when the user taps the navigation pill.
  final VoidCallback onTap;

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

    final Color activeForegroundColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(
          colorScheme.primary,
        );
    final Color inactiveForegroundColor = isReducedTransparencyActive
        ? colorScheme.onSurface
        : colorScheme.onSurfaceVariant;
    final Color effectiveForegroundColor = isSelected
        ? activeForegroundColor
        : inactiveForegroundColor;
    final Color effectiveBackgroundColor = isSelected
        ? colorScheme.primary
        : (isReducedTransparencyActive
              ? glassTheme.subtleSurface.resolveFillColor(
                  isReducedTransparencyActive: true,
                )
              : Colors.transparent);
    final Color effectiveBorderColor = isSelected
        ? Colors.transparent
        : (isReducedTransparencyActive
              ? glassTheme.subtleSurface.resolveBorderColor(
                  isReducedTransparencyActive: true,
                )
              : Colors.transparent);
    final IconData effectiveIcon = isSelected ? (selectedIcon ?? icon) : icon;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: GlassFocusFrameWidget(
        borderRadius: OpenfinRadius.pill,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: OpenfinRadius.pill,
            onTap: onTap,
            child: AnimatedContainer(
              duration: transitionDuration,
              curve: OpenfinMotion.standardCurve,
              constraints: const BoxConstraints(
                minHeight: OpenfinSpacing.minimumTouchTarget,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: OpenfinSpacing.medium,
                vertical: OpenfinSpacing.small,
              ),
              decoration: BoxDecoration(
                color: effectiveBackgroundColor,
                borderRadius: OpenfinRadius.pill,
                border: Border.all(color: effectiveBorderColor),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    effectiveIcon,
                    size: OpenfinSpacing.standardIconSize,
                    color: effectiveForegroundColor,
                  ),
                  const SizedBox(width: OpenfinSpacing.small),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                      style: textTheme.labelLarge?.copyWith(
                        color: effectiveForegroundColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
