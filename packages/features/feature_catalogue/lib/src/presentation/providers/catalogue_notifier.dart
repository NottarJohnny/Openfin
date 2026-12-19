import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/catalogue_feature_flags_state.dart';
import '../../domain/catalogue_tab.dart';
import 'catalogue_feature_flags_provider.dart';
import 'catalogue_feed_view_state.dart';
import 'catalogue_seerr_session_provider.dart';
import 'catalogue_seerr_session_state.dart';
import 'catalogue_view_state.dart';
import 'seerr_catalogue_service_provider.dart';

/// Riverpod notifier orchestrating Catalogue tabs, debounced tab-scoped search,
/// core Seerr/TMDB filters, localized genre fetching, infinite pagination,
/// pull-to-refresh, and live feature-flag / locale reactions.
final class CatalogueNotifier extends Notifier<CatalogueViewState> {
  /// Debounce duration applied to search bar typing (~350ms).
  static const Duration searchDebounceDuration = Duration(milliseconds: 350);

  Timer? _searchDebounceTimer;
  int _feedRequestGeneration = 0;
  int _genreRequestGeneration = 0;
  bool _isInitialized = false;

  @override
  CatalogueViewState build() {
    final CatalogueSeerrSessionState session = ref.watch(
      catalogueSeerrSessionProvider,
    );
    // WHY: Watch strictly module + filters flags so toggling individual For You
    // rails, cross-link, or detail trailer flags never restarts the Catalogue
    // Movies/Series feed or cancels in-flight requests.
    final ({bool isModuleEnabled, bool isFiltersEnabled}) flags = ref.watch(
      catalogueFeatureFlagsProvider.select(
        (CatalogueFeatureFlagsState flagsState) => (
          isModuleEnabled: flagsState.isModuleEnabled,
          isFiltersEnabled: flagsState.isFiltersEnabled,
        ),
      ),
    );

    ref.onDispose(() {
      _searchDebounceTimer?.cancel();
    });

    final CatalogueViewState previousState = _isInitialized
        ? state
        : CatalogueViewState(activeLanguageCode: session.languageCode);
    _isInitialized = true;

    // WHY: When `section.catalogue.filters` is disabled live in Settings, clear
    // any active discovery filters back to defaults so the user is never
    // trapped in an uneditable filtered state.
    final SeerrCatalogueFilterCriteria effectiveFilters = flags.isFiltersEnabled
        ? previousState.filters
        : SeerrCatalogueFilterCriteria.defaults;

    final CatalogueViewState nextState = previousState.copyWith(
      filters: effectiveFilters,
      activeLanguageCode: session.languageCode,
    );

    if (!flags.isModuleEnabled || !session.hasUsableCredentials) {
      // Strictly trigger zero Seerr network requests when the module flag is
      // off or Seerr is unconfigured.
      _feedRequestGeneration += 1;
      _genreRequestGeneration += 1;
      return nextState.copyWith(
        feed: CatalogueFeedViewState.initial,
        genres: const <SeerrGenre>[],
        isLoadingGenres: false,
        genreLoadFailed: false,
        clearSelectedItem: true,
      );
    }

    // Schedule initial or reactive reload after build completes so state
    // mutations never run synchronously during provider build.
    Future<void>.microtask(() {
      if (!ref.mounted) {
        return;
      }
      _loadFeed(page: 1, isRefresh: false);
      if (flags.isFiltersEnabled && state.activeTab.supportsDiscoveryFilters) {
        _loadGenresForActiveTab();
      }
    });

    return nextState;
  }

  /// Switches the active Top Control Bar tab (`Movies`, `Series`, `For You`).
  ///
  /// When switching between Movies and Series with a genre selected, resets
  /// `genreId` automatically because TMDB movie and TV genre IDs differ, while
  /// keeping shared filters intact.
  Future<void> selectTab(CatalogueTab tab) async {
    if (state.activeTab == tab) {
      return;
    }

    final bool shouldResetGenre =
        state.activeTab.supportsDiscoveryFilters &&
        tab.supportsDiscoveryFilters &&
        state.filters.genreId != null;

    state = state.copyWith(
      activeTab: tab,
      filters: shouldResetGenre ? state.filters.withoutGenre() : state.filters,
      genres: tab.supportsDiscoveryFilters
          ? const <SeerrGenre>[]
          : state.genres,
      genreLoadFailed: false,
    );

    final CatalogueFeatureFlagsState flags = ref.read(
      catalogueFeatureFlagsProvider,
    );

    await _loadFeed(page: 1, isRefresh: false);
    if (flags.isFiltersEnabled && tab.supportsDiscoveryFilters) {
      await _loadGenresForActiveTab();
    }
  }

  /// Updates the search bar text and schedules a debounced (~350ms) tab-scoped
  /// Seerr search request.
  void updateSearchQuery(String rawQuery) {
    state = state.copyWith(searchQuery: rawQuery);
    _searchDebounceTimer?.cancel();

    final String trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      _loadFeed(page: 1, isRefresh: false);
      return;
    }

    _searchDebounceTimer = Timer(searchDebounceDuration, () {
      if (!ref.mounted) {
        return;
      }
      _loadFeed(page: 1, isRefresh: false);
    });
  }

  /// Immediately clears the active search query and restores discovery mode.
  Future<void> clearSearch() async {
    _searchDebounceTimer?.cancel();
    if (state.searchQuery.isEmpty) {
      return;
    }
    state = state.copyWith(searchQuery: '');
    await _loadFeed(page: 1, isRefresh: false);
  }

  /// Applies validated discovery sort & filter criteria and reloads page 1.
  Future<void> applyFilters(SeerrCatalogueFilterCriteria nextFilters) async {
    state = state.copyWith(filters: nextFilters);
    await _loadFeed(page: 1, isRefresh: false);
  }

  /// Resets all discovery filters back to defaults (`popularity.desc`) and
  /// reloads page 1.
  Future<void> resetFilters() async {
    if (state.filters.isDefault) {
      return;
    }
    state = state.copyWith(filters: SeerrCatalogueFilterCriteria.defaults);
    await _loadFeed(page: 1, isRefresh: false);
  }

  /// Selects an item to inspect in the Adaptive Detail pane or popup.
  void selectItem(SeerrCatalogueItem item) {
    state = state.copyWith(selectedItem: item);
  }

  /// Dismisses the Adaptive Detail pane or popup back to the full-width grid.
  void clearSelection() {
    if (state.selectedItem == null) {
      return;
    }
    state = state.copyWith(clearSelectedItem: true);
  }

  /// Pull-to-refresh reload of page 1 for the active view.
  Future<void> refresh() async {
    await _loadFeed(page: 1, isRefresh: true);
  }

  /// Retries an initial page-1 load failure.
  Future<void> retryInitialLoad() async {
    await _loadFeed(page: 1, isRefresh: false);
  }

  /// Loads the next page (`currentPage + 1`) for infinite scroll.
  Future<void> loadNextPage() async {
    final CatalogueFeedViewState currentFeed = state.feed;
    if (currentFeed.isLoadingInitial ||
        currentFeed.isLoadingMore ||
        !currentFeed.hasMore ||
        currentFeed.paginationError != null) {
      return;
    }
    await _loadFeed(page: currentFeed.currentPage + 1, isRefresh: false);
  }

  /// Non-destructively retries loading page `currentPage + 1` after a
  /// pagination failure while keeping existing items visible.
  Future<void> retryNextPage() async {
    final CatalogueFeedViewState currentFeed = state.feed;
    if (currentFeed.isLoadingInitial || currentFeed.isLoadingMore) {
      return;
    }
    await _loadFeed(page: currentFeed.currentPage + 1, isRefresh: false);
  }

  /// Reloads localized genres for the active discovery tab.
  Future<void> reloadGenres() async {
    await _loadGenresForActiveTab();
  }

  Future<void> _loadFeed({required int page, required bool isRefresh}) async {
    final CatalogueSeerrSessionState session = ref.read(
      catalogueSeerrSessionProvider,
    );
    final CatalogueFeatureFlagsState flags = ref.read(
      catalogueFeatureFlagsProvider,
    );

    if (!flags.isModuleEnabled || !session.hasUsableCredentials) {
      return;
    }

    // WHY: When on the For You tab without an active search query, all 8
    // discovery rails (including Trending) are fetched independently by
    // `catalogueForYouRailProvider`. Returning early avoids duplicate
    // `/api/v1/discover/trending` traffic while preserving cross-media search
    // on the For You tab.
    if (state.activeTab == CatalogueTab.forYou && !state.isSearchActive) {
      state = state.copyWith(feed: CatalogueFeedViewState(hasLoadedOnce: true));
      return;
    }

    final int requestGeneration = ++_feedRequestGeneration;
    final bool isInitialPage = page == 1;

    if (isInitialPage) {
      state = state.copyWith(
        feed: state.feed.copyWith(
          isLoadingInitial: !isRefresh,
          isRefreshing: isRefresh,
          isLoadingMore: false,
          clearInitialError: true,
          clearInitialErrorStatus: true,
          clearPaginationError: true,
        ),
      );
    } else {
      state = state.copyWith(
        feed: state.feed.copyWith(
          isLoadingMore: true,
          clearPaginationError: true,
        ),
      );
    }

    final SeerrCatalogueService catalogueService = ref.read(
      seerrCatalogueServiceProvider,
    );
    final CollectionResult<SeerrCatalogueItem> result;

    if (state.isSearchActive) {
      result = await catalogueService.searchMedia(
        SearchSeerrCatalogueRequest(
          serverUrl: session.serverUrl!,
          sessionCredential: session.sessionCredential!,
          query: state.searchQuery.trim(),
          languageCode: session.languageCode,
          mediaTypeFilter: state.activeTab.mediaType,
          page: page,
        ),
      );
    } else if (state.activeTab == CatalogueTab.forYou) {
      result = await catalogueService.getTrending(
        GetSeerrTrendingRequest(
          serverUrl: session.serverUrl!,
          sessionCredential: session.sessionCredential!,
          languageCode: session.languageCode,
          page: page,
        ),
      );
    } else {
      result = await catalogueService.discoverMedia(
        DiscoverSeerrCatalogueRequest(
          serverUrl: session.serverUrl!,
          sessionCredential: session.sessionCredential!,
          mediaType: state.activeTab.mediaType!,
          languageCode: session.languageCode,
          filters: flags.isFiltersEnabled
              ? state.filters
              : SeerrCatalogueFilterCriteria.defaults,
          page: page,
        ),
      );
    }

    if (!ref.mounted || requestGeneration != _feedRequestGeneration) {
      return;
    }

    if (result.isFailure) {
      if (isInitialPage) {
        state = state.copyWith(
          feed: state.feed.copyWith(
            items: isRefresh ? state.feed.items : const <SeerrCatalogueItem>[],
            isLoadingInitial: false,
            isRefreshing: false,
            isLoadingMore: false,
            initialError: result.error,
            initialErrorStatus: result.status,
            hasLoadedOnce: true,
          ),
        );
      } else {
        state = state.copyWith(
          feed: state.feed.copyWith(
            isLoadingMore: false,
            paginationError: result.error,
          ),
        );
      }
      return;
    }

    final List<SeerrCatalogueItem> nextItems = isInitialPage
        ? result.items
        : _appendUniqueItems(state.feed.items, result.items);

    state = state.copyWith(
      feed: CatalogueFeedViewState(
        items: nextItems,
        currentPage: result.page ?? page,
        hasMore: result.hasMore,
        hasLoadedOnce: true,
      ),
    );
  }

  Future<void> _loadGenresForActiveTab() async {
    final SeerrMediaType? activeMediaType = state.activeTab.mediaType;
    final CatalogueSeerrSessionState session = ref.read(
      catalogueSeerrSessionProvider,
    );
    final CatalogueFeatureFlagsState flags = ref.read(
      catalogueFeatureFlagsProvider,
    );

    if (activeMediaType == null ||
        !flags.isModuleEnabled ||
        !flags.isFiltersEnabled ||
        !session.hasUsableCredentials) {
      return;
    }

    final int requestGeneration = ++_genreRequestGeneration;
    state = state.copyWith(isLoadingGenres: true, genreLoadFailed: false);

    final SeerrCatalogueService catalogueService = ref.read(
      seerrCatalogueServiceProvider,
    );
    final CollectionResult<SeerrGenre> result = await catalogueService
        .getGenres(
          GetSeerrGenresRequest(
            serverUrl: session.serverUrl!,
            sessionCredential: session.sessionCredential!,
            mediaType: activeMediaType,
            languageCode: session.languageCode,
          ),
        );

    if (!ref.mounted || requestGeneration != _genreRequestGeneration) {
      return;
    }

    if (result.isFailure) {
      state = state.copyWith(isLoadingGenres: false, genreLoadFailed: true);
      return;
    }

    state = state.copyWith(
      genres: result.items,
      isLoadingGenres: false,
      genreLoadFailed: false,
    );
  }

  List<SeerrCatalogueItem> _appendUniqueItems(
    List<SeerrCatalogueItem> existingItems,
    List<SeerrCatalogueItem> incomingItems,
  ) {
    final Set<String> seenKeys = <String>{
      for (final SeerrCatalogueItem item in existingItems) item.compositeKey,
    };
    final List<SeerrCatalogueItem> merged = List<SeerrCatalogueItem>.of(
      existingItems,
    );
    for (final SeerrCatalogueItem candidate in incomingItems) {
      if (seenKeys.add(candidate.compositeKey)) {
        merged.add(candidate);
      }
    }
    return merged;
  }
}

/// Primary Riverpod provider exposing [CatalogueViewState] and its
/// [CatalogueNotifier] controller.
final NotifierProvider<CatalogueNotifier, CatalogueViewState>
catalogueProvider = NotifierProvider<CatalogueNotifier, CatalogueViewState>(
  CatalogueNotifier.new,
);
