import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_motion.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';
import 'glass_segmented_option.dart';

/// Accessible (`>= 48dp` height), zero-blur Glass pill segmented selector used
/// for Theme Mode (`System` / `Light` / `Dark`) and compact filter toggles.
final class GlassSegmentedControlWidget<T> extends StatelessWidget {
  /// Creates a [GlassSegmentedControlWidget].
  const GlassSegmentedControlWidget({
    required this.options,
    required this.selectedValue,
    required this.onValueChanged,
    this.isPill = false,
    this.expandItems = true,
    super.key,
  });

  /// Ordered options rendered inside the Glass pill track.
  final List<GlassSegmentedOption<T>> options;

  /// Currently selected option value.
  final T selectedValue;

  /// Callback invoked when the user taps an option.
  final ValueChanged<T> onValueChanged;

  /// Whether the outer track and active option use full capsule pill geometry
  /// matching `FloatingGlassDockWidget`.
  final bool isPill;

  /// Whether options stretch evenly across the full available width (`true`) or
  /// size intrinsically inside a compact scaled pill (`false`).
  final bool expandItems;

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) {
      return const SizedBox.shrink();
    }

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Duration transitionDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.standard;
    final Color activeForegroundColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(
          colorScheme.primary,
        );
    final BorderRadius outerBorderRadius = isPill
        ? OpenfinRadius.dock
        : OpenfinRadius.medium;
    final EdgeInsetsGeometry outerPadding = isPill
        ? const EdgeInsets.symmetric(
            horizontal: OpenfinSpacing.floatingDockHorizontalPadding,
            vertical: OpenfinSpacing.floatingDockVerticalPadding,
          )
        : const EdgeInsets.all(OpenfinSpacing.extraExtraSmall);

    final Widget segmentsRow = Row(
      mainAxisSize: expandItems ? MainAxisSize.max : MainAxisSize.min,
      children: <Widget>[
        for (final GlassSegmentedOption<T> option in options)
          if (expandItems)
            Expanded(
              child: _buildSegmentItem(
                option: option,
                isSelected: option.value == selectedValue,
                colorScheme: colorScheme,
                textTheme: textTheme,
                activeForegroundColor: activeForegroundColor,
                transitionDuration: transitionDuration,
              ),
            )
          else
            _buildSegmentItem(
              option: option,
              isSelected: option.value == selectedValue,
              colorScheme: colorScheme,
              textTheme: textTheme,
              activeForegroundColor: activeForegroundColor,
              transitionDuration: transitionDuration,
            ),
      ],
    );

    return GlassSurfaceWidget(
      level: GlassSurfaceLevel.subtle,
      enableBlur: false,
      borderRadius: outerBorderRadius,
      padding: outerPadding,
      child: expandItems
          ? segmentsRow
          : FittedBox(fit: BoxFit.scaleDown, child: segmentsRow),
    );
  }

  Widget _buildSegmentItem({
    required GlassSegmentedOption<T> option,
    required bool isSelected,
    required ColorScheme colorScheme,
    required TextTheme textTheme,
    required Color activeForegroundColor,
    required Duration transitionDuration,
  }) {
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
        ? const EdgeInsets.symmetric(
            horizontal: OpenfinSpacing.floatingDockActiveItemHorizontalPadding,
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

    return Semantics(
      button: true,
      selected: isSelected,
      label: option.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: itemBorderRadius,
          onTap: () => onValueChanged(option.value),
          child: AnimatedContainer(
            duration: transitionDuration,
            curve: OpenfinMotion.standardCurve,
            constraints: const BoxConstraints(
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
                if (option.icon != null) ...<Widget>[
                  Icon(
                    option.icon,
                    size: OpenfinSpacing.compactIconSize,
                    color: itemForegroundColor,
                  ),
                  const SizedBox(width: OpenfinSpacing.extraExtraSmall),
                ],
                if (expandItems) Flexible(child: labelWidget) else labelWidget,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
