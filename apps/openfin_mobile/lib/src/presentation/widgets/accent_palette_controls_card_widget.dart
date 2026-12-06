import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../l10n/accent_preset_label_resolver.dart';
import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../theme/openfin_mobile_spacing.dart';
import 'accent_role_swatch_picker_widget.dart';

/// Card assembling Openfin's curated 3-role accent presets, individual
/// **Primary / Secondary / Tertiary** swatch pickers, and the
/// **Reset to default** action button.
final class AccentPaletteControlsCardWidget extends StatelessWidget {
  /// Creates an [AccentPaletteControlsCardWidget].
  const AccentPaletteControlsCardWidget({
    required this.activePalette,
    required this.onPresetSelected,
    required this.onRoleColorSelected,
    required this.onResetToDefault,
    super.key,
  });

  /// Currently active 3-role accent palette.
  final OpenfinAccentPalette activePalette;

  /// Callback invoked when the user taps a curated [OpenfinAccentPalettePreset].
  final ValueChanged<OpenfinAccentPalettePreset> onPresetSelected;

  /// Callback invoked when the user picks a swatch for a specific role.
  final void Function(OpenfinAccentRole role, int colorValue)
  onRoleColorSelected;

  /// Callback invoked when the user selects **Reset to default**.
  final VoidCallback onResetToDefault;

  @override
  Widget build(BuildContext context) {
    final ThemeData themeData = Theme.of(context);
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final bool isDefaultPalette =
        activePalette == OpenfinAccentPalette.defaultPalette;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(OpenfinMobileSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              localizations.accentPaletteSectionTitle,
              style: themeData.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: OpenfinMobileSpacing.medium),
            Text(
              localizations.accentPalettePresetsLabel,
              style: themeData.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: OpenfinMobileSpacing.small),
            Wrap(
              spacing: OpenfinMobileSpacing.small,
              runSpacing: OpenfinMobileSpacing.small,
              children: OpenfinAccentPalettePresets.presets.map((preset) {
                final bool isSelectedPreset = activePalette == preset.palette;
                final String presetLabel =
                    AccentPresetLabelResolver.resolvePresetName(
                      localizations: localizations,
                      preset: preset,
                    );

                return ChoiceChip(
                  key: ValueKey<String>('accent_preset_${preset.presetId}'),
                  label: Text(presetLabel),
                  selected: isSelectedPreset,
                  onSelected: (_) => onPresetSelected(preset),
                );
              }).toList(),
            ),
            const SizedBox(height: OpenfinMobileSpacing.large),
            AccentRoleSwatchPickerWidget(
              role: OpenfinAccentRole.primary,
              selectedColorValue: activePalette.primaryColorValue,
              availableSwatches: OpenfinAccentPalettePresets.swatches,
              onColorSelected: (int colorValue) =>
                  onRoleColorSelected(OpenfinAccentRole.primary, colorValue),
            ),
            const SizedBox(height: OpenfinMobileSpacing.regular),
            AccentRoleSwatchPickerWidget(
              role: OpenfinAccentRole.secondary,
              selectedColorValue: activePalette.secondaryColorValue,
              availableSwatches: OpenfinAccentPalettePresets.swatches,
              onColorSelected: (int colorValue) =>
                  onRoleColorSelected(OpenfinAccentRole.secondary, colorValue),
            ),
            const SizedBox(height: OpenfinMobileSpacing.regular),
            AccentRoleSwatchPickerWidget(
              role: OpenfinAccentRole.tertiary,
              selectedColorValue: activePalette.tertiaryColorValue,
              availableSwatches: OpenfinAccentPalettePresets.swatches,
              onColorSelected: (int colorValue) =>
                  onRoleColorSelected(OpenfinAccentRole.tertiary, colorValue),
            ),
            const SizedBox(height: OpenfinMobileSpacing.large),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey<String>('reset_accent_palette_button'),
                onPressed: isDefaultPalette ? null : onResetToDefault,
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text(localizations.accentPaletteResetButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
