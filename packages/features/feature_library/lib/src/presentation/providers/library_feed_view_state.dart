import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Generic immutable paginated feed state shared by both the Movies and Series
/// tabs inside `feature_library`.
///
/// Tracks [loadedSearchQuery] alongside the loaded page data so switching
/// between tabs can determine in O(1) whether the target tab's items already
/// match the shared top-bar search query or require an automatic page-1
/// refresh.
@immutable
final class LibraryFeedViewState<T> {
  /// Creates an immutable [LibraryFeedViewState].
  const LibraryFeedViewState({
    this.items = const <Never>[],
    this.currentPage = 0,
    this.hasMore = true,
    this.isLoadingInitial = false,
    this.isLoadingMore = false,
    this.hasLoadedOnce = false,
    this.initialError,
    this.paginationError,
    this.isAuthExpiredError = false,
    this.loadedSearchQuery = '',
  });

  /// Loaded media items for the current query, library scope, and filters.
  final List<T> items;

  /// 1-based index of the last successfully fetched page (`0` before page 1).
  final int currentPage;

  /// Whether additional pages remain available on the Jellyfin server.
  final bool hasMore;

  /// `true` while page 1 is actively loading.
  final bool isLoadingInitial;

  /// `true` while page `N > 1` is actively loading.
  final bool isLoadingMore;

  /// `true` once at least one page-1 request has completed (even if empty).
  final bool hasLoadedOnce;

  /// Structured error from a failed page-1 load, or `null` when healthy.
  final OpenfinError? initialError;

  /// Structured error from a failed page `N > 1` load, or `null` when healthy.
  final OpenfinError? paginationError;

  /// `true` when the latest error represents a `401` / `403` authentication or
  /// permission failure requiring re-authentication in Settings.
  final bool isAuthExpiredError;

  /// Trimmed search query string for which [items] were most recently fetched.
  ///
  /// Compared against `LibraryViewState.trimmedSearchQuery` on tab switch to
  /// detect staleness and trigger an automatic page-1 reload when mismatched.
  final String loadedSearchQuery;

  /// Returns an updated copy of this feed state with selective overrides or
  /// explicit error clears.
  LibraryFeedViewState<T> copyWith({
    List<T>? items,
    int? currentPage,
    bool? hasMore,
    bool? isLoadingInitial,
    bool? isLoadingMore,
    bool? hasLoadedOnce,
    OpenfinError? initialError,
    bool clearInitialError = false,
    OpenfinError? paginationError,
    bool clearPaginationError = false,
    bool? isAuthExpiredError,
    String? loadedSearchQuery,
  }) {
    return LibraryFeedViewState<T>(
      items: items != null ? List<T>.unmodifiable(items) : this.items,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasLoadedOnce: hasLoadedOnce ?? this.hasLoadedOnce,
      initialError: clearInitialError
          ? null
          : (initialError ?? this.initialError),
      paginationError: clearPaginationError
          ? null
          : (paginationError ?? this.paginationError),
      isAuthExpiredError: isAuthExpiredError ?? this.isAuthExpiredError,
      loadedSearchQuery: loadedSearchQuery ?? this.loadedSearchQuery,
    );
  }
}
