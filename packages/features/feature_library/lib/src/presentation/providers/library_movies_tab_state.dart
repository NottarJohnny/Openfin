import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import 'library_feed_view_state.dart';

/// Independent preserved state for the **Movies** tab inside `feature_library`.
///
/// Preserves discovered movie libraries, selected sub-library scope, filter
/// criteria, library-scoped genres, paginated movie feed, and selected movie
/// across tab switches to and from **Series**.
@immutable
final class LibraryMoviesTabState {
  /// Creates an immutable [LibraryMoviesTabState].
  const LibraryMoviesTabState({
    this.libraries = const <JellyfinMovieLibrary>[],
    this.hasLoadedLibraries = false,
    this.selectedLibraryId,
    this.filters = JellyfinMovieFilterCriteria.defaults,
    this.genres = const <JellyfinMovieGenre>[],
    this.isLoadingGenres = false,
    this.genreLoadFailed = false,
    this.genresLoadedForLibraryKey,
    this.feed = const LibraryFeedViewState<JellyfinMovieItem>(),
    this.selectedMovie,
  });

  /// Initial empty state for the Movies tab.
  static const LibraryMoviesTabState initial = LibraryMoviesTabState();

  /// Discovered Jellyfin movie libraries accessible to the active user.
  final List<JellyfinMovieLibrary> libraries;

  /// `true` once the movie libraries discovery request has completed.
  final bool hasLoadedLibraries;

  /// Active sub-library filter (`ParentId`), or `null` for *All Libraries*.
  final String? selectedLibraryId;

  /// Active movie sort and filter criteria.
  final JellyfinMovieFilterCriteria filters;

  /// Movie genres loaded for the current [selectedLibraryId] scope.
  final List<JellyfinMovieGenre> genres;

  /// `true` while movie genres are being fetched.
  final bool isLoadingGenres;

  /// `true` when the latest movie genre fetch failed.
  final bool genreLoadFailed;

  /// Scope key (`selectedLibraryId ?? ''`) for which [genres] were fetched, or
  /// `null` before the first genre load.
  final String? genresLoadedForLibraryKey;

  /// Paginated Jellyfin movies feed state.
  final LibraryFeedViewState<JellyfinMovieItem> feed;

  /// Currently selected movie for `UiSlotIds.libraryDetail`, or `null`.
  final JellyfinMovieItem? selectedMovie;

  /// Returns `true` when `>= 2` Jellyfin movie libraries exist, enabling the
  /// dynamic Library Scope selector inside the Filter Popup.
  bool get hasMultipleLibraries => libraries.length >= 2;

  /// Returns `true` when library discovery completed with zero movie libraries.
  bool get hasNoLibraries => hasLoadedLibraries && libraries.isEmpty;

  /// Total active filter badge count combining [filters.activeFilterCount] and
  /// `+1` when a non-default sub-library is selected among multiple libraries.
  int get effectiveActiveFilterCount {
    final int scopeContribution =
        (hasMultipleLibraries && selectedLibraryId != null) ? 1 : 0;
    return filters.activeFilterCount + scopeContribution;
  }

  /// Returns `true` when any filter criterion or non-default sub-library scope
  /// is active.
  bool get hasActiveFilters => effectiveActiveFilterCount > 0;

  /// Returns an updated copy of this tab state.
  LibraryMoviesTabState copyWith({
    List<JellyfinMovieLibrary>? libraries,
    bool? hasLoadedLibraries,
    String? selectedLibraryId,
    bool clearSelectedLibraryId = false,
    JellyfinMovieFilterCriteria? filters,
    List<JellyfinMovieGenre>? genres,
    bool? isLoadingGenres,
    bool? genreLoadFailed,
    String? genresLoadedForLibraryKey,
    bool clearGenresLoadedForLibraryKey = false,
    LibraryFeedViewState<JellyfinMovieItem>? feed,
    JellyfinMovieItem? selectedMovie,
    bool clearSelectedMovie = false,
  }) {
    return LibraryMoviesTabState(
      libraries: libraries != null
          ? List<JellyfinMovieLibrary>.unmodifiable(libraries)
          : this.libraries,
      hasLoadedLibraries: hasLoadedLibraries ?? this.hasLoadedLibraries,
      selectedLibraryId: clearSelectedLibraryId
          ? null
          : (selectedLibraryId ?? this.selectedLibraryId),
      filters: filters ?? this.filters,
      genres: genres != null
          ? List<JellyfinMovieGenre>.unmodifiable(genres)
          : this.genres,
      isLoadingGenres: isLoadingGenres ?? this.isLoadingGenres,
      genreLoadFailed: genreLoadFailed ?? this.genreLoadFailed,
      genresLoadedForLibraryKey: clearGenresLoadedForLibraryKey
          ? null
          : (genresLoadedForLibraryKey ?? this.genresLoadedForLibraryKey),
      feed: feed ?? this.feed,
      selectedMovie: clearSelectedMovie
          ? null
          : (selectedMovie ?? this.selectedMovie),
    );
  }
}
