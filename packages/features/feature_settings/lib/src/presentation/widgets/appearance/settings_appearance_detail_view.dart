import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_accent_label_resolver.dart';
import '../../../module/settings_module_manifest.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/feature_flags/settings_slot_entries_provider.dart';
import '../../providers/preferences/language_preference_notifier.dart';
import '../../providers/preferences/theme_preferences_notifier.dart';
import '../../state/feature_flags_view_state.dart';
import '../../state/language_preference_view_state.dart';
import '../../state/theme_preferences_view_state.dart';
import 'accent_preset_dot_triplet_widget.dart';
import 'accent_role_swatch_picker_widget.dart';
import 'glass_surface_gallery_section_widget.dart';

/// Settings Detail view for **Appearance & Language** hosting:
/// - Live Language selector (`System` / `English` / `Français`),
/// - Live Theme Mode (`System` / `Light` / `Dark`),
/// - 3-Role Accent Palette (5 curated presets, WCAG AA role preview, swatch
///   pickers, reset to default),
/// - Global **Reduced Transparency** toggle with OS High Contrast awareness,
/// - Extensible `settings.appearance` UI slot (hosting the opt-in
///   [GlassSurfaceGallerySectionWidget] when enabled).
final class SettingsAppearanceDetailView extends ConsumerWidget {
  /// Creates a [SettingsAppearanceDetailView].
  const SettingsAppearanceDetailView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final LanguagePreferenceViewState languageState = ref.watch(
      languagePreferenceProvider,
    );
    final LanguagePreferenceNotifier languageNotifier = ref.read(
      languagePreferenceProvider.notifier,
    );
    final ThemePreferencesViewState themeState = ref.watch(
      themePreferencesProvider,
    );
    final ThemePreferencesNotifier themeNotifier = ref.read(
      themePreferencesProvider.notifier,
    );
    final FeatureFlagsViewState featureFlagsState = ref.watch(
      featureFlagsProvider,
    );
    final List<GlassSlotEntry> externalSlotEntries = ref.watch(
      settingsSlotEntriesProvider(UiSlotIds.settingsAppearance),
    );

    final OpenfinThemePreferences preferences = themeState.preferences;
    final OpenfinAccentPalette activePalette = preferences.accentPalette;
    final bool isOsHighContrastActive = context.isOsHighContrastActive;
    final double bottomDockInset = context.openfinDockBottomInset;

    final List<GlassSlotEntry> slotEntries = <GlassSlotEntry>[
      if (featureFlagsState.isEffectiveEnabled(
        FeatureFlagIds.sectionSettingsGlassGallery,
      ))
        GlassSlotEntry(
          id: SettingsModuleManifest.glassSurfaceGallerySectionId,
          title: localizations.flagSectionSettingsGlassGalleryTitle,
          priority: 10,
          builder: (BuildContext sectionContext) =>
              const GlassSurfaceGallerySectionWidget(),
        ),
      ...externalSlotEntries,
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.languageSectionTitle,
          subtitle: localizations.languageSectionSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSegmentedControlWidget<OpenfinLanguagePreference>(
          key: const ValueKey<String>('language_preference_control'),
          selectedValue: languageState.preference,
          onValueChanged: (OpenfinLanguagePreference selectedLanguage) {
            unawaited(
              languageNotifier.updateLanguagePreference(selectedLanguage),
            );
          },
          options: <GlassSegmentedOption<OpenfinLanguagePreference>>[
            GlassSegmentedOption<OpenfinLanguagePreference>(
              value: OpenfinLanguagePreference.system,
              label: localizations.languageOptionSystem,
              icon: Icons.language_rounded,
            ),
            GlassSegmentedOption<OpenfinLanguagePreference>(
              value: OpenfinLanguagePreference.english,
              label: localizations.languageOptionEnglish,
            ),
            GlassSegmentedOption<OpenfinLanguagePreference>(
              value: OpenfinLanguagePreference.french,
              label: localizations.languageOptionFrench,
            ),
          ],
        ),
        const SizedBox(height: OpenfinSpacing.extraLarge),
        GlassSectionHeaderWidget(
          title: localizations.themeModeSectionTitle,
          subtitle: localizations.themeModeSectionSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSegmentedControlWidget<OpenfinThemeMode>(
          key: const ValueKey<String>('theme_mode_control'),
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
        GlassSectionHeaderWidget(
          title: localizations.reducedTransparencySectionTitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('reduced_transparency_switch_tile'),
          icon: Icons.contrast_rounded,
          title: localizations.reducedTransparencySwitchTitle,
          subtitle: localizations.reducedTransparencySwitchSubtitle,
          value: preferences.reducedTransparency,
          onChanged: (bool isEnabled) {
            unawaited(themeNotifier.updateReducedTransparency(isEnabled));
          },
        ),
        if (isOsHighContrastActive) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.small),
          GlassNoticeBannerWidget(
            title: localizations.osHighContrastBannerTitle,
            message: localizations.osHighContrastBannerMessage,
            icon: Icons.accessibility_new_rounded,
          ),
        ],
        const SizedBox(height: OpenfinSpacing.large),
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
        if (slotEntries.isNotEmpty) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.extraLarge),
          GlassSlotHostWidget(
            slotId: UiSlotIds.settingsAppearance,
            entries: slotEntries,
            errorFallbackTitle: localizations.moduleErrorFallbackTitle,
            errorFallbackMessage: localizations.moduleErrorFallbackMessage,
            errorRetryLabel: localizations.moduleErrorRetryButton,
          ),
        ],
      ],
    );
  }
}
