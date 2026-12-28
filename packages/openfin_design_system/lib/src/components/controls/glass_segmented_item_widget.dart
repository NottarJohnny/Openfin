import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../focus/glass_focus_frame_widget.dart';
import 'glass_segmented_option.dart';

/// Individual interactive segment rendered inside
/// `GlassSegmentedControlWidget<T>`.
///
/// Extracted into its own widget class to keep segment rebuilds focused and
/// support optional dock-style active-only label expansion (`FloatingGlassDock`
/// parity) without private widget-building helper methods.
final class GlassSegmentedItemWidget<T> extends StatelessWidget {
  /// Creates a [GlassSegmentedItemWidget].
  const GlassSegmentedItemWidget({
    required this.option,
    required this.isSelected,
    required this.isPill,
    required this.expandItems,
    required this.showLabelOnlyWhenSelected,
    required this.activeForegroundColor,
    required this.transitionDuration,
    required this.transitionCurve,
    required this.onSelected,
    super.key,
  });

  /// Maximum width allowed for an active expanded label when
  /// [showLabelOnlyWhenSelected] is enabled, mirroring
  /// `FloatingGlassDockWidget` to prevent overflow on narrow screens.
  static const double _maxActiveLabelWidth = 112.0;

  /// Option descriptor rendered by this segment.
  final GlassSegmentedOption<T> option;

  /// Whether this segment is currently active.
  final bool isSelected;

  /// Whether full capsule pill geometry is used instead of standard rounded
  /// rectangles.
  final bool isPill;

  /// Whether segments stretch evenly across the parent row width.
  final bool expandItems;

  /// Whether inactive segments with an icon collapse to icon-only pills and
  /// expand their text label smoothly only when active.
  final bool showLabelOnlyWhenSelected;

  /// WCAG-accessible foreground color used when [isSelected] is `true`.
  final Color activeForegroundColor;

  /// Animation duration for pill highlight and label expansion transitions.
  final Duration transitionDuration;

  /// Animation curve for pill highlight and label expansion transitions.
  final Curve transitionCurve;

  /// Callback invoked with [GlassSegmentedOption.value] when tapped.
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    // Only collapse inactive labels when an icon exists so a text-only option
    // can never render as an empty invisible button.
    final bool isIconOnlyCapable =
        showLabelOnlyWhenSelected && option.icon != null;
    final IconData? effectiveIcon = isSelected
        ? (option.selectedIcon ?? option.icon)
        : option.icon;
    final double iconSize = isIconOnlyCapable
        ? OpenfinSpacing.standardIconSize
        : OpenfinSpacing.compactIconSize;

    final Color inactiveForegroundColor = isPill
        ? colorScheme.onSurfaceVariant
        : colorScheme.onSurface;
    final Color itemForegroundColor = isSelected
        ? activeForegroundColor
        : inactiveForegroundColor;
    final BorderRadius itemBorderRadius = isPill
        ? OpenfinRadius.pill
        : OpenfinRadius.small;
    final EdgeInsetsGeometry itemPadding = isPill
        ? EdgeInsets.symmetric(
            horizontal: isIconOnlyCapable && !isSelected
                ? OpenfinSpacing.floatingDockInactiveItemHorizontalPadding
                : OpenfinSpacing.floatingDockActiveItemHorizontalPadding,
            vertical: OpenfinSpacing.extraSmall,
          )
        : const EdgeInsets.symmetric(
            horizontal: OpenfinSpacing.extraSmall,
            vertical: OpenfinSpacing.extraSmall,
          );

    final Widget labelWidget = Text(
      option.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      style: textTheme.labelLarge?.copyWith(color: itemForegroundColor),
    );

    final Widget animatedActiveLabel = AnimatedSize(
      duration: transitionDuration,
      curve: transitionCurve,
      alignment: Alignment.centerLeft,
      child: isSelected
          ? Padding(
              padding: const EdgeInsets.only(
                left: OpenfinSpacing.floatingDockIconLabelGap,
              ),
              // When the active segment is Expanded inside a full-width track,
              // omit the 112dp dock cap so Flexible bounds the label naturally
              // across the full remaining width without truncating long French
              // tab names.
              child: expandItems
                  ? labelWidget
                  : ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _maxActiveLabelWidth,
                      ),
                      child: labelWidget,
                    ),
            )
          : const SizedBox.shrink(),
    );

    final Widget interactiveSurface = GlassFocusFrameWidget(
      borderRadius: itemBorderRadius,
      child: Material(
        key: option.itemKey,
        color: Colors.transparent,
        child: InkWell(
          borderRadius: itemBorderRadius,
          onTap: () => onSelected(option.value),
          child: AnimatedContainer(
            duration: transitionDuration,
            curve: transitionCurve,
            constraints: BoxConstraints(
              minWidth: isIconOnlyCapable
                  ? OpenfinSpacing.minimumTouchTarget
                  : 0,
              minHeight: OpenfinSpacing.minimumTouchTarget,
            ),
            padding: itemPadding,
            decoration: BoxDecoration(
              color: isSelected ? colorScheme.primary : Colors.transparent,
              borderRadius: itemBorderRadius,
            ),
            child: Row(
              mainAxisSize: expandItems ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (isIconOnlyCapable) ...<Widget>[
                  Icon(
                    effectiveIcon,
                    size: iconSize,
                    color: itemForegroundColor,
                  ),
                  if (expandItems)
                    Flexible(child: animatedActiveLabel)
                  else
                    animatedActiveLabel,
                ] else ...<Widget>[
                  if (effectiveIcon != null) ...<Widget>[
                    Icon(
                      effectiveIcon,
                      size: iconSize,
                      color: itemForegroundColor,
                    ),
                    const SizedBox(width: OpenfinSpacing.extraExtraSmall),
                  ],
                  if (expandItems)
                    Flexible(child: labelWidget)
                  else
                    labelWidget,
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: isSelected,
      label: option.label,
      child: isIconOnlyCapable
          ? Tooltip(message: option.label, child: interactiveSurface)
          : interactiveSurface,
    );
  }
}
