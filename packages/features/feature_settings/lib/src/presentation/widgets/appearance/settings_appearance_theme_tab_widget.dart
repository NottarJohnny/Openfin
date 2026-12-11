import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_accent_label_resolver.dart';
import '../../providers/preferences/theme_preferences_notifier.dart';
import '../../state/theme_preferences_view_state.dart';
import 'accent_preset_dot_triplet_widget.dart';
import 'accent_role_swatch_picker_widget.dart';

/// Scrollable **Theme** tab inside **Settings → Appearance & Language**.
///
/// Hosts Theme Mode (`System` / `Light` / `Dark`), the 5 curated 3-Role Accent
/// Palette presets, live WCAG AA contrast role badges, per-role swatch pickers,
/// and a scoped Reset to Defaults action that preserves Reduced Transparency.
final class SettingsAppearanceThemeTabWidget extends ConsumerWidget {
  /// Creates a [SettingsAppearanceThemeTabWidget].
  const SettingsAppearanceThemeTabWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ThemePreferencesViewState themeState = ref.watch(
      themePreferencesProvider,
    );
    final ThemePreferencesNotifier themeNotifier = ref.read(
      themePreferencesProvider.notifier,
    );

    final OpenfinThemePreferences preferences = themeState.preferences;
    final OpenfinAccentPalette activePalette = preferences.accentPalette;
    final double bottomDockInset = context.openfinDockBottomInset;
    final bool isThemeAtDefaults =
        preferences.themeMode == OpenfinThemeMode.system &&
        activePalette == OpenfinAccentPalette.defaultPalette;

    return ListView(
      key: const ValueKey<String>('settings_appearance_theme_tab_list'),
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.small,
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
          key: const ValueKey<String>('theme_mode_control'),
          selectedValue: preferences.themeMode,
          isPill: true,
          autoCollapseInactiveLabels: true,
          onValueChanged: (OpenfinThemeMode selectedMode) {
            unawaited(themeNotifier.updateThemeMode(selectedMode));
          },
          options: <GlassSegmentedOption<OpenfinThemeMode>>[
            GlassSegmentedOption<OpenfinThemeMode>(
              value: OpenfinThemeMode.system,
              label: localizations.themeModeSystem,
              icon: Icons.brightness_auto_rounded,
              selectedIcon: Icons.brightness_auto_rounded,
            ),
            GlassSegmentedOption<OpenfinThemeMode>(
              value: OpenfinThemeMode.light,
              label: localizations.themeModeLight,
              icon: Icons.light_mode_outlined,
              selectedIcon: Icons.light_mode_rounded,
            ),
            GlassSegmentedOption<OpenfinThemeMode>(
              value: OpenfinThemeMode.dark,
              label: localizations.themeModeDark,
              icon: Icons.dark_mode_outlined,
              selectedIcon: Icons.dark_mode_rounded,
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
                label: SettingsAccentLabelResolver.resolvePresetName(
                  localizations: localizations,
                  preset: preset,
                ),
                isSelected: preset.palette == activePalette,
                leading: AccentPresetDotTripletWidget(palette: preset.palette),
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
          AccentRoleSwatchPickerWidget(
            roleLabel: SettingsAccentLabelResolver.resolveRoleLabel(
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
        const SizedBox(height: OpenfinSpacing.small),
        GlassActionButtonWidget(
          key: const ValueKey<String>('reset_appearance_button'),
          label: localizations.accentPaletteResetButton,
          icon: Icons.restart_alt_rounded,
          variant: GlassButtonVariant.secondary,
          isExpanded: true,
          onPressed: isThemeAtDefaults
              ? null
              : () {
                  // WHY: Scoped to Theme tab controls only so resetting Theme
                  // Mode and Accent Palette never silently alters the user's
                  // Accessibility -> Reduced Transparency setting.
                  unawaited(
                    themeNotifier.resetToDefaults(
                      resetReducedTransparency: false,
                    ),
                  );
                },
        ),
      ],
    );
  }
}
