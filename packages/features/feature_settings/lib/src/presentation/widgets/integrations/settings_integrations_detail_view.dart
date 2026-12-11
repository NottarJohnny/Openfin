import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../module/settings_module_manifest.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/feature_flags/settings_slot_entries_provider.dart';
import '../../state/feature_flags_view_state.dart';
import 'jellyfin_integration_section_widget.dart';
import 'seerr_integration_section_widget.dart';

/// Settings Detail view for **Integrations** organizing enabled server
/// connectors (**Jellyfin**, **Seerr**, and any external `settings.integrations`
/// slot entries) into dynamic Glass pill tabs.
///
/// - When zero integrations are active, displays the localized
///   [GlassEmptyStateWidget].
/// - When exactly one integration is active, hides the redundant single-item
///   tab bar via `GlassTabbedDetailScaffoldWidget(hideTabBarWhenSingleTab: true)`.
/// - When two or more integrations are active, renders a pill tab bar and
///   safely falls back to the first active entry if the currently selected
///   integration is disabled live via feature flags.
final class SettingsIntegrationsDetailView extends ConsumerStatefulWidget {
  /// Creates a [SettingsIntegrationsDetailView].
  const SettingsIntegrationsDetailView({super.key});

  @override
  ConsumerState<SettingsIntegrationsDetailView> createState() =>
      _SettingsIntegrationsDetailViewState();
}

final class _SettingsIntegrationsDetailViewState
    extends ConsumerState<SettingsIntegrationsDetailView> {
  String? _selectedEntryId;

  IconData _resolveTabIcon(String entryId) {
    return switch (entryId) {
      SettingsModuleManifest.jellyfinIntegrationSectionId =>
        Icons.play_circle_outline_rounded,
      SettingsModuleManifest.seerrIntegrationSectionId =>
        Icons.travel_explore_outlined,
      _ => Icons.dns_outlined,
    };
  }

  IconData _resolveSelectedTabIcon(String entryId) {
    return switch (entryId) {
      SettingsModuleManifest.jellyfinIntegrationSectionId =>
        Icons.play_circle_rounded,
      SettingsModuleManifest.seerrIntegrationSectionId =>
        Icons.travel_explore_rounded,
      _ => Icons.dns_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final FeatureFlagsViewState featureFlagsState = ref.watch(
      featureFlagsProvider,
    );
    final List<GlassSlotEntry> externalEntries = ref.watch(
      settingsSlotEntriesProvider(UiSlotIds.settingsIntegrations),
    );
    final double bottomDockInset = context.openfinDockBottomInset;

    final List<GlassSlotEntry> activeEntries =
        <GlassSlotEntry>[
          if (featureFlagsState.isEffectiveEnabled(
            FeatureFlagIds.settingsIntegrationJellyfin,
          ))
            GlassSlotEntry(
              id: SettingsModuleManifest.jellyfinIntegrationSectionId,
              title: localizations.jellyfinIntegrationTitle,
              priority: 10,
              builder: (BuildContext sectionContext) =>
                  const JellyfinIntegrationSectionWidget(),
            ),
          if (featureFlagsState.isEffectiveEnabled(
            FeatureFlagIds.settingsIntegrationSeerr,
          ))
            GlassSlotEntry(
              id: SettingsModuleManifest.seerrIntegrationSectionId,
              title: localizations.seerrIntegrationTitle,
              priority: 20,
              builder: (BuildContext sectionContext) =>
                  const SeerrIntegrationSectionWidget(),
            ),
          ...externalEntries,
        ]..sort(
          (GlassSlotEntry firstEntry, GlassSlotEntry secondEntry) =>
              firstEntry.priority.compareTo(secondEntry.priority),
        );

    if (activeEntries.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium + bottomDockInset,
        ),
        child: GlassEmptyStateWidget(
          key: const ValueKey<String>(
            'slot_empty_state_${UiSlotIds.settingsIntegrations}',
          ),
          icon: Icons.dns_outlined,
          title: localizations.integrationsEmptyTitle,
          message: localizations.integrationsEmptyMessage,
        ),
      );
    }

    // WHY: Integration flags can be toggled OFF live while this view is
    // mounted (or while preserved in the widget tree). Always resolve the
    // active entry against the current enabled list and fall back safely to
    // the first remaining entry so a disabled tab never throws or leaves a
    // stale selection.
    final GlassSlotEntry activeEntry = activeEntries.firstWhere(
      (GlassSlotEntry entry) => entry.id == _selectedEntryId,
      orElse: () => activeEntries.first,
    );

    final List<GlassSegmentedOption<String>> tabOptions = activeEntries
        .map(
          (GlassSlotEntry entry) => GlassSegmentedOption<String>(
            value: entry.id,
            label: entry.title,
            icon: _resolveTabIcon(entry.id),
            selectedIcon: _resolveSelectedTabIcon(entry.id),
            itemKey: ValueKey<String>('settings_integrations_tab_${entry.id}'),
          ),
        )
        .toList(growable: false);

    final bool hasMultipleTabs = activeEntries.length > 1;

    return GlassTabbedDetailScaffoldWidget<String>(
      tabBarKey: const ValueKey<String>('settings_integrations_tab_bar'),
      selectedTab: activeEntry.id,
      tabs: tabOptions,
      onTabSelected: (String selectedId) {
        if (selectedId == _selectedEntryId) {
          return;
        }
        setState(() {
          _selectedEntryId = selectedId;
        });
      },
      body: ListView(
        key: ValueKey<String>('settings_integrations_body_${activeEntry.id}'),
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          hasMultipleTabs ? OpenfinSpacing.small : OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium + bottomDockInset,
        ),
        children: <Widget>[
          ModuleErrorBoundaryWidget(
            key: ValueKey<String>('integration_boundary_${activeEntry.id}'),
            moduleId: activeEntry.id,
            moduleName: activeEntry.title,
            fallbackTitle: localizations.moduleErrorFallbackTitle,
            fallbackMessage: localizations.moduleErrorFallbackMessage,
            retryLabel: localizations.moduleErrorRetryButton,
            builder: activeEntry.builder,
          ),
        ],
      ),
    );
  }
}
