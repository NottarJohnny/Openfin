import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';

/// Accessible (`48dp x 48dp`) circular accent color swatch button displaying a
/// WCAG-contrasting checkmark when selected.
final class AccentSwatchButtonWidget extends StatelessWidget {
  /// Creates an [AccentSwatchButtonWidget].
  const AccentSwatchButtonWidget({
    required this.roleLabel,
    required this.swatchColorValue,
    required this.isSelected,
    required this.onSelected,
    super.key,
  });

  /// Single-occurrence circular visual diameter nested inside the 48dp hit box.
  static const double _swatchVisualDiameter = 34.0;

  /// Subtle rim opacity framing unselected circular swatches against Glass
  /// backgrounds.
  static const double _unselectedSwatchBorderAlpha = 0.45;

  /// Localized semantic role heading (`Primary`, `Secondary`, or `Tertiary`).
  final String roleLabel;

  /// Opaque 32-bit ARGB color integer represented by this swatch.
  final int swatchColorValue;

  /// Whether this swatch is currently active for its accent role.
  final bool isSelected;

  /// Callback invoked when the user taps this swatch.
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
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
            onTap: () => onSelected(swatchColorValue),
            child: SizedBox(
              width: OpenfinSpacing.minimumTouchTarget,
              height: OpenfinSpacing.minimumTouchTarget,
              child: Center(
                child: DecoratedBox(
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
                  child: SizedBox(
                    width: _swatchVisualDiameter,
                    height: _swatchVisualDiameter,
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
      ),
    );
  }
}
