import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_motion.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';
import 'glass_segmented_item_widget.dart';
import 'glass_segmented_option.dart';

/// Accessible (`>= 48dp` height), zero-blur Glass pill segmented selector used
/// for Theme Mode (`System` / `Light` / `Dark`), compact filter toggles, and
/// dock-style tab switchers.
final class GlassSegmentedControlWidget<T> extends StatelessWidget {
  /// Creates a [GlassSegmentedControlWidget].
  const GlassSegmentedControlWidget({
    required this.options,
    required this.selectedValue,
    required this.onValueChanged,
    this.isPill = false,
    this.expandItems = true,
    this.showLabelOnlyWhenSelected = false,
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

  /// When `true`, mirrors `FloatingGlassDockWidget` by rendering inactive
  /// options with an icon as icon-only pills (with localized tooltips and
  /// semantics) and smoothly expanding the text label beside the icon only for
  /// the active option.
  ///
  /// Respects OS reduced-motion preferences by substituting
  /// [OpenfinMotion.instant]. Options without an icon always keep their label
  /// visible.
  final bool showLabelOnlyWhenSelected;

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) {
      return const SizedBox.shrink();
    }

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Duration transitionDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : (showLabelOnlyWhenSelected
              ? OpenfinMotion.dockTransition
              : OpenfinMotion.standard);
    final Curve transitionCurve = showLabelOnlyWhenSelected
        ? OpenfinMotion.dockExpandCurve
        : OpenfinMotion.standardCurve;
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
              child: GlassSegmentedItemWidget<T>(
                option: option,
                isSelected: option.value == selectedValue,
                isPill: isPill,
                expandItems: expandItems,
                showLabelOnlyWhenSelected: showLabelOnlyWhenSelected,
                activeForegroundColor: activeForegroundColor,
                transitionDuration: transitionDuration,
                transitionCurve: transitionCurve,
                onSelected: onValueChanged,
              ),
            )
          else
            GlassSegmentedItemWidget<T>(
              option: option,
              isSelected: option.value == selectedValue,
              isPill: isPill,
              expandItems: expandItems,
              showLabelOnlyWhenSelected: showLabelOnlyWhenSelected,
              activeForegroundColor: activeForegroundColor,
              transitionDuration: transitionDuration,
              transitionCurve: transitionCurve,
              onSelected: onValueChanged,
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
}
