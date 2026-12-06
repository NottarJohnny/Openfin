import 'package:material_ui/material_ui.dart';
import 'package:playfin_core/playfin_core.dart';

import '../../l10n/accent_preset_label_resolver.dart';
import '../../l10n/generated/playfin_mobile_localizations.dart';
import '../../theme/playfin_mobile_radius.dart';
import '../../theme/playfin_mobile_spacing.dart';
import '../../theme/playfin_mobile_theme_builder.dart';

/// Accessible 48dp swatch picker allowing live customization of a single
/// [PlayfinAccentRole] (**Primary**, **Secondary**, or **Tertiary**).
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
  final PlayfinAccentRole role;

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
    final PlayfinMobileLocalizations localizations =
        PlayfinMobileLocalizations.of(context);
    final String roleLabel = AccentPresetLabelResolver.resolveRoleLabel(
      localizations: localizations,
      role: role,
    );
    final String activeHexCode = PlayfinColorValidator.formatHexRgb(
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
            const SizedBox(width: PlayfinMobileSpacing.small),
            Text(
              activeHexCode,
              style: themeData.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: PlayfinMobileSpacing.small),
        Wrap(
          spacing: PlayfinMobileSpacing.extraSmall,
          runSpacing: PlayfinMobileSpacing.extraSmall,
          children: availableSwatches.map((int swatchColorValue) {
            final bool isSelected = swatchColorValue == selectedColorValue;
            final Color swatchColor = Color(swatchColorValue);
            final Color indicatorColor =
                PlayfinMobileThemeBuilder.selectAccessibleForegroundColor(
                  swatchColor,
                );
            final String swatchHexCode = PlayfinColorValidator.formatHexRgb(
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
                    width: PlayfinMobileSpacing.minimumTouchTarget,
                    height: PlayfinMobileSpacing.minimumTouchTarget,
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: swatchColor,
                          borderRadius: PlayfinMobileRadius.pill,
                          border: Border.all(
                            color: isSelected
                                ? colorScheme.onSurface
                                : colorScheme.outlineVariant,
                            width: isSelected
                                ? PlayfinMobileSpacing.activeBorderWidth
                                : PlayfinMobileSpacing.hairlineBorderWidth,
                          ),
                        ),
                        child: SizedBox(
                          width: PlayfinMobileSpacing.colorSwatchDiameter,
                          height: PlayfinMobileSpacing.colorSwatchDiameter,
                          child: isSelected
                              ? Icon(
                                  Icons.check_rounded,
                                  size: PlayfinMobileSpacing.compactIconSize,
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
