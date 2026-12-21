import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../domain/catalogue_feature_flags_state.dart';
import '../../domain/catalogue_for_you_rail_id.dart';
import '../../domain/catalogue_tab.dart';
import '../../l10n/generated/feature_catalogue_localizations.dart';
import '../providers/catalogue_feature_flags_provider.dart';
import '../providers/catalogue_feed_view_state.dart';
import '../providers/catalogue_notifier.dart';
import '../providers/catalogue_seerr_session_provider.dart';
import '../providers/catalogue_seerr_session_state.dart';
import '../providers/catalogue_view_state.dart';
import '../providers/for_you/catalogue_for_you_rail_notifier.dart';
import '../widgets/controls/catalogue_top_control_bar_widget.dart';
import '../widgets/detail/catalogue_detail_slot_container_widget.dart';
import '../widgets/filters/catalogue_filter_dialog_widget.dart';
import '../widgets/grid/catalogue_poster_grid_widget.dart';
import '../widgets/grid/catalogue_skeleton_grid_widget.dart';
import '../widgets/recovery/catalogue_connection_recovery_widget.dart';
import '../widgets/recovery/catalogue_feed_state_panel_widget.dart';
import '../widgets/sections/catalogue_for_you_hub_widget.dart';

/// Root page for Openfin's Seerr **Catalogue** destination (`module.catalogue`).
///
/// Renders a full-width adaptive poster grid (Movies, Series, and extensible
/// For You hub) with debounced scoped search, feature-flagged Glass Filter
/// Popup, infinite scroll pagination, and an Adaptive Detail container
/// (`38% / 62%` split on landscape `>= 600dp`, dismissible elevated Glass
/// Popup on portrait/compact).
final class CatalogueModulePage extends ConsumerStatefulWidget {
  /// Creates a [CatalogueModulePage].
  const CatalogueModulePage({
    required this.onOpenIntegrations,
    required this.onOpenModulesSettings,
    super.key,
  });

  /// Navigation callback deep-linking to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  /// Navigation callback deep-linking to **Settings → Modules & Feature Flags**.
  final VoidCallback onOpenModulesSettings;

  @override
  ConsumerState<CatalogueModulePage> createState() =>
      _CatalogueModulePageState();
}

final class _CatalogueModulePageState
    extends ConsumerState<CatalogueModulePage> {
  late final TextEditingController _searchController;
  late final ScrollController _gridScrollController;
  late final ScrollController _forYouScrollController;
  bool _isFilterDialogOpen = false;
  bool _isRefreshing = false;
  Rect? _selectedDetailOriginRect;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _gridScrollController = ScrollController();
    _forYouScrollController = ScrollController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _gridScrollController.dispose();
    _forYouScrollController.dispose();
    super.dispose();
  }

  Future<void> _handleOpenFilters() async {
    final CatalogueViewState currentState = ref.read(catalogueProvider);
    if (!currentState.canUseDiscoveryFilters) {
      return;
    }

    _isFilterDialogOpen = true;
    final SeerrCatalogueFilterCriteria? updatedCriteria =
        await CatalogueFilterDialogWidget.show(
          context: context,
          initialCriteria: currentState.filters,
          genres: currentState.genres,
          isLoadingGenres: currentState.isLoadingGenres,
          genreLoadFailed: currentState.genreLoadFailed,
        );
    _isFilterDialogOpen = false;

    if (!mounted || updatedCriteria == null) {
      return;
    }

    await ref.read(catalogueProvider.notifier).applyFilters(updatedCriteria);
  }

  void _handleClearSearch() {
    _searchController.clear();
    ref.read(catalogueProvider.notifier).clearSearch();
  }

  void _handleSelectForYouItem(
    SeerrCatalogueItem item,
    Rect? sourceGlobalRect,
  ) {
    setState(() {
      _selectedDetailOriginRect = sourceGlobalRect;
    });
    ref.read(catalogueProvider.notifier).selectItem(item);
  }

  void _handleCloseDetail() {
    if (_selectedDetailOriginRect != null) {
      setState(() {
        _selectedDetailOriginRect = null;
      });
    }
    ref.read(catalogueProvider.notifier).clearSelection();
  }

  void _handleTabSelected(CatalogueTab tab) {
    if (_selectedDetailOriginRect != null) {
      setState(() {
        _selectedDetailOriginRect = null;
      });
    }
    ref.read(catalogueProvider.notifier).selectTab(tab);
  }

  Future<void> _handleManualRefresh() async {
    if (_isRefreshing) {
      return;
    }
    setState(() {
      _isRefreshing = true;
    });
    try {
      final CatalogueViewState currentState = ref.read(catalogueProvider);
      final bool isForYouActive =
          currentState.activeTab == CatalogueTab.forYou &&
          !currentState.isSearchActive;
      if (isForYouActive) {
        final List<CatalogueForYouRailId> enabledRails = ref
            .read(catalogueFeatureFlagsProvider)
            .enabledForYouRails;
        await Future.wait<void>(<Future<void>>[
          for (final CatalogueForYouRailId railId in enabledRails)
            ref.read(catalogueForYouRailProvider(railId).notifier).refresh(),
        ]);
      } else {
        await ref.read(catalogueProvider.notifier).refresh();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ({bool isModuleEnabled, bool isFiltersEnabled}) flags = ref.watch(
      catalogueFeatureFlagsProvider.select(
        (CatalogueFeatureFlagsState flagsState) => (
          isModuleEnabled: flagsState.isModuleEnabled,
          isFiltersEnabled: flagsState.isFiltersEnabled,
        ),
      ),
    );

    // Dismiss any open Filter Popup immediately if `section.catalogue.filters`
    // is disabled live while the dialog is visible.
    ref.listen<bool>(
      catalogueFeatureFlagsProvider.select(
        (CatalogueFeatureFlagsState flagsState) => flagsState.isFiltersEnabled,
      ),
      (bool? previousEnabled, bool isFiltersEnabled) {
        if (_isFilterDialogOpen && !isFiltersEnabled && mounted) {
          Navigator.of(context).maybePop();
        }
      },
    );

    if (!flags.isModuleEnabled) {
      return const SizedBox.shrink();
    }

    final CatalogueSeerrSessionState session = ref.watch(
      catalogueSeerrSessionProvider,
    );
    if (!session.isRestoring && !session.hasUsableCredentials) {
      return CatalogueConnectionRecoveryWidget(
        onOpenIntegrations: widget.onOpenIntegrations,
        isVpnSetupRequired: session.isVpnSetupRequired,
        isVpnDisconnected: session.isVpnDisconnected,
        isMissingActiveModeUrl: session.isMissingActiveModeUrl,
      );
    }

    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );
    // WHY: Exclude genre-loading flags and raw search-query text changes (after
    // search becomes active) from the page-level watch so typing or background
    // genre fetches do not trigger full-page rebuilds.
    final ({
      CatalogueTab activeTab,
      bool isSearchActive,
      bool canUseDiscoveryFilters,
      bool hasActiveFilters,
      int activeFilterCount,
      SeerrCatalogueItem? selectedItem,
      CatalogueFeedViewState feed,
    })
    viewState = ref.watch(
      catalogueProvider.select(
        (CatalogueViewState state) => (
          activeTab: state.activeTab,
          isSearchActive: state.isSearchActive,
          canUseDiscoveryFilters: state.canUseDiscoveryFilters,
          hasActiveFilters: state.filters.hasActiveFilters,
          activeFilterCount: state.filters.activeFilterCount,
          selectedItem: state.selectedItem,
          feed: state.feed,
        ),
      ),
    );
    final CatalogueNotifier notifier = ref.read(catalogueProvider.notifier);
    final CatalogueFeedViewState feed = viewState.feed;
    final SeerrCatalogueItem? selectedItem = viewState.selectedItem;
    final bool isForYouActive =
        viewState.activeTab == CatalogueTab.forYou && !viewState.isSearchActive;

    final Widget bodyContent;
    if (session.isRestoring) {
      bodyContent = const CatalogueSkeletonGridWidget();
    } else if (isForYouActive) {
      bodyContent = Consumer(
        builder: (BuildContext hubContext, WidgetRef hubRef, Widget? hubChild) {
          // WHY: Scope For You rail flag watches strictly to this sub-tree
          // and omit unrelated trailer/cross-link/filter flags so toggling
          // them never rebuilds the For You hub.
          final CatalogueFeatureFlagsState forYouFlags = hubRef.watch(
            catalogueFeatureFlagsProvider.select(
              (CatalogueFeatureFlagsState flagsState) =>
                  CatalogueFeatureFlagsState(
                    isModuleEnabled: flagsState.isModuleEnabled,
                    isTrendingEnabled: flagsState.isTrendingEnabled,
                    isRecommendationsEnabled:
                        flagsState.isRecommendationsEnabled,
                    isWatchlistEnabled: flagsState.isWatchlistEnabled,
                    isRecentRequestsEnabled: flagsState.isRecentRequestsEnabled,
                    isPopularMoviesEnabled: flagsState.isPopularMoviesEnabled,
                    isPopularSeriesEnabled: flagsState.isPopularSeriesEnabled,
                    isUpcomingMoviesEnabled: flagsState.isUpcomingMoviesEnabled,
                    isUpcomingSeriesEnabled: flagsState.isUpcomingSeriesEnabled,
                  ),
            ),
          );
          return CatalogueForYouHubWidget(
            flags: forYouFlags,
            onItemSelected: notifier.selectItem,
            onItemSelectedWithOrigin: _handleSelectForYouItem,
            onSwitchTab: _handleTabSelected,
            onOpenIntegrations: widget.onOpenIntegrations,
            onOpenModulesSettings: widget.onOpenModulesSettings,
            scrollController: _forYouScrollController,
          );
        },
      );
    } else if (feed.isLoadingInitial && feed.items.isEmpty) {
      bodyContent = const CatalogueSkeletonGridWidget();
    } else if (feed.initialError != null && feed.items.isEmpty) {
      bodyContent = CatalogueFeedStatePanelWidget(
        error: feed.initialError,
        isAuthExpired: feed.isAuthExpiredError,
        isSearchActive: viewState.isSearchActive,
        hasActiveFilters: viewState.hasActiveFilters,
        onRetry: notifier.retryInitialLoad,
        onOpenIntegrations: widget.onOpenIntegrations,
        onClearSearch: _handleClearSearch,
        onResetFilters: notifier.resetFilters,
      );
    } else if (feed.items.isEmpty && feed.hasLoadedOnce) {
      bodyContent = CatalogueFeedStatePanelWidget(
        error: null,
        isAuthExpired: false,
        isSearchActive: viewState.isSearchActive,
        hasActiveFilters: viewState.hasActiveFilters,
        onRetry: notifier.retryInitialLoad,
        onOpenIntegrations: widget.onOpenIntegrations,
        onClearSearch: _handleClearSearch,
        onResetFilters: notifier.resetFilters,
      );
    } else {
      bodyContent = CataloguePosterGridWidget(
        items: feed.items,
        selectedItemKey: selectedItem?.compositeKey,
        hasMore: feed.hasMore,
        isLoadingMore: feed.isLoadingMore,
        paginationError: feed.paginationError,
        onItemSelected: notifier.selectItem,
        onLoadNextPage: notifier.loadNextPage,
        onRetryNextPage: notifier.retryNextPage,
        onRefresh: notifier.refresh,
        scrollController: _gridScrollController,
      );
    }

    final AdaptiveDetailPresentationMode detailPresentationMode =
        context.isTvFormFactor
        ? AdaptiveDetailPresentationMode.fullscreen
        : (isForYouActive
              ? AdaptiveDetailPresentationMode.popupAlways
              : AdaptiveDetailPresentationMode.adaptive);

    return AdaptiveExpandableDetailScaffold(
      closeDetailLabel: l10n.catalogueDetailCloseLabel,
      closeDetailTooltip: l10n.catalogueDetailCloseTooltip,
      detailPresentationMode: detailPresentationMode,
      detailOriginGlobalRect:
          detailPresentationMode == AdaptiveDetailPresentationMode.popupAlways
          ? _selectedDetailOriginRect
          : null,
      onCloseDetail: _handleCloseDetail,
      detail: selectedItem != null
          ? CatalogueDetailSlotContainerWidget(
              item: selectedItem,
              onOpenIntegrations: widget.onOpenIntegrations,
            )
          : null,
      master: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CatalogueTopControlBarWidget(
            activeTab: viewState.activeTab,
            searchController: _searchController,
            isSearchActive: viewState.isSearchActive,
            isFiltersFeatureEnabled: flags.isFiltersEnabled,
            canUseDiscoveryFilters: viewState.canUseDiscoveryFilters,
            activeFilterCount: viewState.activeFilterCount,
            isBackInterceptEnabled: selectedItem == null,
            isRefreshing: _isRefreshing,
            onRefresh: () => unawaited(_handleManualRefresh()),
            onTabSelected: _handleTabSelected,
            onSearchChanged: notifier.updateSearchQuery,
            onSearchClear: _handleClearSearch,
            onOpenFilters: _handleOpenFilters,
          ),
          Expanded(child: bodyContent),
        ],
      ),
    );
  }
}
