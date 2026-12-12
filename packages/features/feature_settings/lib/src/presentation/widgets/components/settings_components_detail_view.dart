import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/feature_flags/settings_slot_entries_provider.dart';
import '../../state/feature_flags_view_state.dart';
import '../navigation/settings_slot_category_detail_view.dart';
import 'settings_components_general_tab_widget.dart';
import 'settings_components_media_detail_tab_widget.dart';
import 'settings_components_player_tab_widget.dart';
import 'settings_components_slot_tab_widget.dart';
import 'settings_components_tab.dart';

/// Settings Detail view for **UI Components** organized into four always-visible
/// Glass pill tabs when `FeatureFlagIds.settingsSectionComponentVariants` is
/// enabled:
/// - **General**: `media.carousel` variant selector, live preview, and scoped
///   reset.
/// - **Catalogue**: extensible `settings.components.catalogue` slot and empty
///   state.
/// - **Library**: extensible `settings.components.library` slot and empty
///   state.
/// - **Media Detail**: all 10 live metadata pill toggles, `media.detail`
///   variant selector, and scoped reset.
///
/// When `FeatureFlagIds.settingsSectionComponentVariants` is disabled live,
/// delegates to [SettingsSlotCategoryDetailView] so external
/// `UiSlotIds.settingsComponents` entries remain rendered or the existing empty
/// state with a shortcut to **Modules & Feature Flags** is displayed.
final class SettingsComponentsDetailView extends ConsumerStatefulWidget {
  /// Creates a [SettingsComponentsDetailView].
  const SettingsComponentsDetailView({
    required this.onNavigateToCategory,
    super.key,
  });

  /// Callback allowing the disabled-flag empty state to jump directly to
  /// **Modules & Feature Flags**.
  final ValueChanged<String> onNavigateToCategory;

  @override
  ConsumerState<SettingsComponentsDetailView> createState() =>
      _SettingsComponentsDetailViewState();
}

final class _SettingsComponentsDetailViewState
    extends ConsumerState<SettingsComponentsDetailView> {
  SettingsComponentsTab _selectedTab = SettingsComponentsTab.general;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final FeatureFlagsViewState featureFlagsState = ref.watch(
      featureFlagsProvider,
    );

    if (!featureFlagsState.isEffectiveEnabled(
      FeatureFlagIds.settingsSectionComponentVariants,
    )) {
      return SettingsSlotCategoryDetailView(
        slotId: UiSlotIds.settingsComponents,
        entries: ref.watch(
          settingsSlotEntriesProvider(UiSlotIds.settingsComponents),
        ),
        emptyIcon: Icons.widgets_outlined,
        emptyTitle: localizations.componentsEmptyTitle,
        emptyMessage: localizations.componentsEmptyMessage,
        emptyActionLabel: localizations.componentsEmptyAction,
        onEmptyActionPressed: () =>
            widget.onNavigateToCategory(OpenfinSettingsCategoryIds.modules),
      );
    }

    final Widget activeBody = switch (_selectedTab) {
      SettingsComponentsTab.general =>
        const SettingsComponentsGeneralTabWidget(),
      SettingsComponentsTab.catalogue => SettingsComponentsSlotTabWidget(
        slotId: UiSlotIds.settingsComponentsCatalogue,
        emptyIcon: Icons.explore_outlined,
        emptyTitle: localizations.componentsCatalogueEmptyTitle,
        emptyMessage: localizations.componentsCatalogueEmptyMessage,
      ),
      SettingsComponentsTab.library => SettingsComponentsSlotTabWidget(
        slotId: UiSlotIds.settingsComponentsLibrary,
        emptyIcon: Icons.video_library_outlined,
        emptyTitle: localizations.componentsLibraryEmptyTitle,
        emptyMessage: localizations.componentsLibraryEmptyMessage,
      ),
      SettingsComponentsTab.mediaDetail =>
        const SettingsComponentsMediaDetailTabWidget(),
      SettingsComponentsTab.player => const SettingsComponentsPlayerTabWidget(),
    };

    return GlassTabbedDetailScaffoldWidget<SettingsComponentsTab>(
      tabBarKey: const ValueKey<String>('settings_components_tab_bar'),
      selectedTab: _selectedTab,
      onTabSelected: (SettingsComponentsTab selectedTab) {
        if (selectedTab == _selectedTab) {
          return;
        }
        setState(() {
          _selectedTab = selectedTab;
        });
      },
      tabs: <GlassSegmentedOption<SettingsComponentsTab>>[
        GlassSegmentedOption<SettingsComponentsTab>(
          value: SettingsComponentsTab.general,
          label: localizations.settingsComponentsTabGeneral,
          icon: Icons.tune_outlined,
          selectedIcon: Icons.tune_rounded,
          itemKey: const ValueKey<String>('settings_components_tab_general'),
        ),
        GlassSegmentedOption<SettingsComponentsTab>(
          value: SettingsComponentsTab.catalogue,
          label: localizations.settingsComponentsTabCatalogue,
          icon: Icons.explore_outlined,
          selectedIcon: Icons.explore_rounded,
          itemKey: const ValueKey<String>('settings_components_tab_catalogue'),
        ),
        GlassSegmentedOption<SettingsComponentsTab>(
          value: SettingsComponentsTab.library,
          label: localizations.settingsComponentsTabLibrary,
          icon: Icons.video_library_outlined,
          selectedIcon: Icons.video_library_rounded,
          itemKey: const ValueKey<String>('settings_components_tab_library'),
        ),
        GlassSegmentedOption<SettingsComponentsTab>(
          value: SettingsComponentsTab.mediaDetail,
          label: localizations.settingsComponentsTabMediaDetail,
          icon: Icons.movie_filter_outlined,
          selectedIcon: Icons.movie_filter_rounded,
          itemKey: const ValueKey<String>(
            'settings_components_tab_media_detail',
          ),
        ),
        GlassSegmentedOption<SettingsComponentsTab>(
          value: SettingsComponentsTab.player,
          label: localizations.settingsComponentsTabPlayer,
          icon: Icons.play_circle_outline_rounded,
          selectedIcon: Icons.play_circle_rounded,
          itemKey: const ValueKey<String>('settings_components_tab_player'),
        ),
      ],
      body: activeBody,
    );
  }
}
