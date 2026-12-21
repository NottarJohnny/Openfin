import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/library_tab.dart';
import 'jellyfin_library_movies_service_provider.dart';
import 'jellyfin_library_series_service_provider.dart';
import 'library_feature_flags_provider.dart';
import 'library_feed_view_state.dart';
import 'library_jellyfin_session_provider.dart';
import 'library_jellyfin_session_state.dart';
import 'library_movies_tab_state.dart';
import 'library_series_tab_state.dart';
import 'library_view_state.dart';

/// Riverpod provider exposing Openfin's unified Jellyfin **Library** view state
/// and interactive browsing actions (`Movies` + `Series` tabs).
final NotifierProvider<LibraryNotifier, LibraryViewState> libraryProvider =
    NotifierProvider<LibraryNotifier, LibraryViewState>(LibraryNotifier.new);

/// Orchestrates unified Jellyfin Library browsing across `Movies` and `Series`:
/// - Independent per-tab state preservation (libraries, sub-library scope,
///   sort/filter criteria, genres, paginated items, selection).
/// - Shared debounced search query with `loadedSearchQuery` staleness detection
///   so switching tabs auto-refreshes only when the query has changed.
/// - Simultaneous Search + native Jellyfin Filters.
/// - Per-tab generation counters discarding stale/out-of-order async responses.
/// - Live feature-flag reactions (`module.library` and
///   `section.library.filters`).
final class LibraryNotifier extends Notifier<LibraryViewState> {
  /// Default page size requested per Jellyfin paginated items call (`40`).
  static const int defaultPageSize = 40;

  /// Debounce window applied to search input before firing a Jellyfin query.
  static const Duration searchDebounceDuration = Duration(milliseconds: 350);

  Timer? _searchDebounceTimer;
  bool _isDisposed = false;

  int _moviesBootstrapGeneration = 0;
  int _moviesFeedGeneration = 0;
  int _seriesBootstrapGeneration = 0;
  int _seriesFeedGeneration = 0;

  LibraryJellyfinSessionState _session =
      LibraryJellyfinSessionState.unconfigured;
  bool _isModuleEnabled = true;
  bool _isFiltersEnabled = true;
  bool _hasInitializedOnce = false;
  LibraryJellyfinSessionState _lastActiveSession =
      LibraryJellyfinSessionState.unconfigured;
  bool _lastFiltersEnabled = true;

  @override
  LibraryViewState build() {
    // WHY: Riverpod invokes `ref.onDispose` before every `build()` rebuild
    // (not only on final provider disposal). Resetting `_isDisposed` here
    // ensures microtasks scheduled by a live flag or session rebuild execute.
    _isDisposed = false;
    // WHY: Selecting strictly module + filters flags prevents toggling
    // player or detail trailer flags from rebuilding `LibraryNotifier` and
    // canceling in-flight Jellyfin movies/series requests.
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
    final LibraryJellyfinSessionState session = ref.watch(
      libraryJellyfinSessionProvider,
    );
    // Watch services so overrides/updates rebuild cleanly.
    ref.watch(jellyfinLibraryMoviesServiceProvider);
    ref.watch(jellyfinLibrarySeriesServiceProvider);

    ref.onDispose(() {
      _isDisposed = true;
      _cancelPendingOperations();
    });

    _isModuleEnabled = flags.isModuleEnabled;
    _isFiltersEnabled = flags.isFiltersEnabled;
    _session = session;

    // WHY: When `module.library` is disabled, or Jellyfin is unconfigured or
    // still restoring credentials on startup, immediately cancel all in-flight
    // work and issue zero network requests.
    if (!flags.isModuleEnabled ||
        session.isRestoring ||
        !session.hasUsableCredentials) {
      _cancelPendingOperations();
      _hasInitializedOnce = false;
      _lastActiveSession = LibraryJellyfinSessionState.unconfigured;
      _lastFiltersEnabled = flags.isFiltersEnabled;
      return LibraryViewState.initial;
    }

    final bool sessionChanged =
        !_hasInitializedOnce || _lastActiveSession != session;
    final bool filtersFlagChanged =
        _hasInitializedOnce && _lastFiltersEnabled != flags.isFiltersEnabled;

    _lastActiveSession = session;
    _lastFiltersEnabled = flags.isFiltersEnabled;

    if (sessionChanged) {
      _hasInitializedOnce = true;
      _cancelPendingOperations();
      scheduleMicrotask(() {
        if (!_isDisposed && _canQueryServer) {
          unawaited(_bootstrapMoviesTab());
        }
      });
      return LibraryViewState.initial;
    }

    // WHY: When `section.library.filters` toggles live in Settings, preserve
    // the active tab, shared search query, and per-tab filter definitions,
    // invalidate the inactive tab's `hasLoadedOnce` flag so it refreshes on
    // next visit, and reload the active tab immediately (bypassing filters
    // when disabled while keeping the search query active).
    if (filtersFlagChanged) {
      final LibraryViewState preservedState = state;
      final LibraryViewState updatedState = switch (preservedState.activeTab) {
        LibraryTab.movies => preservedState.copyWith(
          seriesTab: preservedState.seriesTab.copyWith(
            feed: preservedState.seriesTab.feed.copyWith(hasLoadedOnce: false),
          ),
        ),
        LibraryTab.series => preservedState.copyWith(
          moviesTab: preservedState.moviesTab.copyWith(
            feed: preservedState.moviesTab.feed.copyWith(hasLoadedOnce: false),
          ),
        ),
      };
      scheduleMicrotask(() {
        if (!_isDisposed && _canQueryServer) {
          unawaited(_reloadActiveTabPageOne());
        }
      });
      return updatedState;
    }

    return state;
  }

  bool get _canQueryServer =>
      _isModuleEnabled &&
      !_session.isRestoring &&
      _session.hasUsableCredentials;

  void _cancelPendingOperations() {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = null;
    _moviesBootstrapGeneration += 1;
    _moviesFeedGeneration += 1;
    _seriesBootstrapGeneration += 1;
    _seriesFeedGeneration += 1;
  }

  /// Switches the active Library tab between [LibraryTab.movies] and
  /// [LibraryTab.series].
  ///
  /// ### Staleness & Preservation Behavior
  /// - First visit to a tab runs library discovery + page 1 load.
  /// - Subsequent switches compare the target tab's `feed.loadedSearchQuery`
  ///   against the shared `state.trimmedSearchQuery`:
  ///   - If they match and the tab has already loaded, the switch is
  ///     instantaneous with zero network calls.
  ///   - If they differ (for example the user searched or cleared search on the
  ///     other tab), the target tab automatically refreshes from page 1 using
  ///     the shared search query + its own preserved filters and sub-library
  ///     scope.
  void selectTab(LibraryTab targetTab) {
    if (state.activeTab == targetTab) {
      return;
    }

    state = state.copyWith(activeTab: targetTab);

    if (!_canQueryServer) {
      return;
    }

    final String activeQuery = state.trimmedSearchQuery;
    switch (targetTab) {
      case LibraryTab.movies:
        final LibraryMoviesTabState moviesTab = state.moviesTab;
        if (!moviesTab.hasLoadedLibraries) {
          _searchDebounceTimer?.cancel();
          _searchDebounceTimer = null;
          unawaited(_bootstrapMoviesTab());
        } else if (!moviesTab.hasNoLibraries &&
            (!moviesTab.feed.hasLoadedOnce ||
                moviesTab.feed.loadedSearchQuery != activeQuery)) {
          _searchDebounceTimer?.cancel();
          _searchDebounceTimer = null;
          unawaited(_loadMoviesPage(page: 1, resetFeed: true));
        }
      case LibraryTab.series:
        final LibrarySeriesTabState seriesTab = state.seriesTab;
        if (!seriesTab.hasLoadedLibraries) {
          _searchDebounceTimer?.cancel();
          _searchDebounceTimer = null;
          unawaited(_bootstrapSeriesTab());
        } else if (!seriesTab.hasNoLibraries &&
            (!seriesTab.feed.hasLoadedOnce ||
                seriesTab.feed.loadedSearchQuery != activeQuery)) {
          _searchDebounceTimer?.cancel();
          _searchDebounceTimer = null;
          unawaited(_loadSeriesPage(page: 1, resetFeed: true));
        }
    }
  }

  /// Updates the shared search query and debounces a page-1 reload on the
  /// currently active tab.
  void updateSearchQuery(String rawQuery) {
    if (state.searchQuery == rawQuery) {
      return;
    }

    final String previousTrimmed = state.trimmedSearchQuery;
    final String nextTrimmed = rawQuery.trim();
    state = state.copyWith(searchQuery: rawQuery);

    if (previousTrimmed == nextTrimmed) {
      return;
    }

    _searchDebounceTimer?.cancel();
    if (!_canQueryServer) {
      return;
    }

    _searchDebounceTimer = Timer(searchDebounceDuration, () {
      if (!_isDisposed && _canQueryServer) {
        unawaited(_reloadActiveTabPageOne());
      }
    });
  }

  /// Immediately clears the shared search query and refreshes the active tab
  /// from page 1 if its loaded feed was filtered by a non-empty search query.
  ///
  /// The inactive tab's `loadedSearchQuery` remains untouched so switching to it
  /// later triggers an automatic page-1 refresh with the cleared query.
  void clearSearch() {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = null;

    final bool wasSearchActive = state.isSearchActive;
    state = state.copyWith(searchQuery: '');

    if (!_canQueryServer) {
      return;
    }

    final String loadedQuery = switch (state.activeTab) {
      LibraryTab.movies => state.moviesTab.feed.loadedSearchQuery,
      LibraryTab.series => state.seriesTab.feed.loadedSearchQuery,
    };

    if (wasSearchActive || loadedQuery.isNotEmpty) {
      unawaited(_reloadActiveTabPageOne());
    }
  }

  /// Applies updated sub-library scope and filter criteria to the **Movies**
  /// tab and reloads page 1 combining them with the active search query.
  Future<void> applyMovieFilters({
    required String? selectedLibraryId,
    required JellyfinMovieFilterCriteria criteria,
  }) async {
    final String? normalizedLibraryId = state.moviesTab.hasMultipleLibraries
        ? selectedLibraryId
        : null;
    state = state.copyWith(
      moviesTab: state.moviesTab.copyWith(
        selectedLibraryId: normalizedLibraryId,
        clearSelectedLibraryId: normalizedLibraryId == null,
        filters: criteria,
      ),
    );
    if (_canQueryServer && !state.moviesTab.hasNoLibraries) {
      await _loadMoviesPage(page: 1, resetFeed: true);
    }
  }

  /// Applies updated sub-library scope and filter criteria to the **Series**
  /// tab and reloads page 1 combining them with the active search query.
  Future<void> applySeriesFilters({
    required String? selectedLibraryId,
    required JellyfinSeriesFilterCriteria criteria,
  }) async {
    final String? normalizedLibraryId = state.seriesTab.hasMultipleLibraries
        ? selectedLibraryId
        : null;
    state = state.copyWith(
      seriesTab: state.seriesTab.copyWith(
        selectedLibraryId: normalizedLibraryId,
        clearSelectedLibraryId: normalizedLibraryId == null,
        filters: criteria,
      ),
    );
    if (_canQueryServer && !state.seriesTab.hasNoLibraries) {
      await _loadSeriesPage(page: 1, resetFeed: true);
    }
  }

  /// Resets the currently active tab's sub-library scope and filter criteria
  /// back to defaults and reloads page 1.
  Future<void> resetActiveTabFilters() async {
    switch (state.activeTab) {
      case LibraryTab.movies:
        await applyMovieFilters(
          selectedLibraryId: null,
          criteria: JellyfinMovieFilterCriteria.defaults,
        );
      case LibraryTab.series:
        await applySeriesFilters(
          selectedLibraryId: null,
          criteria: JellyfinSeriesFilterCriteria.defaults,
        );
    }
  }

  /// Fetches movie genres scoped to [libraryId] (or all movie libraries when
  /// `null`) for the Filter Popup without mutating committed tab scope.
  Future<CollectionResult<JellyfinMovieGenre>> fetchMovieGenresForScope({
    required String? libraryId,
  }) async {
    if (!_canQueryServer) {
      return CollectionResult<JellyfinMovieGenre>.failure(
        status: ResultStatus.offline,
        actionType: ResultActionType.fetch,
        error: const OpenfinError(
          code: OpenfinErrorCodes.jellyfinConnectorNotConfigured,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured,
          technicalMessage: 'Jellyfin session is not configured.',
        ),
      );
    }

    final String? effectiveLibraryId = _resolveEffectiveMovieLibraryId(
      overrideLibraryId: libraryId,
    );
    final JellyfinMoviesService service = ref.read(
      jellyfinLibraryMoviesServiceProvider,
    );
    final CollectionResult<JellyfinMovieGenre> result = await service
        .getMovieGenres(
          GetJellyfinMovieGenresRequest(
            serverUrl: _session.serverUrl!,
            userId: _session.userId!,
            deviceId: _session.deviceId!,
            accessToken: _session.accessToken!,
            libraryId: effectiveLibraryId,
          ),
        );

    // Cache genres on the Movies tab when the requested scope matches the
    // currently committed scope so reopening the dialog is instant.
    if (!_isDisposed &&
        result.isSuccess &&
        libraryId == state.moviesTab.selectedLibraryId) {
      state = state.copyWith(
        moviesTab: state.moviesTab.copyWith(
          genres: result.items,
          isLoadingGenres: false,
          genreLoadFailed: false,
          genresLoadedForLibraryKey: effectiveLibraryId ?? '',
        ),
      );
    }

    return result;
  }

  /// Fetches series genres scoped to [libraryId] (or all series libraries when
  /// `null`) for the Filter Popup without mutating committed tab scope.
  Future<CollectionResult<JellyfinSeriesGenre>> fetchSeriesGenresForScope({
    required String? libraryId,
  }) async {
    if (!_canQueryServer) {
      return CollectionResult<JellyfinSeriesGenre>.failure(
        status: ResultStatus.offline,
        actionType: ResultActionType.fetch,
        error: const OpenfinError(
          code: OpenfinErrorCodes.jellyfinConnectorNotConfigured,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured,
          technicalMessage: 'Jellyfin session is not configured.',
        ),
      );
    }

    final String? effectiveLibraryId = _resolveEffectiveSeriesLibraryId(
      overrideLibraryId: libraryId,
    );
    final JellyfinSeriesService service = ref.read(
      jellyfinLibrarySeriesServiceProvider,
    );
    final CollectionResult<JellyfinSeriesGenre> result = await service
        .getSeriesGenres(
          GetJellyfinSeriesGenresRequest(
            serverUrl: _session.serverUrl!,
            userId: _session.userId!,
            deviceId: _session.deviceId!,
            accessToken: _session.accessToken!,
            libraryId: effectiveLibraryId,
          ),
        );

    if (!_isDisposed &&
        result.isSuccess &&
        libraryId == state.seriesTab.selectedLibraryId) {
      state = state.copyWith(
        seriesTab: state.seriesTab.copyWith(
          genres: result.items,
          isLoadingGenres: false,
          genreLoadFailed: false,
          genresLoadedForLibraryKey: effectiveLibraryId ?? '',
        ),
      );
    }

    return result;
  }

  /// Selects a [JellyfinMovieItem] for inspection in `UiSlotIds.libraryDetail`.
  void selectMovie(JellyfinMovieItem movie) {
    state = state.copyWith(
      moviesTab: state.moviesTab.copyWith(selectedMovie: movie),
    );
  }

  /// Selects a [JellyfinSeriesItem] for inspection in `UiSlotIds.libraryDetail`.
  void selectSeries(JellyfinSeriesItem series) {
    state = state.copyWith(
      seriesTab: state.seriesTab.copyWith(selectedSeries: series),
    );
  }

  /// Switches to the appropriate Library tab and opens the Detail pane for an
  /// external deep-link item (for example Seerr *Open on Jellyfin*).
  ///
  /// If the target item is already present in the loaded tab feed, reuses that
  /// instance; otherwise seeds a lightweight placeholder selection whose full
  /// metadata is immediately fetched by `LibraryMediaDetailNotifier`.
  void selectExternalItem({
    required String itemId,
    required bool isSeries,
    String fallbackTitle = '',
  }) {
    final String normalizedId = itemId.trim();
    if (normalizedId.isEmpty) {
      return;
    }

    if (isSeries) {
      selectTab(LibraryTab.series);
      JellyfinSeriesItem? matchedSeries;
      for (final JellyfinSeriesItem candidate in state.seriesTab.feed.items) {
        if (candidate.id == normalizedId) {
          matchedSeries = candidate;
          break;
        }
      }
      selectSeries(
        matchedSeries ??
            JellyfinSeriesItem(id: normalizedId, title: fallbackTitle),
      );
      return;
    }

    selectTab(LibraryTab.movies);
    JellyfinMovieItem? matchedMovie;
    for (final JellyfinMovieItem candidate in state.moviesTab.feed.items) {
      if (candidate.id == normalizedId) {
        matchedMovie = candidate;
        break;
      }
    }
    selectMovie(
      matchedMovie ?? JellyfinMovieItem(id: normalizedId, title: fallbackTitle),
    );
  }

  /// Synchronizes Favorite or Played mutations performed inside the Detail
  /// pane back into the loaded Library grid items and active selection so
  /// poster badges stay immediately consistent without reloading the feed.
  void applyDetailItemMutation({
    required String itemId,
    required bool isSeries,
    bool? isFavorite,
    bool? isPlayed,
    int? unplayedEpisodeCount,
  }) {
    if (isSeries) {
      final List<JellyfinSeriesItem> updatedItems = <JellyfinSeriesItem>[
        for (final JellyfinSeriesItem series in state.seriesTab.feed.items)
          series.id == itemId
              ? JellyfinSeriesItem(
                  id: series.id,
                  title: series.title,
                  premiereYear: series.premiereYear,
                  endYear: series.endYear,
                  status: series.status,
                  communityRating: series.communityRating,
                  overview: series.overview,
                  genres: series.genres,
                  posterUrl: series.posterUrl,
                  isPlayed: isPlayed ?? series.isPlayed,
                  unplayedEpisodeCount:
                      unplayedEpisodeCount ??
                      ((isPlayed ?? false) ? 0 : series.unplayedEpisodeCount),
                  isFavorite: isFavorite ?? series.isFavorite,
                )
              : series,
      ];
      final JellyfinSeriesItem? currentSelected =
          state.seriesTab.selectedSeries;
      final JellyfinSeriesItem? updatedSelected =
          currentSelected != null && currentSelected.id == itemId
          ? JellyfinSeriesItem(
              id: currentSelected.id,
              title: currentSelected.title,
              premiereYear: currentSelected.premiereYear,
              endYear: currentSelected.endYear,
              status: currentSelected.status,
              communityRating: currentSelected.communityRating,
              overview: currentSelected.overview,
              genres: currentSelected.genres,
              posterUrl: currentSelected.posterUrl,
              isPlayed: isPlayed ?? currentSelected.isPlayed,
              unplayedEpisodeCount:
                  unplayedEpisodeCount ??
                  ((isPlayed ?? false)
                      ? 0
                      : currentSelected.unplayedEpisodeCount),
              isFavorite: isFavorite ?? currentSelected.isFavorite,
            )
          : currentSelected;

      state = state.copyWith(
        seriesTab: state.seriesTab.copyWith(
          feed: state.seriesTab.feed.copyWith(items: updatedItems),
          selectedSeries: updatedSelected,
        ),
      );
      return;
    }

    final List<JellyfinMovieItem> updatedItems = <JellyfinMovieItem>[
      for (final JellyfinMovieItem movie in state.moviesTab.feed.items)
        movie.id == itemId
            ? JellyfinMovieItem(
                id: movie.id,
                title: movie.title,
                releaseYear: movie.releaseYear,
                runtimeMinutes: movie.runtimeMinutes,
                communityRating: movie.communityRating,
                overview: movie.overview,
                genres: movie.genres,
                posterUrl: movie.posterUrl,
                isPlayed: isPlayed ?? movie.isPlayed,
                isFavorite: isFavorite ?? movie.isFavorite,
                playbackProgressFraction: isPlayed != null
                    ? null
                    : movie.playbackProgressFraction,
              )
            : movie,
    ];
    final JellyfinMovieItem? currentSelected = state.moviesTab.selectedMovie;
    final JellyfinMovieItem? updatedSelected =
        currentSelected != null && currentSelected.id == itemId
        ? JellyfinMovieItem(
            id: currentSelected.id,
            title: currentSelected.title,
            releaseYear: currentSelected.releaseYear,
            runtimeMinutes: currentSelected.runtimeMinutes,
            communityRating: currentSelected.communityRating,
            overview: currentSelected.overview,
            genres: currentSelected.genres,
            posterUrl: currentSelected.posterUrl,
            isPlayed: isPlayed ?? currentSelected.isPlayed,
            isFavorite: isFavorite ?? currentSelected.isFavorite,
            playbackProgressFraction: isPlayed != null
                ? null
                : currentSelected.playbackProgressFraction,
          )
        : currentSelected;

    state = state.copyWith(
      moviesTab: state.moviesTab.copyWith(
        feed: state.moviesTab.feed.copyWith(items: updatedItems),
        selectedMovie: updatedSelected,
      ),
    );
  }

  /// Clears the active detail selection on the currently visible tab.
  void clearActiveSelection() {
    switch (state.activeTab) {
      case LibraryTab.movies:
        state = state.copyWith(
          moviesTab: state.moviesTab.copyWith(clearSelectedMovie: true),
        );
      case LibraryTab.series:
        state = state.copyWith(
          seriesTab: state.seriesTab.copyWith(clearSelectedSeries: true),
        );
    }
  }

  /// Retries the initial load (including library discovery if needed) on the
  /// currently active tab.
  Future<void> retryInitialLoad() async {
    if (!_canQueryServer) {
      return;
    }

    switch (state.activeTab) {
      case LibraryTab.movies:
        if (!state.moviesTab.hasLoadedLibraries ||
            state.moviesTab.hasNoLibraries) {
          await _bootstrapMoviesTab();
        } else {
          await _loadMoviesPage(page: 1, resetFeed: true);
        }
      case LibraryTab.series:
        if (!state.seriesTab.hasLoadedLibraries ||
            state.seriesTab.hasNoLibraries) {
          await _bootstrapSeriesTab();
        } else {
          await _loadSeriesPage(page: 1, resetFeed: true);
        }
    }
  }

  /// Pull-to-refresh handler reloading page 1 on the currently active tab.
  Future<void> refreshActiveTab() async {
    await retryInitialLoad();
  }

  /// Loads the next paginated page (`currentPage + 1`) on the active tab when
  /// eligible.
  void loadNextPage() {
    if (!_canQueryServer) {
      return;
    }

    switch (state.activeTab) {
      case LibraryTab.movies:
        final LibraryFeedViewState<JellyfinMovieItem> feed =
            state.moviesTab.feed;
        if (state.moviesTab.hasNoLibraries ||
            feed.isLoadingInitial ||
            feed.isLoadingMore ||
            !feed.hasMore ||
            feed.isAuthExpiredError) {
          return;
        }
        unawaited(
          _loadMoviesPage(page: feed.currentPage + 1, resetFeed: false),
        );
      case LibraryTab.series:
        final LibraryFeedViewState<JellyfinSeriesItem> feed =
            state.seriesTab.feed;
        if (state.seriesTab.hasNoLibraries ||
            feed.isLoadingInitial ||
            feed.isLoadingMore ||
            !feed.hasMore ||
            feed.isAuthExpiredError) {
          return;
        }
        unawaited(
          _loadSeriesPage(page: feed.currentPage + 1, resetFeed: false),
        );
    }
  }

  /// Retries a failed page `N > 1` pagination request on the active tab.
  void retryNextPage() {
    if (!_canQueryServer) {
      return;
    }

    switch (state.activeTab) {
      case LibraryTab.movies:
        state = state.copyWith(
          moviesTab: state.moviesTab.copyWith(
            feed: state.moviesTab.feed.copyWith(clearPaginationError: true),
          ),
        );
      case LibraryTab.series:
        state = state.copyWith(
          seriesTab: state.seriesTab.copyWith(
            feed: state.seriesTab.feed.copyWith(clearPaginationError: true),
          ),
        );
    }
    loadNextPage();
  }

  Future<void> _reloadActiveTabPageOne() async {
    switch (state.activeTab) {
      case LibraryTab.movies:
        if (!state.moviesTab.hasLoadedLibraries) {
          await _bootstrapMoviesTab();
        } else if (!state.moviesTab.hasNoLibraries) {
          await _loadMoviesPage(page: 1, resetFeed: true);
        }
      case LibraryTab.series:
        if (!state.seriesTab.hasLoadedLibraries) {
          await _bootstrapSeriesTab();
        } else if (!state.seriesTab.hasNoLibraries) {
          await _loadSeriesPage(page: 1, resetFeed: true);
        }
    }
  }

  Future<void> _bootstrapMoviesTab() async {
    final int generation = ++_moviesBootstrapGeneration;
    state = state.copyWith(
      moviesTab: state.moviesTab.copyWith(
        feed: state.moviesTab.feed.copyWith(
          isLoadingInitial: true,
          clearInitialError: true,
          isAuthExpiredError: false,
        ),
      ),
    );

    final JellyfinMoviesService service = ref.read(
      jellyfinLibraryMoviesServiceProvider,
    );
    final CollectionResult<JellyfinMovieLibrary> librariesResult = await service
        .getMovieLibraries(
          GetJellyfinMovieLibrariesRequest(
            serverUrl: _session.serverUrl!,
            userId: _session.userId!,
            deviceId: _session.deviceId!,
            accessToken: _session.accessToken!,
          ),
        );

    if (_isDisposed || generation != _moviesBootstrapGeneration) {
      return;
    }

    if (librariesResult.isFailure) {
      final bool isAuthExpired = _isAuthExpiredResult(librariesResult);
      state = state.copyWith(
        moviesTab: state.moviesTab.copyWith(
          feed: state.moviesTab.feed.copyWith(
            isLoadingInitial: false,
            initialError: librariesResult.error,
            isAuthExpiredError: isAuthExpired,
          ),
        ),
      );
      return;
    }

    final List<JellyfinMovieLibrary> libraries = librariesResult.items;
    if (libraries.isEmpty) {
      state = state.copyWith(
        moviesTab: state.moviesTab.copyWith(
          libraries: const <JellyfinMovieLibrary>[],
          hasLoadedLibraries: true,
          clearSelectedLibraryId: true,
          feed: state.moviesTab.feed.copyWith(
            items: const <JellyfinMovieItem>[],
            currentPage: 0,
            hasMore: false,
            isLoadingInitial: false,
            hasLoadedOnce: true,
            clearInitialError: true,
            isAuthExpiredError: false,
            loadedSearchQuery: state.trimmedSearchQuery,
          ),
        ),
      );
      return;
    }

    state = state.copyWith(
      moviesTab: state.moviesTab.copyWith(
        libraries: libraries,
        hasLoadedLibraries: true,
      ),
    );

    await _loadMoviesPage(page: 1, resetFeed: true);
  }

  Future<void> _bootstrapSeriesTab() async {
    final int generation = ++_seriesBootstrapGeneration;
    state = state.copyWith(
      seriesTab: state.seriesTab.copyWith(
        feed: state.seriesTab.feed.copyWith(
          isLoadingInitial: true,
          clearInitialError: true,
          isAuthExpiredError: false,
        ),
      ),
    );

    final JellyfinSeriesService service = ref.read(
      jellyfinLibrarySeriesServiceProvider,
    );
    final CollectionResult<JellyfinSeriesLibrary> librariesResult =
        await service.getSeriesLibraries(
          GetJellyfinSeriesLibrariesRequest(
            serverUrl: _session.serverUrl!,
            userId: _session.userId!,
            deviceId: _session.deviceId!,
            accessToken: _session.accessToken!,
          ),
        );

    if (_isDisposed || generation != _seriesBootstrapGeneration) {
      return;
    }

    if (librariesResult.isFailure) {
      final bool isAuthExpired = _isAuthExpiredResult(librariesResult);
      state = state.copyWith(
        seriesTab: state.seriesTab.copyWith(
          feed: state.seriesTab.feed.copyWith(
            isLoadingInitial: false,
            initialError: librariesResult.error,
            isAuthExpiredError: isAuthExpired,
          ),
        ),
      );
      return;
    }

    final List<JellyfinSeriesLibrary> libraries = librariesResult.items;
    if (libraries.isEmpty) {
      state = state.copyWith(
        seriesTab: state.seriesTab.copyWith(
          libraries: const <JellyfinSeriesLibrary>[],
          hasLoadedLibraries: true,
          clearSelectedLibraryId: true,
          feed: state.seriesTab.feed.copyWith(
            items: const <JellyfinSeriesItem>[],
            currentPage: 0,
            hasMore: false,
            isLoadingInitial: false,
            hasLoadedOnce: true,
            clearInitialError: true,
            isAuthExpiredError: false,
            loadedSearchQuery: state.trimmedSearchQuery,
          ),
        ),
      );
      return;
    }

    state = state.copyWith(
      seriesTab: state.seriesTab.copyWith(
        libraries: libraries,
        hasLoadedLibraries: true,
      ),
    );

    await _loadSeriesPage(page: 1, resetFeed: true);
  }

  Future<void> _loadMoviesPage({
    required int page,
    required bool resetFeed,
  }) async {
    // WHY: Incrementing a per-tab generation counter before every page fetch
    // guarantees that stale responses arriving after a tab switch, search
    // edit, or filter update are discarded instead of overwriting fresh state.
    final int generation = ++_moviesFeedGeneration;
    final String querySnapshot = state.trimmedSearchQuery;

    final JellyfinMovieFilterCriteria effectiveFilters = _isFiltersEnabled
        ? state.moviesTab.filters
        : JellyfinMovieFilterCriteria.defaults;
    final String? effectiveLibraryId = _resolveEffectiveMovieLibraryId(
      overrideLibraryId: _isFiltersEnabled
          ? state.moviesTab.selectedLibraryId
          : null,
    );

    state = state.copyWith(
      moviesTab: state.moviesTab.copyWith(
        feed: resetFeed
            ? state.moviesTab.feed.copyWith(
                isLoadingInitial: true,
                isLoadingMore: false,
                clearInitialError: true,
                clearPaginationError: true,
                isAuthExpiredError: false,
              )
            : state.moviesTab.feed.copyWith(
                isLoadingMore: true,
                clearPaginationError: true,
              ),
      ),
    );

    final JellyfinMoviesService service = ref.read(
      jellyfinLibraryMoviesServiceProvider,
    );
    final CollectionResult<JellyfinMovieItem> result = await service.getMovies(
      GetJellyfinMoviesRequest(
        serverUrl: _session.serverUrl!,
        userId: _session.userId!,
        deviceId: _session.deviceId!,
        accessToken: _session.accessToken!,
        libraryId: effectiveLibraryId,
        searchQuery: querySnapshot.isNotEmpty ? querySnapshot : null,
        filters: effectiveFilters,
        page: page,
        pageSize: defaultPageSize,
      ),
    );

    if (_isDisposed || generation != _moviesFeedGeneration) {
      return;
    }

    if (result.isFailure) {
      final bool isAuthExpired = _isAuthExpiredResult(result);
      state = state.copyWith(
        moviesTab: state.moviesTab.copyWith(
          feed: resetFeed
              ? state.moviesTab.feed.copyWith(
                  items: const <JellyfinMovieItem>[],
                  isLoadingInitial: false,
                  isLoadingMore: false,
                  initialError: result.error,
                  isAuthExpiredError: isAuthExpired,
                  loadedSearchQuery: querySnapshot,
                )
              : state.moviesTab.feed.copyWith(
                  isLoadingMore: false,
                  paginationError: result.error,
                  isAuthExpiredError: isAuthExpired,
                ),
        ),
      );
      return;
    }

    final List<JellyfinMovieItem> mergedItems = resetFeed
        ? result.items
        : _appendDeduplicatedMovies(state.moviesTab.feed.items, result.items);

    state = state.copyWith(
      moviesTab: state.moviesTab.copyWith(
        feed: state.moviesTab.feed.copyWith(
          items: mergedItems,
          currentPage: page,
          hasMore: result.hasMore,
          isLoadingInitial: false,
          isLoadingMore: false,
          hasLoadedOnce: true,
          clearInitialError: true,
          clearPaginationError: true,
          isAuthExpiredError: false,
          loadedSearchQuery: querySnapshot,
        ),
      ),
    );
  }

  Future<void> _loadSeriesPage({
    required int page,
    required bool resetFeed,
  }) async {
    final int generation = ++_seriesFeedGeneration;
    final String querySnapshot = state.trimmedSearchQuery;

    final JellyfinSeriesFilterCriteria effectiveFilters = _isFiltersEnabled
        ? state.seriesTab.filters
        : JellyfinSeriesFilterCriteria.defaults;
    final String? effectiveLibraryId = _resolveEffectiveSeriesLibraryId(
      overrideLibraryId: _isFiltersEnabled
          ? state.seriesTab.selectedLibraryId
          : null,
    );

    state = state.copyWith(
      seriesTab: state.seriesTab.copyWith(
        feed: resetFeed
            ? state.seriesTab.feed.copyWith(
                isLoadingInitial: true,
                isLoadingMore: false,
                clearInitialError: true,
                clearPaginationError: true,
                isAuthExpiredError: false,
              )
            : state.seriesTab.feed.copyWith(
                isLoadingMore: true,
                clearPaginationError: true,
              ),
      ),
    );

    final JellyfinSeriesService service = ref.read(
      jellyfinLibrarySeriesServiceProvider,
    );
    final CollectionResult<JellyfinSeriesItem> result = await service.getSeries(
      GetJellyfinSeriesRequest(
        serverUrl: _session.serverUrl!,
        userId: _session.userId!,
        deviceId: _session.deviceId!,
        accessToken: _session.accessToken!,
        libraryId: effectiveLibraryId,
        searchQuery: querySnapshot.isNotEmpty ? querySnapshot : null,
        filters: effectiveFilters,
        page: page,
        pageSize: defaultPageSize,
      ),
    );

    if (_isDisposed || generation != _seriesFeedGeneration) {
      return;
    }

    if (result.isFailure) {
      final bool isAuthExpired = _isAuthExpiredResult(result);
      state = state.copyWith(
        seriesTab: state.seriesTab.copyWith(
          feed: resetFeed
              ? state.seriesTab.feed.copyWith(
                  items: const <JellyfinSeriesItem>[],
                  isLoadingInitial: false,
                  isLoadingMore: false,
                  initialError: result.error,
                  isAuthExpiredError: isAuthExpired,
                  loadedSearchQuery: querySnapshot,
                )
              : state.seriesTab.feed.copyWith(
                  isLoadingMore: false,
                  paginationError: result.error,
                  isAuthExpiredError: isAuthExpired,
                ),
        ),
      );
      return;
    }

    final List<JellyfinSeriesItem> mergedItems = resetFeed
        ? result.items
        : _appendDeduplicatedSeries(state.seriesTab.feed.items, result.items);

    state = state.copyWith(
      seriesTab: state.seriesTab.copyWith(
        feed: state.seriesTab.feed.copyWith(
          items: mergedItems,
          currentPage: page,
          hasMore: result.hasMore,
          isLoadingInitial: false,
          isLoadingMore: false,
          hasLoadedOnce: true,
          clearInitialError: true,
          clearPaginationError: true,
          isAuthExpiredError: false,
          loadedSearchQuery: querySnapshot,
        ),
      ),
    );
  }

  String? _resolveEffectiveMovieLibraryId({
    required String? overrideLibraryId,
  }) {
    if (state.moviesTab.libraries.length == 1) {
      return state.moviesTab.libraries.first.id;
    }
    return overrideLibraryId;
  }

  String? _resolveEffectiveSeriesLibraryId({
    required String? overrideLibraryId,
  }) {
    if (state.seriesTab.libraries.length == 1) {
      return state.seriesTab.libraries.first.id;
    }
    return overrideLibraryId;
  }

  bool _isAuthExpiredResult(BaseResult result) {
    final String? localizationKey = result.error?.localizationKey;
    return result.status == ResultStatus.unauthorized ||
        localizationKey ==
            OpenfinErrorLocalizationKeys.jellyfinSessionExpired ||
        localizationKey ==
            OpenfinErrorLocalizationKeys.jellyfinInsufficientPermissions;
  }

  List<JellyfinMovieItem> _appendDeduplicatedMovies(
    List<JellyfinMovieItem> existing,
    List<JellyfinMovieItem> incoming,
  ) {
    final Set<String> seenIds = <String>{
      for (final JellyfinMovieItem item in existing) item.id,
    };
    return <JellyfinMovieItem>[
      ...existing,
      for (final JellyfinMovieItem item in incoming)
        if (seenIds.add(item.id)) item,
    ];
  }

  List<JellyfinSeriesItem> _appendDeduplicatedSeries(
    List<JellyfinSeriesItem> existing,
    List<JellyfinSeriesItem> incoming,
  ) {
    final Set<String> seenIds = <String>{
      for (final JellyfinSeriesItem item in existing) item.id,
    };
    return <JellyfinSeriesItem>[
      ...existing,
      for (final JellyfinSeriesItem item in incoming)
        if (seenIds.add(item.id)) item,
    ];
  }
}
