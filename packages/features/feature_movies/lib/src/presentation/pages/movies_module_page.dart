import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/feature_movies_localizations.dart';
import '../providers/movies_feature_flags_provider.dart';
import '../providers/movies_feed_view_state.dart';
import '../providers/movies_jellyfin_session_provider.dart';
import '../providers/movies_jellyfin_session_state.dart';
import '../providers/movies_notifier.dart';
import '../providers/movies_view_state.dart';
import '../widgets/controls/movies_top_control_bar_widget.dart';
import '../widgets/detail/movies_detail_slot_container_widget.dart';
import '../widgets/filters/movies_filter_dialog_widget.dart';
import '../widgets/grid/movies_poster_grid_widget.dart';
import '../widgets/recovery/movies_connection_recovery_widget.dart';
import '../widgets/recovery/movies_feed_state_panel_widget.dart';

/// Root page for Openfin's Jellyfin **Movies** destination (`module.movies`).
///
/// Renders a full-width adaptive `2:3` poster grid with a library pill
/// selector (or discrete single-library header), feature-flagged Glass Filter
/// Popup, debounced search combined natively with Jellyfin filters, infinite
/// scroll, pull-to-refresh, and an Adaptive Expandable Detail container
/// hosting `UiSlotIds.moviesDetail`.
final class MoviesModulePage extends ConsumerStatefulWidget {
  /// Creates a [MoviesModulePage].
  const MoviesModulePage({required this.onOpenIntegrations, super.key});

  /// Navigation callback deep-linking to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  @override
  ConsumerState<MoviesModulePage> createState() => _MoviesModulePageState();
}

final class _MoviesModulePageState extends ConsumerState<MoviesModulePage> {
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
    final MoviesViewState currentState = ref.read(moviesProvider);
    _isFilterDialogOpen = true;
    final JellyfinMovieFilterCriteria? updatedCriteria =
        await MoviesFilterDialogWidget.show(
          context: context,
          initialCriteria: currentState.filters,
        );
    _isFilterDialogOpen = false;

    if (!mounted || updatedCriteria == null) {
      return;
    }

    await ref.read(moviesProvider.notifier).applyFilters(updatedCriteria);
  }

  void _handleSelectLibrary(String? libraryId) {
    if (_gridScrollController.hasClients) {
      _gridScrollController.jumpTo(0.0);
    }
    ref.read(moviesProvider.notifier).selectLibrary(libraryId);
  }

  void _handleClearSearch() {
    _searchController.clear();
    ref.read(moviesProvider.notifier).clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    final ({bool isModuleEnabled, bool isFiltersEnabled}) flags = ref.watch(
      moviesFeatureFlagsProvider,
    );

    // Dismiss any open Glass Filter Popup immediately if
    // `section.movies.filters` is toggled OFF live in Settings.
    ref.listen<({bool isModuleEnabled, bool isFiltersEnabled})>(
      moviesFeatureFlagsProvider,
      (previous, next) {
        if (_isFilterDialogOpen && !next.isFiltersEnabled && mounted) {
          Navigator.of(context).maybePop();
        }
      },
    );

    if (!flags.isModuleEnabled) {
      return const SizedBox.shrink();
    }

    final MoviesJellyfinSessionState session = ref.watch(
      moviesJellyfinSessionProvider,
    );
    if (!session.isRestoring && !session.hasUsableCredentials) {
      return MoviesConnectionRecoveryWidget(
        onOpenIntegrations: widget.onOpenIntegrations,
      );
    }

    final FeatureMoviesLocalizations l10n = FeatureMoviesLocalizations.of(
      context,
    );
    final MoviesViewState viewState = ref.watch(moviesProvider);
    final MoviesNotifier notifier = ref.read(moviesProvider.notifier);
    final MoviesFeedViewState feed = viewState.feed;
    final JellyfinMovieItem? selectedMovie = viewState.selectedMovie;

    final Widget bodyContent;
    if (session.isRestoring || (feed.isLoadingInitial && feed.items.isEmpty)) {
      bodyContent = const FullBleedMediaPosterSkeletonGridWidget(
        key: ValueKey<String>('movies_skeleton_grid'),
      );
    } else if (feed.initialError != null && feed.items.isEmpty) {
      bodyContent = MoviesFeedStatePanelWidget(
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
      bodyContent = MoviesFeedStatePanelWidget(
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
      bodyContent = MoviesPosterGridWidget(
        movies: feed.items,
        selectedMovieId: selectedMovie?.id,
        hasMore: feed.hasMore,
        isLoadingMore: feed.isLoadingMore,
        paginationError: feed.paginationError,
        onMovieSelected: notifier.selectMovie,
        onLoadNextPage: notifier.loadNextPage,
        onRetryNextPage: notifier.retryNextPage,
        onRefresh: notifier.refresh,
        scrollController: _gridScrollController,
      );
    }

    return AdaptiveExpandableDetailScaffold(
      detailTitle: selectedMovie?.title,
      closeDetailLabel: l10n.moviesDetailCloseLabel,
      closeDetailTooltip: l10n.moviesDetailCloseTooltip,
      onCloseDetail: notifier.clearSelection,
      detail: selectedMovie != null
          ? MoviesDetailSlotContainerWidget(movie: selectedMovie)
          : null,
      master: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          MoviesTopControlBarWidget(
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
