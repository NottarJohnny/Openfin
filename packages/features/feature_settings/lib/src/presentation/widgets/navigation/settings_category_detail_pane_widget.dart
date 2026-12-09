import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../module/settings_module_manifest.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/feature_flags/settings_slot_entries_provider.dart';
import '../../state/feature_flags_view_state.dart';
import '../appearance/settings_appearance_detail_view.dart';
import '../components/component_variants_section_widget.dart';
import '../diagnostics/runtime_diagnostics_section_widget.dart';
import '../integrations/jellyfin_integration_section_widget.dart';
import '../integrations/seerr_integration_section_widget.dart';
import '../modules/settings_modules_detail_view.dart';
import 'settings_slot_category_detail_view.dart';

/// Resolves and renders the active Detail pane widget for the selected Settings
/// category identifier ([categoryId]).
final class SettingsCategoryDetailPaneWidget extends ConsumerWidget {
  /// Creates a [SettingsCategoryDetailPaneWidget].
  const SettingsCategoryDetailPaneWidget({
    required this.categoryId,
    required this.requestedLocaleTag,
    required this.onNavigateToCategory,
    super.key,
  });

  /// Currently selected Settings category identifier (see
  /// `OpenfinSettingsCategoryIds`).
  final String categoryId;

  /// Originally requested OS or overridden locale tag forwarded to the
  /// Runtime Diagnostics section.
  final String requestedLocaleTag;

  /// Callback allowing empty-state notices (such as disabled Diagnostics) to
  /// jump directly to another Settings category (for example, `modules`).
  final ValueChanged<String> onNavigateToCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final FeatureFlagsViewState featureFlagsState = ref.watch(
      featureFlagsProvider,
    );

    return switch (categoryId) {
      OpenfinSettingsCategoryIds.appearance =>
        const SettingsAppearanceDetailView(),
      OpenfinSettingsCategoryIds.modules => const SettingsModulesDetailView(),
      OpenfinSettingsCategoryIds.integrations => SettingsSlotCategoryDetailView(
        slotId: UiSlotIds.settingsIntegrations,
        entries: <GlassSlotEntry>[
          if (featureFlagsState.isEffectiveEnabled(
            FeatureFlagIds.settingsIntegrationJellyfin,
          ))
            GlassSlotEntry(
              id: SettingsModuleManifest.jellyfinIntegrationSectionId,
              title: localizations.flagSettingsIntegrationJellyfinTitle,
              priority: 10,
              builder: (BuildContext sectionContext) =>
                  const JellyfinIntegrationSectionWidget(),
            ),
          if (featureFlagsState.isEffectiveEnabled(
            FeatureFlagIds.settingsIntegrationSeerr,
          ))
            GlassSlotEntry(
              id: SettingsModuleManifest.seerrIntegrationSectionId,
              title: localizations.flagSettingsIntegrationSeerrTitle,
              priority: 20,
              builder: (BuildContext sectionContext) =>
                  const SeerrIntegrationSectionWidget(),
            ),
          ...ref.watch(
            settingsSlotEntriesProvider(UiSlotIds.settingsIntegrations),
          ),
        ],
        emptyIcon: Icons.dns_outlined,
        emptyTitle: localizations.integrationsEmptyTitle,
        emptyMessage: localizations.integrationsEmptyMessage,
      ),
      OpenfinSettingsCategoryIds.components => SettingsSlotCategoryDetailView(
        slotId: UiSlotIds.settingsComponents,
        entries: <GlassSlotEntry>[
          if (featureFlagsState.isEffectiveEnabled(
            FeatureFlagIds.settingsSectionComponentVariants,
          ))
            GlassSlotEntry(
              id: SettingsModuleManifest.componentVariantsSectionId,
              title: localizations.flagSettingsSectionComponentVariantsTitle,
              priority: 10,
              builder: (BuildContext sectionContext) =>
                  const ComponentVariantsSectionWidget(),
            ),
          ...ref.watch(
            settingsSlotEntriesProvider(UiSlotIds.settingsComponents),
          ),
        ],
        emptyIcon: Icons.widgets_outlined,
        emptyTitle: localizations.componentsEmptyTitle,
        emptyMessage: localizations.componentsEmptyMessage,
        emptyActionLabel: localizations.componentsEmptyAction,
        onEmptyActionPressed: () =>
            onNavigateToCategory(OpenfinSettingsCategoryIds.modules),
      ),
      OpenfinSettingsCategoryIds.diagnostics => SettingsSlotCategoryDetailView(
        slotId: UiSlotIds.settingsDiagnostics,
        entries: <GlassSlotEntry>[
          if (featureFlagsState.isEffectiveEnabled(
            FeatureFlagIds.sectionSettingsDiagnostics,
          ))
            GlassSlotEntry(
              id: SettingsModuleManifest.runtimeDiagnosticsSectionId,
              title: localizations.flagSectionSettingsDiagnosticsTitle,
              priority: 10,
              builder: (BuildContext sectionContext) =>
                  RuntimeDiagnosticsSectionWidget(
                    requestedLocaleTag: requestedLocaleTag,
                  ),
            ),
          ...ref.watch(
            settingsSlotEntriesProvider(UiSlotIds.settingsDiagnostics),
          ),
        ],
        emptyIcon: Icons.info_outline_rounded,
        emptyTitle: localizations.diagnosticsEmptyTitle,
        emptyMessage: localizations.diagnosticsEmptyMessage,
        emptyActionLabel: localizations.diagnosticsEmptyAction,
        onEmptyActionPressed: () =>
            onNavigateToCategory(OpenfinSettingsCategoryIds.modules),
      ),
      _ => const SettingsAppearanceDetailView(),
    };
  }
}
