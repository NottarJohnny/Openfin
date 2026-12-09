import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable pagination, loading, and error state slice for the Movies poster
/// grid feed.
@immutable
final class MoviesFeedViewState {
  /// Creates an immutable [MoviesFeedViewState].
  MoviesFeedViewState({
    List<JellyfinMovieItem> items = const <JellyfinMovieItem>[],
    this.currentPage = 0,
    this.hasMore = false,
    this.isLoadingInitial = false,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.initialError,
    this.initialErrorStatus,
    this.paginationError,
    this.hasLoadedOnce = false,
  }) : items = List<JellyfinMovieItem>.unmodifiable(items);

  /// Clean empty initial feed state prior to any Jellyfin query.
  static final MoviesFeedViewState initial = MoviesFeedViewState();

  /// Deduplicated loaded Jellyfin movies currently displayed in the grid.
  final List<JellyfinMovieItem> items;

  /// Most recently loaded 1-based page number (`0` before page 1 resolves).
  final int currentPage;

  /// Whether Jellyfin reports additional pages beyond [currentPage].
  final bool hasMore;

  /// `true` while page 1 is loading for the first time or after a filter/scope
  /// change (triggers skeleton placeholders).
  final bool isLoadingInitial;

  /// `true` during pull-to-refresh of page 1.
  final bool isRefreshing;

  /// `true` while page `N > 1` is loading for infinite scroll.
  final bool isLoadingMore;

  /// Structured error when page 1 failed to load.
  final OpenfinError? initialError;

  /// Typed [ResultStatus] accompanying [initialError].
  final ResultStatus? initialErrorStatus;

  /// Structured error when page `N > 1` failed (existing [items] remain
  /// visible above the inline Retry footer).
  final OpenfinError? paginationError;

  /// `true` once at least one page-1 request has completed (success or error).
  final bool hasLoadedOnce;

  /// Returns `true` when [initialError] represents a `401` or `403`
  /// authentication/permission failure requiring Jellyfin re-authentication.
  bool get isAuthExpiredError {
    if (initialErrorStatus == ResultStatus.unauthorized) {
      return true;
    }
    final String? errorCode = initialError?.code;
    return errorCode == OpenfinErrorCodes.jellyfinSessionExpired ||
        errorCode == OpenfinErrorCodes.jellyfinInsufficientPermissions;
  }

  /// Returns an updated copy of this feed state with selective overrides or
  /// explicit error clears.
  MoviesFeedViewState copyWith({
    List<JellyfinMovieItem>? items,
    int? currentPage,
    bool? hasMore,
    bool? isLoadingInitial,
    bool? isRefreshing,
    bool? isLoadingMore,
    OpenfinError? initialError,
    bool clearInitialError = false,
    ResultStatus? initialErrorStatus,
    bool clearInitialErrorStatus = false,
    OpenfinError? paginationError,
    bool clearPaginationError = false,
    bool? hasLoadedOnce,
  }) {
    return MoviesFeedViewState(
      items: items ?? this.items,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      initialError: clearInitialError
          ? null
          : (initialError ?? this.initialError),
      initialErrorStatus: clearInitialErrorStatus
          ? null
          : (initialErrorStatus ?? this.initialErrorStatus),
      paginationError: clearPaginationError
          ? null
          : (paginationError ?? this.paginationError),
      hasLoadedOnce: hasLoadedOnce ?? this.hasLoadedOnce,
    );
  }
}
