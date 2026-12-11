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
    this.autoCollapseInactiveLabels = false,
    super.key,
  });

  /// Safety buffer (`4dp`) added to measured label widths during responsive
  /// fit checks so sub-pixel font rounding never triggers premature ellipsis.
  static const double _labelFitSafetyMargin = 4.0;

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

  /// When `true` alongside [expandItems], measures every option's localized
  /// label against the actual inner track width via `LayoutBuilder`.
  ///
  /// If all labels fit inside equal-width slots (`>= 48dp` each), all labels
  /// stay visible simultaneously; if any label would truncate and at least one
  /// option has an icon, inactive icon-bearing options automatically collapse
  /// to icon-only pills while the selected option expands to fill the
  /// remaining width.
  final bool autoCollapseInactiveLabels;

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) {
      return const SizedBox.shrink();
    }

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isReducedMotionActive = context.isReducedMotionActive;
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

    final Duration staticTransitionDuration = isReducedMotionActive
        ? OpenfinMotion.instant
        : (showLabelOnlyWhenSelected
              ? OpenfinMotion.dockTransition
              : OpenfinMotion.standard);
    final Curve staticTransitionCurve = showLabelOnlyWhenSelected
        ? OpenfinMotion.dockExpandCurve
        : OpenfinMotion.standardCurve;
    final Widget staticSegmentsRow = Row(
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
                transitionDuration: staticTransitionDuration,
                transitionCurve: staticTransitionCurve,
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
              transitionDuration: staticTransitionDuration,
              transitionCurve: staticTransitionCurve,
              onSelected: onValueChanged,
            ),
      ],
    );

    return GlassSurfaceWidget(
      level: GlassSurfaceLevel.subtle,
      enableBlur: false,
      borderRadius: outerBorderRadius,
      padding: outerPadding,
      child: expandItems && autoCollapseInactiveLabels
          ? LayoutBuilder(
              builder:
                  (BuildContext layoutContext, BoxConstraints constraints) {
                    final bool hasAnyIcon = options.any(
                      (GlassSegmentedOption<T> option) => option.icon != null,
                    );
                    final bool allLabelsFit = _doAllOptionLabelsFit(
                      layoutContext: layoutContext,
                      maxWidth: constraints.maxWidth,
                      labelStyle: textTheme.labelLarge,
                    );
                    final bool effectiveShowLabelOnlyWhenSelected =
                        showLabelOnlyWhenSelected ||
                        (!allLabelsFit && hasAnyIcon);
                    // Only give inactive icon-only items intrinsic width when
                    // the total width can guarantee >= 48dp per option; on
                    // extreme narrow viewports fall back to equal Expanded
                    // segments so Flutter never throws a RenderFlex overflow.
                    final bool useExpandedActiveWithIntrinsicInactive =
                        effectiveShowLabelOnlyWhenSelected &&
                        constraints.maxWidth.isFinite &&
                        constraints.maxWidth >=
                            options.length * OpenfinSpacing.minimumTouchTarget;
                    final Duration transitionDuration = isReducedMotionActive
                        ? OpenfinMotion.instant
                        : (effectiveShowLabelOnlyWhenSelected
                              ? OpenfinMotion.dockTransition
                              : OpenfinMotion.standard);
                    final Curve transitionCurve =
                        effectiveShowLabelOnlyWhenSelected
                        ? OpenfinMotion.dockExpandCurve
                        : OpenfinMotion.standardCurve;

                    return Row(
                      children: <Widget>[
                        for (final GlassSegmentedOption<T> option in options)
                          if (!useExpandedActiveWithIntrinsicInactive ||
                              option.value == selectedValue ||
                              option.icon == null)
                            Expanded(
                              child: GlassSegmentedItemWidget<T>(
                                option: option,
                                isSelected: option.value == selectedValue,
                                isPill: isPill,
                                expandItems: true,
                                showLabelOnlyWhenSelected:
                                    effectiveShowLabelOnlyWhenSelected,
                                activeForegroundColor: activeForegroundColor,
                                transitionDuration: transitionDuration,
                                transitionCurve: transitionCurve,
                                onSelected: onValueChanged,
                              ),
                            )
                          else
                            GlassSegmentedItemWidget<T>(
                              option: option,
                              isSelected: false,
                              isPill: isPill,
                              expandItems: false,
                              showLabelOnlyWhenSelected:
                                  effectiveShowLabelOnlyWhenSelected,
                              activeForegroundColor: activeForegroundColor,
                              transitionDuration: transitionDuration,
                              transitionCurve: transitionCurve,
                              onSelected: onValueChanged,
                            ),
                      ],
                    );
                  },
            )
          : (expandItems
                ? staticSegmentsRow
                : FittedBox(fit: BoxFit.scaleDown, child: staticSegmentsRow)),
    );
  }

  /// Measures every option's rendered single-line width using [TextPainter] to
  /// verify whether all labels fit cleanly inside equal-width slots at
  /// [maxWidth] without ellipsis truncation.
  bool _doAllOptionLabelsFit({
    required BuildContext layoutContext,
    required double maxWidth,
    required TextStyle? labelStyle,
  }) {
    if (!maxWidth.isFinite) {
      return false;
    }

    final double slotWidth = maxWidth / options.length;
    if (slotWidth < OpenfinSpacing.minimumTouchTarget) {
      return false;
    }

    final TextDirection textDirection = Directionality.of(layoutContext);
    final TextScaler textScaler = MediaQuery.textScalerOf(layoutContext);
    final double horizontalPadding = isPill
        ? OpenfinSpacing.floatingDockActiveItemHorizontalPadding * 2
        : OpenfinSpacing.extraSmall * 2;

    for (final GlassSegmentedOption<T> option in options) {
      final TextPainter labelPainter = TextPainter(
        text: TextSpan(text: option.label, style: labelStyle),
        maxLines: 1,
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout();
      final double labelWidth = labelPainter.width;
      labelPainter.dispose();

      final double iconAllowance = option.icon != null
          ? OpenfinSpacing.compactIconSize + OpenfinSpacing.extraExtraSmall
          : 0.0;
      final double requiredWidth =
          horizontalPadding +
          iconAllowance +
          labelWidth +
          _labelFitSafetyMargin;

      if (requiredWidth > slotWidth) {
        return false;
      }
    }

    return true;
  }
}
