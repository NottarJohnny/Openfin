import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/accent_preset_label_resolver.dart';
import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../providers/theme_preferences_notifier.dart';
import '../state/theme_preferences_view_state.dart';
import 'settings_accent_swatch_picker_widget.dart';

/// Settings Detail view hosting live Theme Mode (`System` / `Light` / `Dark`),
/// all 5 curated 3-role accent presets, individual `Primary` / `Secondary` /
/// `Tertiary` swatch pickers, WCAG AA contrast preview badges, and Reset to
/// Default.
final class SettingsAppearanceDetailView extends ConsumerWidget {
  /// Creates a [SettingsAppearanceDetailView].
  const SettingsAppearanceDetailView({super.key});

  /// Single-occurrence mini swatch dot diameter inside curated preset chips.
  static const double _presetSwatchDotSize = 10.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final ThemePreferencesViewState themeState = ref.watch(
      themePreferencesProvider,
    );
    final ThemePreferencesNotifier themeNotifier = ref.read(
      themePreferencesProvider.notifier,
    );
    final OpenfinThemePreferences preferences = themeState.preferences;
    final OpenfinAccentPalette activePalette = preferences.accentPalette;
    final double bottomDockInset = context.openfinDockBottomInset;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.themeModeSectionTitle,
          subtitle: localizations.themeModeSectionSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSegmentedControlWidget<OpenfinThemeMode>(
          selectedValue: preferences.themeMode,
          onValueChanged: (OpenfinThemeMode selectedMode) {
            unawaited(themeNotifier.updateThemeMode(selectedMode));
          },
          options: <GlassSegmentedOption<OpenfinThemeMode>>[
            GlassSegmentedOption<OpenfinThemeMode>(
              value: OpenfinThemeMode.system,
              label: localizations.themeModeSystem,
              icon: Icons.brightness_auto_rounded,
            ),
            GlassSegmentedOption<OpenfinThemeMode>(
              value: OpenfinThemeMode.light,
              label: localizations.themeModeLight,
              icon: Icons.light_mode_outlined,
            ),
            GlassSegmentedOption<OpenfinThemeMode>(
              value: OpenfinThemeMode.dark,
              label: localizations.themeModeDark,
              icon: Icons.dark_mode_outlined,
            ),
          ],
        ),
        const SizedBox(height: OpenfinSpacing.extraLarge),
        GlassSectionHeaderWidget(
          title: localizations.accentPaletteSectionTitle,
          subtitle: localizations.accentPaletteSectionSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        Text(
          localizations.accentPalettePresetsLabel,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        Wrap(
          spacing: OpenfinSpacing.extraSmall,
          runSpacing: OpenfinSpacing.extraSmall,
          children: <Widget>[
            for (final OpenfinAccentPalettePreset preset
                in OpenfinAccentPalettePresets.presets)
              GlassChipWidget(
                key: ValueKey<String>('accent_preset_${preset.presetId}'),
                label: AccentPresetLabelResolver.resolvePresetName(
                  localizations: localizations,
                  preset: preset,
                ),
                isSelected: preset.palette == activePalette,
                leading: _buildPresetDotTriplet(preset.palette),
                onSelected: () {
                  unawaited(themeNotifier.applyAccentPalettePreset(preset));
                },
              ),
          ],
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        Text(
          localizations.accentPaletteLiveContrastLabel,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        Wrap(
          spacing: OpenfinSpacing.extraSmall,
          runSpacing: OpenfinSpacing.extraSmall,
          children: <Widget>[
            GlassStatusBadgeWidget(
              label: localizations.accentRolePrimary,
              tone: GlassStatusTone.primary,
            ),
            GlassStatusBadgeWidget(
              label: localizations.accentRoleSecondary,
              tone: GlassStatusTone.secondary,
            ),
            GlassStatusBadgeWidget(
              label: localizations.accentRoleTertiary,
              tone: GlassStatusTone.tertiary,
            ),
          ],
        ),
        const SizedBox(height: OpenfinSpacing.large),
        for (final OpenfinAccentRole role
            in OpenfinAccentRole.values) ...<Widget>[
          SettingsAccentSwatchPickerWidget(
            roleLabel: AccentPresetLabelResolver.resolveRoleLabel(
              localizations: localizations,
              role: role,
            ),
            selectedColorValue: activePalette.colorValueForRole(role),
            swatchColorValues: OpenfinAccentPalettePresets.swatches,
            onSwatchSelected: (int colorValue) {
              unawaited(
                themeNotifier.updateAccentRoleColor(
                  role: role,
                  colorValue: colorValue,
                ),
              );
            },
          ),
          const SizedBox(height: OpenfinSpacing.medium),
        ],
        const SizedBox(height: OpenfinSpacing.extraSmall),
        GlassActionButtonWidget(
          key: const ValueKey<String>('reset_appearance_button'),
          label: localizations.accentPaletteResetButton,
          icon: Icons.restart_alt_rounded,
          variant: GlassButtonVariant.secondary,
          isExpanded: true,
          onPressed: preferences.isDefault
              ? null
              : () {
                  unawaited(themeNotifier.resetToDefaults());
                },
        ),
      ],
    );
  }

  Widget _buildPresetDotTriplet(OpenfinAccentPalette palette) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _buildColorDot(Color(palette.primaryColorValue)),
        const SizedBox(width: OpenfinSpacing.extraExtraSmall),
        _buildColorDot(Color(palette.secondaryColorValue)),
        const SizedBox(width: OpenfinSpacing.extraExtraSmall),
        _buildColorDot(Color(palette.tertiaryColorValue)),
      ],
    );
  }

  Widget _buildColorDot(Color color) {
    return Container(
      width: _presetSwatchDotSize,
      height: _presetSwatchDotSize,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
