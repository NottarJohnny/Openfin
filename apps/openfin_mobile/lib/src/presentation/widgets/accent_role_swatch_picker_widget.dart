import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../l10n/accent_preset_label_resolver.dart';
import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../theme/openfin_mobile_radius.dart';
import '../../theme/openfin_mobile_spacing.dart';
import '../../theme/openfin_mobile_theme_builder.dart';

/// Accessible 48dp swatch picker allowing live customization of a single
/// [OpenfinAccentRole] (**Primary**, **Secondary**, or **Tertiary**).
final class AccentRoleSwatchPickerWidget extends StatelessWidget {
  /// Creates an [AccentRoleSwatchPickerWidget].
  const AccentRoleSwatchPickerWidget({
    required this.role,
    required this.selectedColorValue,
    required this.availableSwatches,
    required this.onColorSelected,
    super.key,
  });

  /// Semantic accent role controlled by this picker.
  final OpenfinAccentRole role;

  /// Currently selected 32-bit opaque ARGB color integer for [role].
  final int selectedColorValue;

  /// Curated list of opaque ARGB swatch integers presented to the user.
  final List<int> availableSwatches;

  /// Callback invoked with the tapped opaque ARGB color integer.
  final ValueChanged<int> onColorSelected;

  @override
  Widget build(BuildContext context) {
    final ThemeData themeData = Theme.of(context);
    final ColorScheme colorScheme = themeData.colorScheme;
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final String roleLabel = AccentPresetLabelResolver.resolveRoleLabel(
      localizations: localizations,
      role: role,
    );
    final String activeHexCode = OpenfinColorValidator.formatHexRgb(
      selectedColorValue,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(
              child: Text(
                roleLabel,
                style: themeData.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: OpenfinMobileSpacing.small),
            Text(
              activeHexCode,
              style: themeData.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: OpenfinMobileSpacing.small),
        Wrap(
          spacing: OpenfinMobileSpacing.extraSmall,
          runSpacing: OpenfinMobileSpacing.extraSmall,
          children: availableSwatches.map((int swatchColorValue) {
            final bool isSelected = swatchColorValue == selectedColorValue;
            final Color swatchColor = Color(swatchColorValue);
            final Color indicatorColor =
                OpenfinMobileThemeBuilder.selectAccessibleForegroundColor(
                  swatchColor,
                );
            final String swatchHexCode = OpenfinColorValidator.formatHexRgb(
              swatchColorValue,
            );

            return Semantics(
              button: true,
              selected: isSelected,
              label: localizations.accentSwatchSemantics(
                roleLabel,
                swatchHexCode,
              ),
              child: Tooltip(
                message: localizations.accentSwatchSemantics(
                  roleLabel,
                  swatchHexCode,
                ),
                child: InkWell(
                  key: ValueKey<String>(
                    'accent_swatch_${role.name}_$swatchHexCode',
                  ),
                  customBorder: const CircleBorder(),
                  onTap: () => onColorSelected(swatchColorValue),
                  child: SizedBox(
                    width: OpenfinMobileSpacing.minimumTouchTarget,
                    height: OpenfinMobileSpacing.minimumTouchTarget,
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: swatchColor,
                          borderRadius: OpenfinMobileRadius.pill,
                          border: Border.all(
                            color: isSelected
                                ? colorScheme.onSurface
                                : colorScheme.outlineVariant,
                            width: isSelected
                                ? OpenfinMobileSpacing.activeBorderWidth
                                : OpenfinMobileSpacing.hairlineBorderWidth,
                          ),
                        ),
                        child: SizedBox(
                          width: OpenfinMobileSpacing.colorSwatchDiameter,
                          height: OpenfinMobileSpacing.colorSwatchDiameter,
                          child: isSelected
                              ? Icon(
                                  Icons.check_rounded,
                                  size: OpenfinMobileSpacing.compactIconSize,
                                  color: indicatorColor,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
