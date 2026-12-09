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
    super.key,
  });

  /// Ordered options rendered inside the Glass pill track.
  final List<GlassSegmentedOption<T>> options;

  /// Currently selected option value.
  final T selectedValue;

  /// Callback invoked when the user taps an option.
  final ValueChanged<T> onValueChanged;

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

    return GlassSurfaceWidget(
      level: GlassSurfaceLevel.subtle,
      enableBlur: false,
      borderRadius: OpenfinRadius.medium,
      padding: const EdgeInsets.all(OpenfinSpacing.extraExtraSmall),
      child: Row(
        children: <Widget>[
          for (final GlassSegmentedOption<T> option in options)
            Expanded(
              child: _buildSegmentItem(
                option: option,
                isSelected: option.value == selectedValue,
                colorScheme: colorScheme,
                textTheme: textTheme,
                activeForegroundColor: activeForegroundColor,
                transitionDuration: transitionDuration,
              ),
            ),
        ],
      ),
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
    final Color itemForegroundColor = isSelected
        ? activeForegroundColor
        : colorScheme.onSurface;

    return Semantics(
      button: true,
      selected: isSelected,
      label: option.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: OpenfinRadius.small,
          onTap: () => onValueChanged(option.value),
          child: AnimatedContainer(
            duration: transitionDuration,
            curve: OpenfinMotion.standardCurve,
            constraints: const BoxConstraints(
              minHeight: OpenfinSpacing.minimumTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: OpenfinSpacing.extraSmall,
              vertical: OpenfinSpacing.extraSmall,
            ),
            decoration: BoxDecoration(
              color: isSelected ? colorScheme.primary : Colors.transparent,
              borderRadius: OpenfinRadius.small,
            ),
            child: Row(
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
                Flexible(
                  child: Text(
                    option.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      color: itemForegroundColor,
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
