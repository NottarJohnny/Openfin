import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable paginated feed state for the currently displayed Catalogue grid
/// (discovery, trending, or search results).
@immutable
final class CatalogueFeedViewState {
  /// Creates a [CatalogueFeedViewState].
  CatalogueFeedViewState({
    Iterable<SeerrCatalogueItem> items = const <SeerrCatalogueItem>[],
    this.currentPage = 0,
    this.hasMore = false,
    this.isLoadingInitial = false,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.initialError,
    this.initialErrorStatus,
    this.paginationError,
    this.hasLoadedOnce = false,
  }) : items = List<SeerrCatalogueItem>.unmodifiable(items);

  /// Initial empty feed state before the first fetch starts.
  static final CatalogueFeedViewState initial = CatalogueFeedViewState();

  /// Unmodifiable list of loaded media items currently displayed in the grid.
  final List<SeerrCatalogueItem> items;

  /// Last successfully fetched 1-based page index (`0` before page 1 loads).
  final int currentPage;

  /// `true` when Seerr reported additional pages after [currentPage].
  final bool hasMore;

  /// `true` while page 1 is loading and no items should be displayed yet.
  final bool isLoadingInitial;

  /// `true` while page `N > 1` is being fetched for infinite scroll.
  final bool isLoadingMore;

  /// `true` during a pull-to-refresh reload of page 1.
  final bool isRefreshing;

  /// Structured error when page 1 failed to load.
  final OpenfinError? initialError;

  /// [ResultStatus] accompanying [initialError] (for example `unauthorized` vs
  /// `offline`).
  final ResultStatus? initialErrorStatus;

  /// Non-destructive error displayed in the bottom pagination footer when page
  /// `N > 1` failed while preserving [items].
  final OpenfinError? paginationError;

  /// `true` once at least one page-1 request has completed.
  final bool hasLoadedOnce;

  /// Returns `true` when [initialErrorStatus] represents an authentication or
  /// permission failure (`401`/`403`).
  bool get isAuthExpiredError =>
      initialErrorStatus == ResultStatus.unauthorized ||
      initialError?.code == OpenfinErrorCodes.seerrSessionExpired ||
      initialError?.code == OpenfinErrorCodes.seerrInsufficientPermissions;

  /// Returns an updated copy of this feed state.
  CatalogueFeedViewState copyWith({
    Iterable<SeerrCatalogueItem>? items,
    int? currentPage,
    bool? hasMore,
    bool? isLoadingInitial,
    bool? isLoadingMore,
    bool? isRefreshing,
    OpenfinError? initialError,
    bool clearInitialError = false,
    ResultStatus? initialErrorStatus,
    bool clearInitialErrorStatus = false,
    OpenfinError? paginationError,
    bool clearPaginationError = false,
    bool? hasLoadedOnce,
  }) {
    return CatalogueFeedViewState(
      items: items ?? this.items,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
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
