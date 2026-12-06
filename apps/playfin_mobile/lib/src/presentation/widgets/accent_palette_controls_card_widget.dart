import 'package:material_ui/material_ui.dart';
import 'package:playfin_core/playfin_core.dart';

import '../../l10n/accent_preset_label_resolver.dart';
import '../../l10n/generated/playfin_mobile_localizations.dart';
import '../../theme/playfin_mobile_spacing.dart';
import 'accent_role_swatch_picker_widget.dart';

/// Card assembling Playfin's curated 3-role accent presets, individual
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
  final PlayfinAccentPalette activePalette;

  /// Callback invoked when the user taps a curated [PlayfinAccentPalettePreset].
  final ValueChanged<PlayfinAccentPalettePreset> onPresetSelected;

  /// Callback invoked when the user picks a swatch for a specific role.
  final void Function(PlayfinAccentRole role, int colorValue)
  onRoleColorSelected;

  /// Callback invoked when the user selects **Reset to default**.
  final VoidCallback onResetToDefault;

  @override
  Widget build(BuildContext context) {
    final ThemeData themeData = Theme.of(context);
    final PlayfinMobileLocalizations localizations =
        PlayfinMobileLocalizations.of(context);
    final bool isDefaultPalette =
        activePalette == PlayfinAccentPalette.defaultPalette;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(PlayfinMobileSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Flexible(
                  child: Text(
                    localizations.accentPaletteSectionTitle,
                    style: themeData.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: PlayfinMobileSpacing.medium),
            Text(
              localizations.accentPalettePresetsLabel,
              style: themeData.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: PlayfinMobileSpacing.small),
            Wrap(
              spacing: PlayfinMobileSpacing.small,
              runSpacing: PlayfinMobileSpacing.small,
              children: PlayfinAccentPalettePresets.presets.map((preset) {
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
            const SizedBox(height: PlayfinMobileSpacing.large),
            AccentRoleSwatchPickerWidget(
              role: PlayfinAccentRole.primary,
              selectedColorValue: activePalette.primaryColorValue,
              availableSwatches: PlayfinAccentPalettePresets.swatches,
              onColorSelected: (int colorValue) =>
                  onRoleColorSelected(PlayfinAccentRole.primary, colorValue),
            ),
            const SizedBox(height: PlayfinMobileSpacing.regular),
            AccentRoleSwatchPickerWidget(
              role: PlayfinAccentRole.secondary,
              selectedColorValue: activePalette.secondaryColorValue,
              availableSwatches: PlayfinAccentPalettePresets.swatches,
              onColorSelected: (int colorValue) =>
                  onRoleColorSelected(PlayfinAccentRole.secondary, colorValue),
            ),
            const SizedBox(height: PlayfinMobileSpacing.regular),
            AccentRoleSwatchPickerWidget(
              role: PlayfinAccentRole.tertiary,
              selectedColorValue: activePalette.tertiaryColorValue,
              availableSwatches: PlayfinAccentPalettePresets.swatches,
              onColorSelected: (int colorValue) =>
                  onRoleColorSelected(PlayfinAccentRole.tertiary, colorValue),
            ),
            const SizedBox(height: PlayfinMobileSpacing.large),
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
