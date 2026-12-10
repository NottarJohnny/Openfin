import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/feature_series_localizations.dart';
import '../providers/series_feature_flags_provider.dart';
import '../providers/series_feed_view_state.dart';
import '../providers/series_jellyfin_session_provider.dart';
import '../providers/series_jellyfin_session_state.dart';
import '../providers/series_notifier.dart';
import '../providers/series_view_state.dart';
import '../widgets/controls/series_top_control_bar_widget.dart';
import '../widgets/detail/series_detail_slot_container_widget.dart';
import '../widgets/filters/series_filter_dialog_widget.dart';
import '../widgets/grid/series_poster_grid_widget.dart';
import '../widgets/recovery/series_connection_recovery_widget.dart';
import '../widgets/recovery/series_feed_state_panel_widget.dart';

/// Root page for Openfin's Jellyfin **Series** destination (`module.series`).
///
/// Renders a full-width adaptive `2:3` poster grid with a TV library pill
/// selector (or discrete single-library header), feature-flagged Glass Filter
/// Popup, debounced search combined natively with Jellyfin filters, infinite
/// scroll, pull-to-refresh, and an Adaptive Expandable Detail container
/// hosting `UiSlotIds.seriesDetail`.
final class SeriesModulePage extends ConsumerStatefulWidget {
  /// Creates a [SeriesModulePage].
  const SeriesModulePage({required this.onOpenIntegrations, super.key});

  /// Navigation callback deep-linking to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  @override
  ConsumerState<SeriesModulePage> createState() => _SeriesModulePageState();
}

final class _SeriesModulePageState extends ConsumerState<SeriesModulePage> {
  late final TextEditingController _searchController;
  late final ScrollController _gridScrollController;
  bool _isFilterDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _gridScrollController = ScrollController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _gridScrollController.dispose();
    super.dispose();
  }

  Future<void> _handleOpenFilters() async {
    final SeriesViewState currentState = ref.read(seriesProvider);
    _isFilterDialogOpen = true;
    final JellyfinSeriesFilterCriteria? updatedCriteria =
        await SeriesFilterDialogWidget.show(
          context: context,
          initialCriteria: currentState.filters,
        );
    _isFilterDialogOpen = false;

    if (!mounted || updatedCriteria == null) {
      return;
    }

    await ref.read(seriesProvider.notifier).applyFilters(updatedCriteria);
  }

  void _handleSelectLibrary(String? libraryId) {
    if (_gridScrollController.hasClients) {
      _gridScrollController.jumpTo(0.0);
    }
    ref.read(seriesProvider.notifier).selectLibrary(libraryId);
  }

  void _handleClearSearch() {
    _searchController.clear();
    ref.read(seriesProvider.notifier).clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    final ({bool isModuleEnabled, bool isFiltersEnabled}) flags = ref.watch(
      seriesFeatureFlagsProvider,
    );

    // Dismiss any open Glass Filter Popup immediately if
    // `section.series.filters` is toggled OFF live in Settings.
    ref.listen<({bool isModuleEnabled, bool isFiltersEnabled})>(
      seriesFeatureFlagsProvider,
      (previous, next) {
        if (_isFilterDialogOpen && !next.isFiltersEnabled && mounted) {
          Navigator.of(context).maybePop();
        }
      },
    );

    if (!flags.isModuleEnabled) {
      return const SizedBox.shrink();
    }

    final SeriesJellyfinSessionState session = ref.watch(
      seriesJellyfinSessionProvider,
    );
    if (!session.isRestoring && !session.hasUsableCredentials) {
      return SeriesConnectionRecoveryWidget(
        onOpenIntegrations: widget.onOpenIntegrations,
      );
    }

    final FeatureSeriesLocalizations l10n = FeatureSeriesLocalizations.of(
      context,
    );
    final SeriesViewState viewState = ref.watch(seriesProvider);
    final SeriesNotifier notifier = ref.read(seriesProvider.notifier);
    final SeriesFeedViewState feed = viewState.feed;
    final JellyfinSeriesItem? selectedSeries = viewState.selectedSeries;

    final Widget bodyContent;
    if (session.isRestoring || (feed.isLoadingInitial && feed.items.isEmpty)) {
      bodyContent = const FullBleedMediaPosterSkeletonGridWidget(
        key: ValueKey<String>('series_skeleton_grid'),
      );
    } else if (feed.initialError != null && feed.items.isEmpty) {
      bodyContent = SeriesFeedStatePanelWidget(
        error: feed.initialError,
        isAuthExpired: feed.isAuthExpiredError,
        isSearchActive: viewState.isSearchActive,
        hasActiveFilters: viewState.filters.hasActiveFilters,
        onRetry: notifier.retryInitialLoad,
        onOpenIntegrations: widget.onOpenIntegrations,
        onClearSearch: _handleClearSearch,
        onResetFilters: notifier.resetFilters,
      );
    } else if (feed.items.isEmpty && feed.hasLoadedOnce) {
      bodyContent = SeriesFeedStatePanelWidget(
        error: null,
        isAuthExpired: false,
        isSearchActive: viewState.isSearchActive,
        hasActiveFilters: viewState.filters.hasActiveFilters,
        onRetry: notifier.retryInitialLoad,
        onOpenIntegrations: widget.onOpenIntegrations,
        onClearSearch: _handleClearSearch,
        onResetFilters: notifier.resetFilters,
      );
    } else {
      bodyContent = SeriesPosterGridWidget(
        seriesList: feed.items,
        selectedSeriesId: selectedSeries?.id,
        hasMore: feed.hasMore,
        isLoadingMore: feed.isLoadingMore,
        paginationError: feed.paginationError,
        onSeriesSelected: notifier.selectSeries,
        onLoadNextPage: notifier.loadNextPage,
        onRetryNextPage: notifier.retryNextPage,
        onRefresh: notifier.refresh,
        scrollController: _gridScrollController,
      );
    }

    return AdaptiveExpandableDetailScaffold(
      detailTitle: selectedSeries?.title,
      closeDetailLabel: l10n.seriesDetailCloseLabel,
      closeDetailTooltip: l10n.seriesDetailCloseTooltip,
      onCloseDetail: notifier.clearSelection,
      detail: selectedSeries != null
          ? SeriesDetailSlotContainerWidget(series: selectedSeries)
          : null,
      master: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SeriesTopControlBarWidget(
            libraries: viewState.libraries,
            selectedLibraryId: viewState.selectedLibraryId,
            searchController: _searchController,
            isSearchActive: viewState.isSearchActive,
            isFiltersFeatureEnabled: flags.isFiltersEnabled,
            activeFilterCount: viewState.filters.activeFilterCount,
            onLibrarySelected: _handleSelectLibrary,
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
