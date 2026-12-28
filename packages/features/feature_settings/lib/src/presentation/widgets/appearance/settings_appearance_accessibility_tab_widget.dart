import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../module/settings_module_manifest.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/feature_flags/openfin_app_platform_provider.dart';
import '../../providers/feature_flags/settings_slot_entries_provider.dart';
import '../../providers/preferences/theme_preferences_notifier.dart';
import '../../state/feature_flags_view_state.dart';
import '../../state/theme_preferences_view_state.dart';
import 'glass_surface_gallery_section_widget.dart';

/// Scrollable **Accessibility** tab inside **Settings → Appearance & Language**.
///
/// Hosts the global **Reduced Transparency** toggle, automatic OS High Contrast
/// notice banner, and the extensible `settings.appearance` UI slot (including
/// the opt-in [GlassSurfaceGallerySectionWidget] when enabled).
final class SettingsAppearanceAccessibilityTabWidget extends ConsumerWidget {
  /// Creates a [SettingsAppearanceAccessibilityTabWidget].
  const SettingsAppearanceAccessibilityTabWidget({super.key});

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
    final FeatureFlagsViewState featureFlagsState = ref.watch(
      featureFlagsProvider,
    );
    final OpenfinAppPlatform activePlatform = ref.watch(
      openfinAppPlatformProvider,
    );
    final List<GlassSlotEntry> externalSlotEntries = ref.watch(
      settingsSlotEntriesProvider(UiSlotIds.settingsAppearance),
    );

    final OpenfinThemePreferences preferences = themeState.preferences;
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
      key: const ValueKey<String>('settings_appearance_accessibility_tab_list'),
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.small,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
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
        if (activePlatform == OpenfinAppPlatform.tv) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.extraLarge),
          GlassSectionHeaderWidget(title: localizations.tvOverscanSectionTitle),
          const SizedBox(height: OpenfinSpacing.small),
          GlassSwitchTileWidget(
            key: const ValueKey<String>('tv_overscan_safe_area_switch_tile'),
            icon: Icons.tv_rounded,
            title: localizations.tvOverscanSwitchTitle,
            subtitle: localizations.tvOverscanSwitchSubtitle,
            value: featureFlagsState.isEffectiveEnabled(
              FeatureFlagIds.tvFeatureOverscanSafeArea,
            ),
            onChanged: (bool isEnabled) {
              unawaited(
                ref
                    .read(featureFlagsProvider.notifier)
                    .setFlag(
                      flagId: FeatureFlagIds.tvFeatureOverscanSafeArea,
                      isEnabled: isEnabled,
                    ),
              );
            },
          ),
        ],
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
