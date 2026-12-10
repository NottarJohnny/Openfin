import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import 'library_feed_view_state.dart';

/// Independent preserved state for the **Series** tab inside `feature_library`.
///
/// Preserves discovered TV series libraries, selected sub-library scope, filter
/// criteria, library-scoped genres, paginated series feed, and selected series
/// across tab switches to and from **Movies**.
@immutable
final class LibrarySeriesTabState {
  /// Creates an immutable [LibrarySeriesTabState].
  const LibrarySeriesTabState({
    this.libraries = const <JellyfinSeriesLibrary>[],
    this.hasLoadedLibraries = false,
    this.selectedLibraryId,
    this.filters = JellyfinSeriesFilterCriteria.defaults,
    this.genres = const <JellyfinSeriesGenre>[],
    this.isLoadingGenres = false,
    this.genreLoadFailed = false,
    this.genresLoadedForLibraryKey,
    this.feed = const LibraryFeedViewState<JellyfinSeriesItem>(),
    this.selectedSeries,
  });

  /// Initial empty state for the Series tab.
  static const LibrarySeriesTabState initial = LibrarySeriesTabState();

  /// Discovered Jellyfin TV series libraries accessible to the active user.
  final List<JellyfinSeriesLibrary> libraries;

  /// `true` once the series libraries discovery request has completed.
  final bool hasLoadedLibraries;

  /// Active sub-library filter (`ParentId`), or `null` for *All Libraries*.
  final String? selectedLibraryId;

  /// Active TV series sort and filter criteria.
  final JellyfinSeriesFilterCriteria filters;

  /// TV series genres loaded for the current [selectedLibraryId] scope.
  final List<JellyfinSeriesGenre> genres;

  /// `true` while TV series genres are being fetched.
  final bool isLoadingGenres;

  /// `true` when the latest TV series genre fetch failed.
  final bool genreLoadFailed;

  /// Scope key (`selectedLibraryId ?? ''`) for which [genres] were fetched, or
  /// `null` before the first genre load.
  final String? genresLoadedForLibraryKey;

  /// Paginated Jellyfin TV series feed state.
  final LibraryFeedViewState<JellyfinSeriesItem> feed;

  /// Currently selected TV series for `UiSlotIds.libraryDetail`, or `null`.
  final JellyfinSeriesItem? selectedSeries;

  /// Returns `true` when `>= 2` Jellyfin TV series libraries exist, enabling
  /// the dynamic Library Scope selector inside the Filter Popup.
  bool get hasMultipleLibraries => libraries.length >= 2;

  /// Returns `true` when library discovery completed with zero series
  /// libraries.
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
  LibrarySeriesTabState copyWith({
    List<JellyfinSeriesLibrary>? libraries,
    bool? hasLoadedLibraries,
    String? selectedLibraryId,
    bool clearSelectedLibraryId = false,
    JellyfinSeriesFilterCriteria? filters,
    List<JellyfinSeriesGenre>? genres,
    bool? isLoadingGenres,
    bool? genreLoadFailed,
    String? genresLoadedForLibraryKey,
    bool clearGenresLoadedForLibraryKey = false,
    LibraryFeedViewState<JellyfinSeriesItem>? feed,
    JellyfinSeriesItem? selectedSeries,
    bool clearSelectedSeries = false,
  }) {
    return LibrarySeriesTabState(
      libraries: libraries != null
          ? List<JellyfinSeriesLibrary>.unmodifiable(libraries)
          : this.libraries,
      hasLoadedLibraries: hasLoadedLibraries ?? this.hasLoadedLibraries,
      selectedLibraryId: clearSelectedLibraryId
          ? null
          : (selectedLibraryId ?? this.selectedLibraryId),
      filters: filters ?? this.filters,
      genres: genres != null
          ? List<JellyfinSeriesGenre>.unmodifiable(genres)
          : this.genres,
      isLoadingGenres: isLoadingGenres ?? this.isLoadingGenres,
      genreLoadFailed: genreLoadFailed ?? this.genreLoadFailed,
      genresLoadedForLibraryKey: clearGenresLoadedForLibraryKey
          ? null
          : (genresLoadedForLibraryKey ?? this.genresLoadedForLibraryKey),
      feed: feed ?? this.feed,
      selectedSeries: clearSelectedSeries
          ? null
          : (selectedSeries ?? this.selectedSeries),
    );
  }
}
