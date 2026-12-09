import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import 'series_feed_view_state.dart';

/// Immutable root UI state rendered by `SeriesModulePage`.
@immutable
final class SeriesViewState {
  /// Creates an immutable [SeriesViewState].
  SeriesViewState({
    List<JellyfinSeriesLibrary> libraries = const <JellyfinSeriesLibrary>[],
    this.isLoadingLibraries = false,
    this.selectedLibraryId,
    this.searchQuery = '',
    this.filters = JellyfinSeriesFilterCriteria.defaults,
    List<JellyfinSeriesGenre> genres = const <JellyfinSeriesGenre>[],
    this.isLoadingGenres = false,
    this.genreLoadFailed = false,
    SeriesFeedViewState? feed,
    this.selectedSeries,
  }) : libraries = List<JellyfinSeriesLibrary>.unmodifiable(libraries),
       genres = List<JellyfinSeriesGenre>.unmodifiable(genres),
       feed = feed ?? SeriesFeedViewState.initial;

  /// Clean default root view state.
  static final SeriesViewState initial = SeriesViewState();

  /// TV series libraries accessible to the authenticated Jellyfin user.
  final List<JellyfinSeriesLibrary> libraries;

  /// `true` while TV series libraries are being fetched from Jellyfin.
  final bool isLoadingLibraries;

  /// Active Jellyfin TV library identifier, or `null` when **All** TV libraries
  /// are selected.
  final String? selectedLibraryId;

  /// Current raw text in the expandable Series search input.
  final String searchQuery;

  /// Active Jellyfin sort and filter criteria.
  final JellyfinSeriesFilterCriteria filters;

  /// Available TV series genres scoped to [selectedLibraryId] (or all TV
  /// libraries when `null`).
  final List<JellyfinSeriesGenre> genres;

  /// `true` while TV series genres are being fetched from Jellyfin.
  final bool isLoadingGenres;

  /// `true` when the non-blocking genre metadata request failed.
  final bool genreLoadFailed;

  /// Paginated feed state for the currently active query.
  final SeriesFeedViewState feed;

  /// Currently inspected series displayed in the Adaptive Detail container, or
  /// `null` when browsing the full-width grid.
  final JellyfinSeriesItem? selectedSeries;

  /// Returns `true` when [searchQuery] contains non-whitespace characters.
  bool get isSearchActive => searchQuery.trim().isNotEmpty;

  /// Returns `true` when the user has 2 or more Jellyfin TV libraries and the
  /// scrollable library pill selector should be rendered.
  bool get hasMultipleLibraries => libraries.length >= 2;

  /// Returns the single library display name when exactly 1 TV library exists,
  /// or `null` otherwise.
  String? get singleLibraryName =>
      libraries.length == 1 ? libraries.first.name : null;

  /// Returns an updated copy of this view state with selective overrides or
  /// explicit field clears.
  SeriesViewState copyWith({
    List<JellyfinSeriesLibrary>? libraries,
    bool? isLoadingLibraries,
    String? selectedLibraryId,
    bool clearSelectedLibraryId = false,
    String? searchQuery,
    JellyfinSeriesFilterCriteria? filters,
    List<JellyfinSeriesGenre>? genres,
    bool? isLoadingGenres,
    bool? genreLoadFailed,
    SeriesFeedViewState? feed,
    JellyfinSeriesItem? selectedSeries,
    bool clearSelectedSeries = false,
  }) {
    return SeriesViewState(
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
      selectedSeries: clearSelectedSeries
          ? null
          : (selectedSeries ?? this.selectedSeries),
    );
  }
}
