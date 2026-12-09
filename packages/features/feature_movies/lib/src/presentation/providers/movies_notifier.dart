import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import 'jellyfin_movies_service_provider.dart';
import 'movies_feature_flags_provider.dart';
import 'movies_feed_view_state.dart';
import 'movies_jellyfin_session_provider.dart';
import 'movies_jellyfin_session_state.dart';
import 'movies_view_state.dart';

/// Riverpod notifier orchestrating Jellyfin movie library loading, library
/// scope switching, debounced server-side search combined natively with
/// Jellyfin sort/filter criteria, generation-guarded concurrent request
/// cancellation, deduplicated infinite scroll, pull-to-refresh, and live
/// feature-flag reactions.
final class MoviesNotifier extends Notifier<MoviesViewState> {
  /// Debounce duration applied to search bar typing (`350ms`).
  static const Duration searchDebounceDuration = Duration(milliseconds: 350);

  Timer? _searchDebounceTimer;
  int _librariesRequestGeneration = 0;
  int _feedRequestGeneration = 0;
  int _genreRequestGeneration = 0;
  bool _isInitialized = false;
  MoviesJellyfinSessionState? _lastLoadedSession;

  @override
  MoviesViewState build() {
    final MoviesJellyfinSessionState session = ref.watch(
      moviesJellyfinSessionProvider,
    );
    final ({bool isModuleEnabled, bool isFiltersEnabled}) flags = ref.watch(
      moviesFeatureFlagsProvider,
    );

    ref.onDispose(() {
      _searchDebounceTimer?.cancel();
    });

    final MoviesViewState previousState = _isInitialized
        ? state
        : MoviesViewState.initial;
    _isInitialized = true;

    // WHY: When `module.movies` is disabled or Jellyfin is not configured,
    // immediately cancel pending timers, invalidate all in-flight generation
    // tokens, and fire strictly zero Jellyfin movie network calls.
    if (!flags.isModuleEnabled || !session.hasUsableCredentials) {
      _searchDebounceTimer?.cancel();
      _librariesRequestGeneration += 1;
      _feedRequestGeneration += 1;
      _genreRequestGeneration += 1;
      _lastLoadedSession = null;
      return MoviesViewState.initial;
    }

    // WHY: When `section.movies.filters` is toggled OFF live in Settings,
    // reset active filter criteria back to defaults so the user is never
    // trapped in an uneditable filtered grid, while strictly preserving the
    // active library scope and search query.
    final JellyfinMovieFilterCriteria effectiveFilters = flags.isFiltersEnabled
        ? previousState.filters
        : JellyfinMovieFilterCriteria.defaults;

    final bool sessionChanged = _lastLoadedSession != session;
    final MoviesViewState nextState = sessionChanged
        ? MoviesViewState(
            filters: effectiveFilters,
            searchQuery: previousState.searchQuery,
          )
        : previousState.copyWith(filters: effectiveFilters);

    _lastLoadedSession = session;

    // Schedule initial or reactive fetches after `build()` completes so state
    // mutations never execute synchronously during provider construction.
    Future<void>.microtask(() {
      if (!ref.mounted) {
        return;
      }
      if (sessionChanged || state.libraries.isEmpty) {
        _loadLibraries();
      }
      _loadFeed(page: 1, isRefresh: false);
      if (flags.isFiltersEnabled) {
        _loadGenres();
      }
    });

    return nextState;
  }

  /// Switches the active Jellyfin movie library scope (`null` = **All** movie
  /// libraries), resets pagination to page 1, refreshes available genres for
  /// the chosen library, and preserves compatible active search/filter criteria.
  Future<void> selectLibrary(String? libraryId) async {
    if (state.selectedLibraryId == libraryId) {
      return;
    }

    state = state.copyWith(
      selectedLibraryId: libraryId,
      clearSelectedLibraryId: libraryId == null,
      genres: const <JellyfinMovieGenre>[],
      genreLoadFailed: false,
    );

    final ({bool isModuleEnabled, bool isFiltersEnabled}) flags = ref.read(
      moviesFeatureFlagsProvider,
    );

    await _loadFeed(page: 1, isRefresh: false);
    if (flags.isFiltersEnabled) {
      await _loadGenres();
    }
  }

  /// Updates the search text and schedules a debounced (`350ms`) server-side
  /// Jellyfin query combined natively with the active library and filters.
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

  /// Immediately clears the active search query and reloads page 1 with any
  /// remaining library scope and filter criteria intact.
  Future<void> clearSearch() async {
    _searchDebounceTimer?.cancel();
    if (state.searchQuery.isEmpty) {
      return;
    }
    state = state.copyWith(searchQuery: '');
    await _loadFeed(page: 1, isRefresh: false);
  }

  /// Applies updated Jellyfin sort/filter criteria from the Glass Filter Popup
  /// and reloads page 1.
  Future<void> applyFilters(JellyfinMovieFilterCriteria nextFilters) async {
    state = state.copyWith(filters: nextFilters);
    await _loadFeed(page: 1, isRefresh: false);
  }

  /// Resets all sort/filter criteria back to defaults (Title A–Z, unfiltered)
  /// and reloads page 1 while keeping active library scope and search intact.
  Future<void> resetFilters() async {
    if (state.filters.isDefault) {
      return;
    }
    state = state.copyWith(filters: JellyfinMovieFilterCriteria.defaults);
    await _loadFeed(page: 1, isRefresh: false);
  }

  /// Selects a movie to inspect in the Adaptive Expandable Detail container.
  void selectMovie(JellyfinMovieItem movie) {
    state = state.copyWith(selectedMovie: movie);
  }

  /// Closes the Adaptive Detail container and returns to full-width browsing.
  void clearSelection() {
    if (state.selectedMovie == null) {
      return;
    }
    state = state.copyWith(clearSelectedMovie: true);
  }

  /// Pull-to-refresh reload of page 1 (and libraries if none were loaded yet).
  Future<void> refresh() async {
    if (state.libraries.isEmpty) {
      unawaited(_loadLibraries());
    }
    await _loadFeed(page: 1, isRefresh: true);
  }

  /// Retries an initial page-1 load failure.
  Future<void> retryInitialLoad() async {
    if (state.libraries.isEmpty) {
      unawaited(_loadLibraries());
    }
    await _loadFeed(page: 1, isRefresh: false);
  }

  /// Loads the next page (`currentPage + 1`) for infinite-scroll prefetching.
  Future<void> loadNextPage() async {
    final MoviesFeedViewState currentFeed = state.feed;
    if (currentFeed.isLoadingInitial ||
        currentFeed.isLoadingMore ||
        !currentFeed.hasMore ||
        currentFeed.paginationError != null) {
      return;
    }
    await _loadFeed(page: currentFeed.currentPage + 1, isRefresh: false);
  }

  /// Non-destructively retries page `currentPage + 1` after a mid-scroll
  /// pagination failure while preserving already-loaded movie cards.
  Future<void> retryNextPage() async {
    final MoviesFeedViewState currentFeed = state.feed;
    if (currentFeed.isLoadingInitial || currentFeed.isLoadingMore) {
      return;
    }
    await _loadFeed(page: currentFeed.currentPage + 1, isRefresh: false);
  }

  /// Retries fetching movie genres for the currently selected library scope.
  Future<void> reloadGenres() async {
    await _loadGenres();
  }

  Future<void> _loadLibraries() async {
    final MoviesJellyfinSessionState session = ref.read(
      moviesJellyfinSessionProvider,
    );
    final ({bool isModuleEnabled, bool isFiltersEnabled}) flags = ref.read(
      moviesFeatureFlagsProvider,
    );
    if (!flags.isModuleEnabled || !session.hasUsableCredentials) {
      return;
    }

    final int requestGeneration = ++_librariesRequestGeneration;
    state = state.copyWith(isLoadingLibraries: true);

    final JellyfinMoviesService moviesService = ref.read(
      jellyfinMoviesServiceProvider,
    );
    final CollectionResult<JellyfinMovieLibrary> result = await moviesService
        .getMovieLibraries(
          GetJellyfinMovieLibrariesRequest(
            serverUrl: session.serverUrl!,
            userId: session.userId!,
            deviceId: session.deviceId!,
            accessToken: session.accessToken!,
          ),
        );

    if (!ref.mounted || requestGeneration != _librariesRequestGeneration) {
      return;
    }

    if (result.isFailure) {
      state = state.copyWith(isLoadingLibraries: false);
      return;
    }

    state = state.copyWith(libraries: result.items, isLoadingLibraries: false);
  }

  Future<void> _loadFeed({required int page, required bool isRefresh}) async {
    final MoviesJellyfinSessionState session = ref.read(
      moviesJellyfinSessionProvider,
    );
    final ({bool isModuleEnabled, bool isFiltersEnabled}) flags = ref.read(
      moviesFeatureFlagsProvider,
    );
    if (!flags.isModuleEnabled || !session.hasUsableCredentials) {
      return;
    }

    // WHY: Incrementing a monotonic generation counter ensures that rapid
    // library switches, debounced searches, or filter changes discard any
    // out-of-order stale HTTP responses before mutating state.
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

    final JellyfinMoviesService moviesService = ref.read(
      jellyfinMoviesServiceProvider,
    );
    final String trimmedSearchQuery = state.searchQuery.trim();
    final CollectionResult<JellyfinMovieItem> result = await moviesService
        .getMovies(
          GetJellyfinMoviesRequest(
            serverUrl: session.serverUrl!,
            userId: session.userId!,
            deviceId: session.deviceId!,
            accessToken: session.accessToken!,
            libraryId: state.selectedLibraryId,
            searchQuery: trimmedSearchQuery.isNotEmpty
                ? trimmedSearchQuery
                : null,
            filters: flags.isFiltersEnabled
                ? state.filters
                : JellyfinMovieFilterCriteria.defaults,
            page: page,
          ),
        );

    if (!ref.mounted || requestGeneration != _feedRequestGeneration) {
      return;
    }

    if (result.isFailure) {
      if (isInitialPage) {
        state = state.copyWith(
          feed: state.feed.copyWith(
            items: isRefresh ? state.feed.items : const <JellyfinMovieItem>[],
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

    final List<JellyfinMovieItem> nextItems = isInitialPage
        ? result.items
        : _appendUniqueMovies(state.feed.items, result.items);

    state = state.copyWith(
      feed: MoviesFeedViewState(
        items: nextItems,
        currentPage: result.page ?? page,
        hasMore: result.hasMore,
        hasLoadedOnce: true,
      ),
    );
  }

  Future<void> _loadGenres() async {
    final MoviesJellyfinSessionState session = ref.read(
      moviesJellyfinSessionProvider,
    );
    final ({bool isModuleEnabled, bool isFiltersEnabled}) flags = ref.read(
      moviesFeatureFlagsProvider,
    );
    if (!flags.isModuleEnabled ||
        !flags.isFiltersEnabled ||
        !session.hasUsableCredentials) {
      return;
    }

    final int requestGeneration = ++_genreRequestGeneration;
    state = state.copyWith(isLoadingGenres: true, genreLoadFailed: false);

    final JellyfinMoviesService moviesService = ref.read(
      jellyfinMoviesServiceProvider,
    );
    final CollectionResult<JellyfinMovieGenre> result = await moviesService
        .getMovieGenres(
          GetJellyfinMovieGenresRequest(
            serverUrl: session.serverUrl!,
            userId: session.userId!,
            deviceId: session.deviceId!,
            accessToken: session.accessToken!,
            libraryId: state.selectedLibraryId,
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

  /// Appends incoming movies while deduplicating by Jellyfin item `id` so
  /// shifting library contents between page fetches never render duplicate
  /// poster cards.
  List<JellyfinMovieItem> _appendUniqueMovies(
    List<JellyfinMovieItem> existingItems,
    List<JellyfinMovieItem> incomingItems,
  ) {
    final Set<String> seenIds = <String>{
      for (final JellyfinMovieItem item in existingItems) item.id,
    };
    final List<JellyfinMovieItem> merged = List<JellyfinMovieItem>.of(
      existingItems,
    );
    for (final JellyfinMovieItem candidate in incomingItems) {
      if (seenIds.add(candidate.id)) {
        merged.add(candidate);
      }
    }
    return merged;
  }
}

/// Primary Riverpod provider exposing [MoviesViewState] and its
/// [MoviesNotifier] controller.
final NotifierProvider<MoviesNotifier, MoviesViewState> moviesProvider =
    NotifierProvider<MoviesNotifier, MoviesViewState>(MoviesNotifier.new);
