import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import 'movies_feed_view_state.dart';

/// Immutable root UI state rendered by `MoviesModulePage`.
@immutable
final class MoviesViewState {
  /// Creates an immutable [MoviesViewState].
  MoviesViewState({
    List<JellyfinMovieLibrary> libraries = const <JellyfinMovieLibrary>[],
    this.isLoadingLibraries = false,
    this.selectedLibraryId,
    this.searchQuery = '',
    this.filters = JellyfinMovieFilterCriteria.defaults,
    List<JellyfinMovieGenre> genres = const <JellyfinMovieGenre>[],
    this.isLoadingGenres = false,
    this.genreLoadFailed = false,
    MoviesFeedViewState? feed,
    this.selectedMovie,
  }) : libraries = List<JellyfinMovieLibrary>.unmodifiable(libraries),
       genres = List<JellyfinMovieGenre>.unmodifiable(genres),
       feed = feed ?? MoviesFeedViewState.initial;

  /// Clean default root view state.
  static final MoviesViewState initial = MoviesViewState();

  /// Movie libraries accessible to the authenticated Jellyfin user.
  final List<JellyfinMovieLibrary> libraries;

  /// `true` while movie libraries are being fetched from Jellyfin.
  final bool isLoadingLibraries;

  /// Active Jellyfin movie library identifier, or `null` when **All** movie
  /// libraries are selected.
  final String? selectedLibraryId;

  /// Current raw text in the expandable Movies search input.
  final String searchQuery;

  /// Active Jellyfin sort and filter criteria.
  final JellyfinMovieFilterCriteria filters;

  /// Available movie genres scoped to [selectedLibraryId] (or all movie
  /// libraries when `null`).
  final List<JellyfinMovieGenre> genres;

  /// `true` while movie genres are being fetched from Jellyfin.
  final bool isLoadingGenres;

  /// `true` when the non-blocking genre metadata request failed.
  final bool genreLoadFailed;

  /// Paginated feed state for the currently active query.
  final MoviesFeedViewState feed;

  /// Currently inspected movie displayed in the Adaptive Detail container, or
  /// `null` when browsing the full-width grid.
  final JellyfinMovieItem? selectedMovie;

  /// Returns `true` when [searchQuery] contains non-whitespace characters.
  bool get isSearchActive => searchQuery.trim().isNotEmpty;

  /// Returns `true` when the user has 2 or more Jellyfin movie libraries and
  /// the scrollable library pill selector should be rendered.
  bool get hasMultipleLibraries => libraries.length >= 2;

  /// Returns the single library display name when exactly 1 movie library
  /// exists, or `null` otherwise.
  String? get singleLibraryName =>
      libraries.length == 1 ? libraries.first.name : null;

  /// Returns an updated copy of this view state with selective overrides or
  /// explicit field clears.
  MoviesViewState copyWith({
    List<JellyfinMovieLibrary>? libraries,
    bool? isLoadingLibraries,
    String? selectedLibraryId,
    bool clearSelectedLibraryId = false,
    String? searchQuery,
    JellyfinMovieFilterCriteria? filters,
    List<JellyfinMovieGenre>? genres,
    bool? isLoadingGenres,
    bool? genreLoadFailed,
    MoviesFeedViewState? feed,
    JellyfinMovieItem? selectedMovie,
    bool clearSelectedMovie = false,
  }) {
    return MoviesViewState(
      libraries: libraries ?? this.libraries,
      isLoadingLibraries: isLoadingLibraries ?? this.isLoadingLibraries,
      selectedLibraryId: clearSelectedLibraryId
          ? null
          : (selectedLibraryId ?? this.selectedLibraryId),
      searchQuery: searchQuery ?? this.searchQuery,
      filters: filters ?? this.filters,
      genres: genres ?? this.genres,
      isLoadingGenres: isLoadingGenres ?? this.isLoadingGenres,
      genreLoadFailed: genreLoadFailed ?? this.genreLoadFailed,
      feed: feed ?? this.feed,
      selectedMovie: clearSelectedMovie
          ? null
          : (selectedMovie ?? this.selectedMovie),
    );
  }
}
