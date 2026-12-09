import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';
import '../../providers/catalogue_feed_view_state.dart';
import '../grid/catalogue_poster_grid_widget.dart';
import '../grid/catalogue_skeleton_grid_widget.dart';
import '../recovery/catalogue_feed_state_panel_widget.dart';

/// Default Level-2 discovery section (`catalogue.section.trending`) rendered
/// inside the **For You** tab's `UiSlotIds.catalogueForYouSections` slot.
final class CatalogueTrendingSectionWidget extends StatelessWidget {
  /// Creates a [CatalogueTrendingSectionWidget].
  const CatalogueTrendingSectionWidget({
    required this.feed,
    required this.selectedItemKey,
    required this.onItemSelected,
    required this.onLoadNextPage,
    required this.onRetryNextPage,
    required this.onRefresh,
    required this.onRetryInitial,
    required this.onOpenIntegrations,
    this.scrollController,
    super.key,
  });

  /// Active paginated feed state for Seerr Trending.
  final CatalogueFeedViewState feed;

  /// Composite key of the currently inspected item, if any.
  final String? selectedItemKey;

  /// Callback invoked when the user taps a trending poster card.
  final ValueChanged<SeerrCatalogueItem> onItemSelected;

  /// Callback loading the next trending page.
  final VoidCallback onLoadNextPage;

  /// Callback retrying a failed pagination page.
  final VoidCallback onRetryNextPage;

  /// Pull-to-refresh callback.
  final Future<void> Function() onRefresh;

  /// Callback retrying a failed initial load.
  final VoidCallback onRetryInitial;

  /// Callback deep-linking to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  /// Optional scroll controller preserving scroll offset.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );

    if (feed.isLoadingInitial && feed.items.isEmpty) {
      return const CatalogueSkeletonGridWidget();
    }

    if (feed.initialError != null && feed.items.isEmpty) {
      return CatalogueFeedStatePanelWidget(
        error: feed.initialError,
        isAuthExpired: feed.isAuthExpiredError,
        isSearchActive: false,
        hasActiveFilters: false,
        onRetry: onRetryInitial,
        onOpenIntegrations: onOpenIntegrations,
        onClearSearch: onRetryInitial,
        onResetFilters: onRetryInitial,
      );
    }

    if (feed.items.isEmpty && feed.hasLoadedOnce) {
      return CatalogueFeedStatePanelWidget(
        error: null,
        isAuthExpired: false,
        isSearchActive: false,
        hasActiveFilters: false,
        onRetry: onRetryInitial,
        onOpenIntegrations: onOpenIntegrations,
        onClearSearch: onRetryInitial,
        onResetFilters: onRetryInitial,
      );
    }

    return CataloguePosterGridWidget(
      items: feed.items,
      selectedItemKey: selectedItemKey,
      hasMore: feed.hasMore,
      isLoadingMore: feed.isLoadingMore,
      paginationError: feed.paginationError,
      onItemSelected: onItemSelected,
      onLoadNextPage: onLoadNextPage,
      onRetryNextPage: onRetryNextPage,
      onRefresh: onRefresh,
      scrollController: scrollController,
      headerSliver: SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            OpenfinSpacing.medium,
            OpenfinSpacing.extraSmall,
            OpenfinSpacing.medium,
            OpenfinSpacing.extraSmall,
          ),
          child: GlassSectionHeaderWidget(
            title: l10n.catalogueForYouTrendingTitle,
          ),
        ),
      ),
    );
  }
}
