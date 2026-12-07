import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';

/// Accessible (`48dp x 48dp`) circular swatch selector for customizing an
/// individual accent role (**Primary**, **Secondary**, or **Tertiary**).
final class SettingsAccentSwatchPickerWidget extends StatelessWidget {
  /// Creates a [SettingsAccentSwatchPickerWidget].
  const SettingsAccentSwatchPickerWidget({
    required this.roleLabel,
    required this.selectedColorValue,
    required this.swatchColorValues,
    required this.onSwatchSelected,
    super.key,
  });

  /// Single-occurrence circular visual diameter nested inside the 48dp hit box.
  static const double _swatchVisualDiameter = 34.0;

  /// Subtle rim opacity framing unselected circular swatches so light or dark
  /// colors remain cleanly defined against frosted backgrounds.
  static const double _unselectedSwatchBorderAlpha = 0.45;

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
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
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
              _buildSwatchButton(
                localizations: localizations,
                colorScheme: colorScheme,
                swatchColorValue: swatchColorValue,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildSwatchButton({
    required OpenfinMobileLocalizations localizations,
    required ColorScheme colorScheme,
    required int swatchColorValue,
  }) {
    final bool isSelected = swatchColorValue == selectedColorValue;
    final Color swatchColor = Color(swatchColorValue);
    final Color checkIconColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(swatchColor);
    final String hexCode = OpenfinColorValidator.formatHexRgb(swatchColorValue);

    return Semantics(
      button: true,
      selected: isSelected,
      label: localizations.accentSwatchSemantics(roleLabel, hexCode),
      child: Tooltip(
        message: hexCode,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => onSwatchSelected(swatchColorValue),
            child: SizedBox(
              width: OpenfinSpacing.minimumTouchTarget,
              height: OpenfinSpacing.minimumTouchTarget,
              child: Center(
                child: Container(
                  width: _swatchVisualDiameter,
                  height: _swatchVisualDiameter,
                  decoration: BoxDecoration(
                    color: swatchColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? colorScheme.onSurface
                          : swatchColor.withValues(
                              alpha: _unselectedSwatchBorderAlpha,
                            ),
                      width: isSelected
                          ? OpenfinSpacing.selectedBorderWidth
                          : OpenfinSpacing.glassBorderWidth,
                    ),
                  ),
                  child: isSelected
                      ? Icon(
                          Icons.check_rounded,
                          size: OpenfinSpacing.compactIconSize,
                          color: checkIconColor,
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
