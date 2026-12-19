import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/catalogue_feature_flags_state.dart';
import '../../../domain/catalogue_for_you_rail_id.dart';
import '../../../domain/catalogue_tab.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';
import '../../providers/catalogue_slot_entries_provider.dart';
import '../../providers/for_you/catalogue_for_you_rail_notifier.dart';
import 'catalogue_for_you_carousel_section_widget.dart';

/// Extensible **For You** discovery hub hosting
/// `UiSlotIds.catalogueForYouSections`.
///
/// Mounts all enabled built-in `For You` discovery carousels (`priority: 10..80`)
/// alongside any external plugin entries in [GlassSlotHostWidget], supports
/// parallel pull-to-refresh across enabled rails, preserves vertical scroll
/// position via `PageStorageKey`, and renders a localized empty-hub Glass card
/// with a direct CTA to **Settings → Modules & Feature Flags** when all 8
/// section flags are disabled.
final class CatalogueForYouHubWidget extends ConsumerWidget {
  /// Creates a [CatalogueForYouHubWidget].
  const CatalogueForYouHubWidget({
    required this.flags,
    required this.onItemSelected,
    required this.onSwitchTab,
    required this.onOpenIntegrations,
    required this.onOpenModulesSettings,
    this.onItemSelectedWithOrigin,
    this.scrollController,
    super.key,
  });

  /// Live snapshot of Catalogue feature flags controlling which rails mount.
  final CatalogueFeatureFlagsState flags;

  /// Callback invoked when the user selects any media card across any rail.
  final ValueChanged<SeerrCatalogueItem> onItemSelected;

  /// Optional callback invoked with both the selected [SeerrCatalogueItem] and
  /// the card's global screen-space [Rect] for card-to-popup transitions.
  final void Function(SeerrCatalogueItem item, Rect? sourceGlobalRect)?
  onItemSelectedWithOrigin;

  /// Callback switching to `Movies` or `Series` when tapping **See All**.
  final ValueChanged<CatalogueTab> onSwitchTab;

  /// Callback deep-linking to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  /// Callback deep-linking to **Settings → Modules & Feature Flags**.
  final VoidCallback onOpenModulesSettings;

  /// Optional scroll controller preserving vertical hub scroll offset.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureCatalogueLocalizations localizations =
        FeatureCatalogueLocalizations.of(context);
    final List<GlassSlotEntry> externalEntries = ref.watch(
      catalogueSlotEntriesProvider(UiSlotIds.catalogueForYouSections),
    );
    final double dockInset = context.openfinDockBottomInset;
    final List<CatalogueForYouRailId> enabledRails = flags.enabledForYouRails;

    if (enabledRails.isEmpty && externalEntries.isEmpty) {
      return SingleChildScrollView(
        key: const PageStorageKey<String>('catalogue_for_you_empty_scroll'),
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          dockInset,
        ),
        child: GlassEmptyStateWidget(
          key: const ValueKey<String>('catalogue_for_you_empty_hub'),
          icon: Icons.dashboard_customize_outlined,
          title: localizations.catalogueForYouEmptyTitle,
          message: localizations.catalogueForYouEmptyMessage,
          actionLabel: localizations.catalogueOpenModulesSettingsAction,
          onActionPressed: onOpenModulesSettings,
        ),
      );
    }

    final List<GlassSlotEntry> combinedEntries = <GlassSlotEntry>[
      for (final CatalogueForYouRailId railId in enabledRails)
        GlassSlotEntry(
          id: railId.sectionId,
          priority: railId.priority,
          title: _resolveSlotTitle(
            railId: railId,
            localizations: localizations,
          ),
          builder: (BuildContext entryContext) {
            return CatalogueForYouCarouselSectionWidget(
              railId: railId,
              onItemSelected: onItemSelected,
              onItemSelectedWithOrigin: onItemSelectedWithOrigin,
              onSwitchTab: onSwitchTab,
              onOpenIntegrations: onOpenIntegrations,
            );
          },
        ),
      ...externalEntries,
    ];

    Future<void> handleRefreshAllEnabledRails() async {
      await Future.wait<void>(<Future<void>>[
        for (final CatalogueForYouRailId railId in enabledRails)
          ref.read(catalogueForYouRailProvider(railId).notifier).refresh(),
      ]);
    }

    return RepaintBoundary(
      child: RefreshIndicator(
        onRefresh: handleRefreshAllEnabledRails,
        child: SingleChildScrollView(
          key: const PageStorageKey<String>('catalogue_for_you_hub_scroll'),
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            OpenfinSpacing.medium,
            OpenfinSpacing.extraSmall,
            OpenfinSpacing.medium,
            dockInset,
          ),
          child: GlassSlotHostWidget(
            slotId: UiSlotIds.catalogueForYouSections,
            entries: combinedEntries,
            spacing: 0,
            errorFallbackTitle: localizations.catalogueErrorTitle,
            errorFallbackMessage: localizations.catalogueForYouRailErrorMessage,
            errorRetryLabel: localizations.catalogueRetryAction,
          ),
        ),
      ),
    );
  }

  String _resolveSlotTitle({
    required CatalogueForYouRailId railId,
    required FeatureCatalogueLocalizations localizations,
  }) {
    return switch (railId) {
      CatalogueForYouRailId.trending =>
        localizations.catalogueForYouTrendingTitle,
      CatalogueForYouRailId.recommendations => localizations.catalogueTabForYou,
      CatalogueForYouRailId.watchlist =>
        localizations.catalogueForYouWatchlistTitle,
      CatalogueForYouRailId.recentRequests =>
        localizations.catalogueForYouRecentRequestsTitle,
      CatalogueForYouRailId.popularMovies =>
        localizations.catalogueForYouPopularMoviesTitle,
      CatalogueForYouRailId.popularSeries =>
        localizations.catalogueForYouPopularSeriesTitle,
      CatalogueForYouRailId.upcomingMovies =>
        localizations.catalogueForYouUpcomingMoviesTitle,
      CatalogueForYouRailId.upcomingSeries =>
        localizations.catalogueForYouUpcomingSeriesTitle,
    };
  }
}
