import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../domain/library_filter_dialog_result.dart';
import '../../domain/library_selected_item.dart';
import '../../domain/library_tab.dart';
import '../../l10n/generated/feature_library_localizations.dart';
import '../providers/library_feature_flags_provider.dart';
import '../providers/library_feed_view_state.dart';
import '../providers/library_jellyfin_session_provider.dart';
import '../providers/library_jellyfin_session_state.dart';
import '../providers/library_movies_tab_state.dart';
import '../providers/library_notifier.dart';
import '../providers/library_series_tab_state.dart';
import '../providers/library_view_state.dart';
import '../widgets/controls/library_top_control_bar_widget.dart';
import '../widgets/detail/library_detail_slot_container_widget.dart';
import '../widgets/filters/library_filter_dialog_widget.dart';
import '../widgets/grid/library_movies_poster_grid_widget.dart';
import '../widgets/grid/library_series_poster_grid_widget.dart';
import '../widgets/recovery/library_connection_recovery_widget.dart';
import '../widgets/recovery/library_feed_state_panel_widget.dart';

/// Root page for Openfin's unified Jellyfin **Library** destination
/// (`module.library`, route `/library`).
///
/// Combines **Movies** and **Series** tabs behind the shared Catalogue-style
/// [LibraryTopControlBarWidget], per-tab preserved scroll positions and filter
/// criteria, shared debounced search with auto-refresh on tab switch,
/// feature-flagged Glass Filter Popup (`section.library.filters`), and an
/// Adaptive Expandable Detail container hosting `UiSlotIds.libraryDetail`.
final class LibraryModulePage extends ConsumerStatefulWidget {
  /// Creates a [LibraryModulePage].
  const LibraryModulePage({
    required this.onOpenIntegrations,
    this.initialOpenItemId,
    this.initialOpenIsSeries = false,
    super.key,
  });

  /// Navigation callback deep-linking to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  /// Optional deep-link Jellyfin item ID (for example from Seerr *Open on
  /// Jellyfin*) to automatically open inside `UiSlotIds.libraryDetail`.
  final String? initialOpenItemId;

  /// Whether [initialOpenItemId] identifies a TV series (`true`) or a movie
  /// (`false`).
  final bool initialOpenIsSeries;

  @override
  ConsumerState<LibraryModulePage> createState() => _LibraryModulePageState();
}

final class _LibraryModulePageState extends ConsumerState<LibraryModulePage> {
  late final TextEditingController _searchController;
  late final ScrollController _moviesScrollController;
  late final ScrollController _seriesScrollController;
  bool _isFilterDialogOpen = false;
  bool _isRefreshing = false;
  String? _lastAppliedDeepLinkKey;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _moviesScrollController = ScrollController();
    _seriesScrollController = ScrollController();
    _scheduleInitialDeepLinkSelection();
  }

  @override
  void didUpdateWidget(covariant LibraryModulePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialOpenItemId != widget.initialOpenItemId ||
        oldWidget.initialOpenIsSeries != widget.initialOpenIsSeries) {
      _scheduleInitialDeepLinkSelection();
    }
  }

  void _scheduleInitialDeepLinkSelection() {
    final String? itemId = widget.initialOpenItemId?.trim();
    if (itemId == null || itemId.isEmpty) {
      return;
    }
    final String deepLinkKey =
        '${widget.initialOpenIsSeries ? 'tv' : 'movie'}:$itemId';
    if (_lastAppliedDeepLinkKey == deepLinkKey) {
      return;
    }
    _lastAppliedDeepLinkKey = deepLinkKey;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ref
          .read(libraryProvider.notifier)
          .selectExternalItem(
            itemId: itemId,
            isSeries: widget.initialOpenIsSeries,
          );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _moviesScrollController.dispose();
    _seriesScrollController.dispose();
    super.dispose();
  }

  Future<void> _handleOpenFilters() async {
    final LibraryViewState currentState = ref.read(libraryProvider);
    final LibraryNotifier notifier = ref.read(libraryProvider.notifier);

    _isFilterDialogOpen = true;
    if (currentState.activeTab == LibraryTab.movies) {
      final LibraryMoviesTabState tab = currentState.moviesTab;
      final String expectedScopeKey = tab.libraries.length == 1
          ? tab.libraries.first.id
          : (tab.selectedLibraryId ?? '');
      final bool shouldLoadInitialGenres =
          tab.genresLoadedForLibraryKey != expectedScopeKey;

      final LibraryFilterDialogResult<JellyfinMovieFilterCriteria>? result =
          await LibraryFilterDialogWidget.showForMovies(
            context: context,
            libraries: tab.libraries,
            initialLibraryId: tab.selectedLibraryId,
            initialCriteria: tab.filters,
            initialGenres: tab.genres,
            shouldLoadInitialGenres: shouldLoadInitialGenres,
            onLoadGenresForLibrary: (String? libraryId) async {
              final CollectionResult<JellyfinMovieGenre> genresResult =
                  await notifier.fetchMovieGenresForScope(libraryId: libraryId);
              if (genresResult.isFailure) {
                return null;
              }
              return <({String id, String name})>[
                for (final JellyfinMovieGenre genre in genresResult.items)
                  (id: genre.id, name: genre.name),
              ];
            },
          );
      _isFilterDialogOpen = false;

      if (!mounted || result == null) {
        return;
      }

      if (_moviesScrollController.hasClients) {
        _moviesScrollController.jumpTo(0.0);
      }
      await notifier.applyMovieFilters(
        selectedLibraryId: result.selectedLibraryId,
        criteria: result.criteria,
      );
      return;
    }

    final LibrarySeriesTabState tab = currentState.seriesTab;
    final String expectedScopeKey = tab.libraries.length == 1
        ? tab.libraries.first.id
        : (tab.selectedLibraryId ?? '');
    final bool shouldLoadInitialGenres =
        tab.genresLoadedForLibraryKey != expectedScopeKey;

    final LibraryFilterDialogResult<JellyfinSeriesFilterCriteria>? result =
        await LibraryFilterDialogWidget.showForSeries(
          context: context,
          libraries: tab.libraries,
          initialLibraryId: tab.selectedLibraryId,
          initialCriteria: tab.filters,
          initialGenres: tab.genres,
          shouldLoadInitialGenres: shouldLoadInitialGenres,
          onLoadGenresForLibrary: (String? libraryId) async {
            final CollectionResult<JellyfinSeriesGenre> genresResult =
                await notifier.fetchSeriesGenresForScope(libraryId: libraryId);
            if (genresResult.isFailure) {
              return null;
            }
            return <({String id, String name})>[
              for (final JellyfinSeriesGenre genre in genresResult.items)
                (id: genre.id, name: genre.name),
            ];
          },
        );
    _isFilterDialogOpen = false;

    if (!mounted || result == null) {
      return;
    }

    if (_seriesScrollController.hasClients) {
      _seriesScrollController.jumpTo(0.0);
    }
    await notifier.applySeriesFilters(
      selectedLibraryId: result.selectedLibraryId,
      criteria: result.criteria,
    );
  }

  void _handleClearSearch() {
    _searchController.clear();
    ref.read(libraryProvider.notifier).clearSearch();
  }

  Future<void> _handleManualRefresh() async {
    if (_isRefreshing) {
      return;
    }
    setState(() {
      _isRefreshing = true;
    });
    try {
      await ref.read(libraryProvider.notifier).refreshActiveTab();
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
      libraryFeatureFlagsProvider.select(
        (
          ({
            bool isModuleEnabled,
            bool isFiltersEnabled,
            bool isPlayerEnabled,
            bool isDetailTrailersEnabled,
            bool isBackgroundTrailerAutoplayEnabled,
            bool isDetailCreditsEnabled,
          })
          flagsState,
        ) => (
          isModuleEnabled: flagsState.isModuleEnabled,
          isFiltersEnabled: flagsState.isFiltersEnabled,
        ),
      ),
    );

    // Dismiss any open Glass Filter Popup immediately if
    // `section.library.filters` is toggled OFF live in Settings.
    ref.listen<bool>(
      libraryFeatureFlagsProvider.select(
        (
          ({
            bool isModuleEnabled,
            bool isFiltersEnabled,
            bool isPlayerEnabled,
            bool isDetailTrailersEnabled,
            bool isBackgroundTrailerAutoplayEnabled,
            bool isDetailCreditsEnabled,
          })
          flagsState,
        ) => flagsState.isFiltersEnabled,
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

    final LibraryJellyfinSessionState session = ref.watch(
      libraryJellyfinSessionProvider,
    );
    if (!session.isRestoring && !session.hasUsableCredentials) {
      return LibraryConnectionRecoveryWidget(
        onOpenIntegrations: widget.onOpenIntegrations,
        isVpnSetupRequired: session.isVpnSetupRequired,
        isVpnDisconnected: session.isVpnDisconnected,
        isMissingActiveModeUrl: session.isMissingActiveModeUrl,
      );
    }

    final FeatureLibraryLocalizations l10n = FeatureLibraryLocalizations.of(
      context,
    );
    // WHY: Exclude raw search-query string edits (after search becomes active),
    // background genre fetches, and inactive-tab mutations from page-level
    // rebuilds.
    final ({
      LibraryTab activeTab,
      bool isSearchActive,
      int activeTabFilterCount,
      LibrarySelectedItem? activeSelectedItem,
      LibraryFeedViewState<JellyfinMovieItem> moviesFeed,
      bool moviesHasNoLibraries,
      bool moviesHasActiveFilters,
      String? selectedMovieId,
      LibraryFeedViewState<JellyfinSeriesItem> seriesFeed,
      bool seriesHasNoLibraries,
      bool seriesHasActiveFilters,
      String? selectedSeriesId,
    })
    viewState = ref.watch(
      libraryProvider.select(
        (LibraryViewState state) => (
          activeTab: state.activeTab,
          isSearchActive: state.isSearchActive,
          activeTabFilterCount: state.activeTabFilterCount,
          activeSelectedItem: state.activeSelectedItem,
          moviesFeed: state.moviesTab.feed,
          moviesHasNoLibraries: state.moviesTab.hasNoLibraries,
          moviesHasActiveFilters: state.moviesTab.hasActiveFilters,
          selectedMovieId: state.moviesTab.selectedMovie?.id,
          seriesFeed: state.seriesTab.feed,
          seriesHasNoLibraries: state.seriesTab.hasNoLibraries,
          seriesHasActiveFilters: state.seriesTab.hasActiveFilters,
          selectedSeriesId: state.seriesTab.selectedSeries?.id,
        ),
      ),
    );
    final LibraryNotifier notifier = ref.read(libraryProvider.notifier);
    final LibrarySelectedItem? selectedItem = viewState.activeSelectedItem;

    final Widget bodyContent;
    if (viewState.activeTab == LibraryTab.movies) {
      final LibraryFeedViewState<JellyfinMovieItem> feed = viewState.moviesFeed;
      if (session.isRestoring ||
          (feed.isLoadingInitial && feed.items.isEmpty)) {
        bodyContent = const FullBleedMediaPosterSkeletonGridWidget(
          key: ValueKey<String>('library_skeleton_grid'),
        );
      } else if ((feed.initialError != null && feed.items.isEmpty) ||
          viewState.moviesHasNoLibraries ||
          (feed.items.isEmpty && feed.hasLoadedOnce)) {
        bodyContent = LibraryFeedStatePanelWidget(
          activeTab: LibraryTab.movies,
          error: feed.initialError,
          isAuthExpired: feed.isAuthExpiredError,
          hasNoLibraries: viewState.moviesHasNoLibraries,
          isSearchActive: viewState.isSearchActive,
          hasActiveFilters:
              flags.isFiltersEnabled && viewState.moviesHasActiveFilters,
          onRetry: notifier.retryInitialLoad,
          onOpenIntegrations: widget.onOpenIntegrations,
          onClearSearch: _handleClearSearch,
          onResetFilters: notifier.resetActiveTabFilters,
        );
      } else {
        bodyContent = LibraryMoviesPosterGridWidget(
          movies: feed.items,
          selectedMovieId: viewState.selectedMovieId,
          hasMore: feed.hasMore,
          isLoadingMore: feed.isLoadingMore,
          paginationError: feed.paginationError,
          onMovieSelected: notifier.selectMovie,
          onLoadNextPage: notifier.loadNextPage,
          onRetryNextPage: notifier.retryNextPage,
          onRefresh: notifier.refreshActiveTab,
          scrollController: _moviesScrollController,
        );
      }
    } else {
      final LibraryFeedViewState<JellyfinSeriesItem> feed =
          viewState.seriesFeed;
      if (session.isRestoring ||
          (feed.isLoadingInitial && feed.items.isEmpty)) {
        bodyContent = const FullBleedMediaPosterSkeletonGridWidget(
          key: ValueKey<String>('library_skeleton_grid'),
        );
      } else if ((feed.initialError != null && feed.items.isEmpty) ||
          viewState.seriesHasNoLibraries ||
          (feed.items.isEmpty && feed.hasLoadedOnce)) {
        bodyContent = LibraryFeedStatePanelWidget(
          activeTab: LibraryTab.series,
          error: feed.initialError,
          isAuthExpired: feed.isAuthExpiredError,
          hasNoLibraries: viewState.seriesHasNoLibraries,
          isSearchActive: viewState.isSearchActive,
          hasActiveFilters:
              flags.isFiltersEnabled && viewState.seriesHasActiveFilters,
          onRetry: notifier.retryInitialLoad,
          onOpenIntegrations: widget.onOpenIntegrations,
          onClearSearch: _handleClearSearch,
          onResetFilters: notifier.resetActiveTabFilters,
        );
      } else {
        bodyContent = LibrarySeriesPosterGridWidget(
          seriesList: feed.items,
          selectedSeriesId: viewState.selectedSeriesId,
          hasMore: feed.hasMore,
          isLoadingMore: feed.isLoadingMore,
          paginationError: feed.paginationError,
          onSeriesSelected: notifier.selectSeries,
          onLoadNextPage: notifier.loadNextPage,
          onRetryNextPage: notifier.retryNextPage,
          onRefresh: notifier.refreshActiveTab,
          scrollController: _seriesScrollController,
        );
      }
    }

    return AdaptiveExpandableDetailScaffold(
      closeDetailLabel: l10n.libraryDetailCloseLabel,
      closeDetailTooltip: l10n.libraryDetailCloseTooltip,
      detailPresentationMode: context.isTvFormFactor
          ? AdaptiveDetailPresentationMode.fullscreen
          : AdaptiveDetailPresentationMode.adaptive,
      onCloseDetail: notifier.clearActiveSelection,
      detail: selectedItem != null
          ? LibraryDetailSlotContainerWidget(
              selectedItem: selectedItem,
              onOpenIntegrations: widget.onOpenIntegrations,
            )
          : null,
      master: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LibraryTopControlBarWidget(
            activeTab: viewState.activeTab,
            searchController: _searchController,
            isSearchActive: viewState.isSearchActive,
            isFiltersFeatureEnabled: flags.isFiltersEnabled,
            activeFilterCount: viewState.activeTabFilterCount,
            isBackInterceptEnabled: selectedItem == null,
            isRefreshing: _isRefreshing,
            onRefresh: () => unawaited(_handleManualRefresh()),
            onTabSelected: notifier.selectTab,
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
