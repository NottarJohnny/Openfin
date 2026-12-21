import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';

/// Reusable, **zero-blur** compact Glass search field featuring a leading
/// search icon and an accessible `>= 48dp` one-tap Clear button whenever text
/// is present.
final class GlassSearchFieldWidget extends StatelessWidget {
  /// Creates a [GlassSearchFieldWidget].
  const GlassSearchFieldWidget({
    required this.controller,
    required this.hintText,
    required this.clearTooltip,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.enabled = true,
    super.key,
  });

  /// Focused border width highlighting active search input.
  static const double _focusedBorderWidth = 1.5;

  /// Text controller managing the current search query.
  final TextEditingController controller;

  /// Optional focus node allowing parent widgets to focus or dismiss the input.
  final FocusNode? focusNode;

  /// Localized placeholder text displayed when the input is empty.
  final String hintText;

  /// Localized tooltip and semantic label for the one-tap Clear button.
  final String clearTooltip;

  /// Callback invoked whenever the user edits the query.
  final ValueChanged<String>? onChanged;

  /// Callback invoked when the user submits from the keyboard.
  final ValueChanged<String>? onSubmitted;

  /// Callback invoked when the user taps the one-tap Clear button.
  final VoidCallback? onClear;

  /// Enables or disables search text editing.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;

    final Color fillColor = glassTheme.subtleSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color borderColor = glassTheme.subtleSurface.resolveBorderColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );

    final double effectiveFocusedBorderWidth = context.isTvFormFactor
        ? OpenfinSpacing.focusRingWidth
        : _focusedBorderWidth;
    final OutlineInputBorder defaultBorder = OutlineInputBorder(
      borderRadius: OpenfinRadius.pill,
      borderSide: BorderSide(color: borderColor),
    );
    final OutlineInputBorder focusedBorder = OutlineInputBorder(
      borderRadius: OpenfinRadius.pill,
      borderSide: BorderSide(
        color: colorScheme.primary,
        width: effectiveFocusedBorderWidth,
      ),
    );

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder:
          (
            BuildContext fieldContext,
            TextEditingValue value,
            Widget? staticChild,
          ) {
            final bool hasText = value.text.isNotEmpty;
            return TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: enabled,
              textInputAction: TextInputAction.search,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: fillColor,
                hintText: hintText,
                hintStyle: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: OpenfinSpacing.medium,
                  vertical: OpenfinSpacing.small,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: OpenfinSpacing.standardIconSize,
                  color: colorScheme.onSurfaceVariant,
                ),
                suffixIcon: hasText
                    ? IconButton(
                        constraints: const BoxConstraints(
                          minWidth: OpenfinSpacing.minimumTouchTarget,
                          minHeight: OpenfinSpacing.minimumTouchTarget,
                        ),
                        tooltip: clearTooltip,
                        onPressed: enabled
                            ? () {
                                controller.clear();
                                onClear?.call();
                              }
                            : null,
                        icon: Icon(
                          Icons.close_rounded,
                          size: OpenfinSpacing.standardIconSize,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      )
                    : null,
                border: defaultBorder,
                enabledBorder: defaultBorder,
                disabledBorder: defaultBorder,
                focusedBorder: focusedBorder,
              ),
            );
          },
    );
  }
}
