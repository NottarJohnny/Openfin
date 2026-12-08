import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import 'accent_swatch_button_widget.dart';

/// Swatch picker row for customizing an individual semantic accent role
/// (**Primary**, **Secondary**, or **Tertiary**) alongside its live hex badge.
final class AccentRoleSwatchPickerWidget extends StatelessWidget {
  /// Creates an [AccentRoleSwatchPickerWidget].
  const AccentRoleSwatchPickerWidget({
    required this.roleLabel,
    required this.selectedColorValue,
    required this.swatchColorValues,
    required this.onSwatchSelected,
    super.key,
  });

  /// Localized semantic role heading (`Primary`, `Secondary`, or `Tertiary`).
  final String roleLabel;

  /// Active opaque 32-bit ARGB color integer for this role.
  final int selectedColorValue;

  /// Ordered curated ARGB swatches available for selection.
  final List<int> swatchColorValues;

  /// Callback invoked when the user taps a swatch.
  final ValueChanged<int> onSwatchSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String selectedHexCode = OpenfinColorValidator.formatHexRgb(
      selectedColorValue,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                roleLabel,
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            GlassStatusBadgeWidget(label: selectedHexCode),
          ],
        ),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        Wrap(
          spacing: OpenfinSpacing.extraExtraSmall,
          runSpacing: OpenfinSpacing.extraExtraSmall,
          children: <Widget>[
            for (final int swatchColorValue in swatchColorValues)
              AccentSwatchButtonWidget(
                roleLabel: roleLabel,
                swatchColorValue: swatchColorValue,
                isSelected: swatchColorValue == selectedColorValue,
                onSelected: onSwatchSelected,
              ),
          ],
        ),
      ],
    );
  }
}
