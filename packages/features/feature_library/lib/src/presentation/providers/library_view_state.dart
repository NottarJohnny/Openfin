import 'package:meta/meta.dart';

import '../../domain/library_selected_item.dart';
import '../../domain/library_tab.dart';
import 'library_movies_tab_state.dart';
import 'library_series_tab_state.dart';

/// Root immutable view state for Openfin's unified Jellyfin **Library** module.
///
/// Holds the active tab ([activeTab]), the shared top-bar [searchQuery], and
/// independent preserved tab states for [moviesTab] and [seriesTab].
@immutable
final class LibraryViewState {
  /// Creates an immutable [LibraryViewState].
  const LibraryViewState({
    this.activeTab = LibraryTab.movies,
    this.searchQuery = '',
    this.moviesTab = LibraryMoviesTabState.initial,
    this.seriesTab = LibrarySeriesTabState.initial,
  });

  /// Initial default view state (Movies tab active, empty search).
  static const LibraryViewState initial = LibraryViewState();

  /// Currently displayed Library tab (`movies` or `series`).
  final LibraryTab activeTab;

  /// Raw search query string shared across both Library tabs.
  final String searchQuery;

  /// Independent preserved state for the Movies tab.
  final LibraryMoviesTabState moviesTab;

  /// Independent preserved state for the Series tab.
  final LibrarySeriesTabState seriesTab;

  /// Trimmed search query used for Jellyfin API calls and staleness checks.
  String get trimmedSearchQuery => searchQuery.trim();

  /// Returns `true` when a non-empty search query is currently active.
  bool get isSearchActive => trimmedSearchQuery.isNotEmpty;

  /// Active filter badge count for the currently visible [activeTab].
  int get activeTabFilterCount => switch (activeTab) {
    LibraryTab.movies => moviesTab.effectiveActiveFilterCount,
    LibraryTab.series => seriesTab.effectiveActiveFilterCount,
  };

  /// Selected item for the currently visible [activeTab], wrapped in the
  /// unified [LibrarySelectedItem] contract for `UiSlotIds.libraryDetail`.
  LibrarySelectedItem? get activeSelectedItem => switch (activeTab) {
    LibraryTab.movies =>
      moviesTab.selectedMovie != null
          ? LibrarySelectedMovie(moviesTab.selectedMovie!)
          : null,
    LibraryTab.series =>
      seriesTab.selectedSeries != null
          ? LibrarySelectedSeries(seriesTab.selectedSeries!)
          : null,
  };

  /// Returns an updated copy of this root view state.
  LibraryViewState copyWith({
    LibraryTab? activeTab,
    String? searchQuery,
    LibraryMoviesTabState? moviesTab,
    LibrarySeriesTabState? seriesTab,
  }) {
    return LibraryViewState(
      activeTab: activeTab ?? this.activeTab,
      searchQuery: searchQuery ?? this.searchQuery,
      moviesTab: moviesTab ?? this.moviesTab,
      seriesTab: seriesTab ?? this.seriesTab,
    );
  }
}
