import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/catalogue_tab.dart';
import 'catalogue_feed_view_state.dart';

/// Immutable root presentation state for the Seerr Catalogue module.
@immutable
final class CatalogueViewState {
  /// Creates a [CatalogueViewState].
  CatalogueViewState({
    this.activeTab = CatalogueTab.movies,
    this.searchQuery = '',
    this.filters = SeerrCatalogueFilterCriteria.defaults,
    CatalogueFeedViewState? feed,
    Iterable<SeerrGenre> genres = const <SeerrGenre>[],
    this.isLoadingGenres = false,
    this.genreLoadFailed = false,
    this.selectedItem,
    this.activeLanguageCode = 'en',
  }) : feed = feed ?? CatalogueFeedViewState.initial,
       genres = List<SeerrGenre>.unmodifiable(genres);

  /// Currently selected Top Control Bar tab (`Movies` by default).
  final CatalogueTab activeTab;

  /// Current search query entered in the Top Control Bar search input.
  final String searchQuery;

  /// Active sort and TMDB discovery filter criteria applied on Movies/Series.
  final SeerrCatalogueFilterCriteria filters;

  /// Paginated grid state for the active browse or search feed.
  final CatalogueFeedViewState feed;

  /// Localized TMDB genre list for the active discovery media type.
  final List<SeerrGenre> genres;

  /// `true` while genre metadata is being fetched from Seerr.
  final bool isLoadingGenres;

  /// `true` when the latest genre fetch failed.
  final bool genreLoadFailed;

  /// Currently inspected item displayed in the Adaptive Detail pane/popup, or
  /// `null` when the grid is full-width.
  final SeerrCatalogueItem? selectedItem;

  /// Active locale code (`en`/`fr`) used for the latest Seerr requests.
  final String activeLanguageCode;

  /// Returns `true` when a non-empty search query is currently active.
  bool get isSearchActive => searchQuery.trim().isNotEmpty;

  /// Returns `true` when discovery filters are currently applicable (Movies or
  /// Series tab with no active text search).
  bool get canUseDiscoveryFilters =>
      activeTab.supportsDiscoveryFilters && !isSearchActive;

  /// Returns an updated copy of this view state.
  CatalogueViewState copyWith({
    CatalogueTab? activeTab,
    String? searchQuery,
    SeerrCatalogueFilterCriteria? filters,
    CatalogueFeedViewState? feed,
    Iterable<SeerrGenre>? genres,
    bool? isLoadingGenres,
    bool? genreLoadFailed,
    SeerrCatalogueItem? selectedItem,
    bool clearSelectedItem = false,
    String? activeLanguageCode,
  }) {
    return CatalogueViewState(
      activeTab: activeTab ?? this.activeTab,
      searchQuery: searchQuery ?? this.searchQuery,
      filters: filters ?? this.filters,
      feed: feed ?? this.feed,
      genres: genres ?? this.genres,
      isLoadingGenres: isLoadingGenres ?? this.isLoadingGenres,
      genreLoadFailed: genreLoadFailed ?? this.genreLoadFailed,
      selectedItem: clearSelectedItem
          ? null
          : (selectedItem ?? this.selectedItem),
      activeLanguageCode: activeLanguageCode ?? this.activeLanguageCode,
    );
  }
}
