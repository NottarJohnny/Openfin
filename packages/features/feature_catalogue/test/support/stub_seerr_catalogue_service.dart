import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [SeerrCatalogueService] stub recording every
/// discovery, trending, upcoming, recommendation, watchlist, user-request,
/// search, and genre request with zero network I/O.
final class StubSeerrCatalogueService implements SeerrCatalogueService {
  /// Creates a [StubSeerrCatalogueService] with optional custom handlers.
  StubSeerrCatalogueService({
    this.onDiscoverMedia,
    this.onGetTrending,
    this.onGetUpcomingMedia,
    this.onGetRecommendations,
    this.onGetUserWatchlist,
    this.onGetUserRequests,
    this.onAddToWatchlist,
    this.onRemoveFromWatchlist,
    this.onSearchMedia,
    this.onGetGenres,
  });

  /// Optional handler invoked by [discoverMedia].
  Future<CollectionResult<SeerrCatalogueItem>> Function(
    DiscoverSeerrCatalogueRequest request,
  )?
  onDiscoverMedia;

  /// Optional handler invoked by [getTrending].
  Future<CollectionResult<SeerrCatalogueItem>> Function(
    GetSeerrTrendingRequest request,
  )?
  onGetTrending;

  /// Optional handler invoked by [getUpcomingMedia].
  Future<CollectionResult<SeerrCatalogueItem>> Function(
    GetSeerrUpcomingMediaRequest request,
  )?
  onGetUpcomingMedia;

  /// Optional handler invoked by [getRecommendations].
  Future<CollectionResult<SeerrCatalogueItem>> Function(
    GetSeerrRecommendationsRequest request,
  )?
  onGetRecommendations;

  /// Optional handler invoked by [getUserWatchlist].
  Future<CollectionResult<SeerrCatalogueItem>> Function(
    GetSeerrUserWatchlistRequest request,
  )?
  onGetUserWatchlist;

  /// Optional handler invoked by [getUserRequests].
  Future<CollectionResult<SeerrCatalogueItem>> Function(
    GetSeerrUserRequestsRequest request,
  )?
  onGetUserRequests;

  /// Optional handler invoked by [addToWatchlist].
  Future<ActionResult> Function(AddSeerrWatchlistItemRequest request)?
  onAddToWatchlist;

  /// Optional handler invoked by [removeFromWatchlist].
  Future<ActionResult> Function(RemoveSeerrWatchlistItemRequest request)?
  onRemoveFromWatchlist;

  /// Optional handler invoked by [searchMedia].
  Future<CollectionResult<SeerrCatalogueItem>> Function(
    SearchSeerrCatalogueRequest request,
  )?
  onSearchMedia;

  /// Optional handler invoked by [getGenres].
  Future<CollectionResult<SeerrGenre>> Function(GetSeerrGenresRequest request)?
  onGetGenres;

  /// Chronological log of [DiscoverSeerrCatalogueRequest] calls.
  final List<DiscoverSeerrCatalogueRequest> discoverRequests =
      <DiscoverSeerrCatalogueRequest>[];

  /// Chronological log of [GetSeerrTrendingRequest] calls.
  final List<GetSeerrTrendingRequest> trendingRequests =
      <GetSeerrTrendingRequest>[];

  /// Chronological log of [GetSeerrUpcomingMediaRequest] calls.
  final List<GetSeerrUpcomingMediaRequest> upcomingRequests =
      <GetSeerrUpcomingMediaRequest>[];

  /// Chronological log of [GetSeerrRecommendationsRequest] calls.
  final List<GetSeerrRecommendationsRequest> recommendationRequests =
      <GetSeerrRecommendationsRequest>[];

  /// Chronological log of [GetSeerrUserWatchlistRequest] calls.
  final List<GetSeerrUserWatchlistRequest> watchlistRequests =
      <GetSeerrUserWatchlistRequest>[];

  /// Chronological log of [GetSeerrUserRequestsRequest] calls.
  final List<GetSeerrUserRequestsRequest> userRequestsCalls =
      <GetSeerrUserRequestsRequest>[];

  /// Chronological log of [AddSeerrWatchlistItemRequest] calls.
  final List<AddSeerrWatchlistItemRequest> addWatchlistRequests =
      <AddSeerrWatchlistItemRequest>[];

  /// Chronological log of [RemoveSeerrWatchlistItemRequest] calls.
  final List<RemoveSeerrWatchlistItemRequest> removeWatchlistRequests =
      <RemoveSeerrWatchlistItemRequest>[];

  /// Chronological log of [SearchSeerrCatalogueRequest] calls.
  final List<SearchSeerrCatalogueRequest> searchRequests =
      <SearchSeerrCatalogueRequest>[];

  /// Chronological log of [GetSeerrGenresRequest] calls.
  final List<GetSeerrGenresRequest> genreRequests = <GetSeerrGenresRequest>[];

  @override
  Future<CollectionResult<SeerrCatalogueItem>> discoverMedia(
    DiscoverSeerrCatalogueRequest request,
  ) async {
    discoverRequests.add(request);
    if (onDiscoverMedia != null) {
      return onDiscoverMedia!(request);
    }
    return CollectionResult<SeerrCatalogueItem>.success(
      actionType: request.actionType,
      items: const <SeerrCatalogueItem>[],
      totalCount: 0,
      page: request.page,
      pageSize: request.pageSize,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getTrending(
    GetSeerrTrendingRequest request,
  ) async {
    trendingRequests.add(request);
    if (onGetTrending != null) {
      return onGetTrending!(request);
    }
    return CollectionResult<SeerrCatalogueItem>.success(
      actionType: request.actionType,
      items: const <SeerrCatalogueItem>[],
      totalCount: 0,
      page: request.page,
      pageSize: request.pageSize,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getUpcomingMedia(
    GetSeerrUpcomingMediaRequest request,
  ) async {
    upcomingRequests.add(request);
    if (onGetUpcomingMedia != null) {
      return onGetUpcomingMedia!(request);
    }
    return CollectionResult<SeerrCatalogueItem>.success(
      actionType: request.actionType,
      items: const <SeerrCatalogueItem>[],
      totalCount: 0,
      page: request.page,
      pageSize: request.pageSize,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getRecommendations(
    GetSeerrRecommendationsRequest request,
  ) async {
    recommendationRequests.add(request);
    if (onGetRecommendations != null) {
      return onGetRecommendations!(request);
    }
    return CollectionResult<SeerrCatalogueItem>.success(
      actionType: request.actionType,
      items: const <SeerrCatalogueItem>[],
      totalCount: 0,
      page: request.page,
      pageSize: request.pageSize,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getUserWatchlist(
    GetSeerrUserWatchlistRequest request,
  ) async {
    watchlistRequests.add(request);
    if (onGetUserWatchlist != null) {
      return onGetUserWatchlist!(request);
    }
    return CollectionResult<SeerrCatalogueItem>.success(
      actionType: request.actionType,
      items: const <SeerrCatalogueItem>[],
      totalCount: 0,
      page: request.page,
      pageSize: request.pageSize,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getUserRequests(
    GetSeerrUserRequestsRequest request,
  ) async {
    userRequestsCalls.add(request);
    if (onGetUserRequests != null) {
      return onGetUserRequests!(request);
    }
    return CollectionResult<SeerrCatalogueItem>.success(
      actionType: request.actionType,
      items: const <SeerrCatalogueItem>[],
      totalCount: 0,
      page: request.page,
      pageSize: request.pageSize,
    );
  }

  @override
  Future<ActionResult> addToWatchlist(
    AddSeerrWatchlistItemRequest request,
  ) async {
    addWatchlistRequests.add(request);
    if (onAddToWatchlist != null) {
      return onAddToWatchlist!(request);
    }
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> removeFromWatchlist(
    RemoveSeerrWatchlistItemRequest request,
  ) async {
    removeWatchlistRequests.add(request);
    if (onRemoveFromWatchlist != null) {
      return onRemoveFromWatchlist!(request);
    }
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> searchMedia(
    SearchSeerrCatalogueRequest request,
  ) async {
    searchRequests.add(request);
    if (onSearchMedia != null) {
      return onSearchMedia!(request);
    }
    return CollectionResult<SeerrCatalogueItem>.success(
      actionType: request.actionType,
      items: const <SeerrCatalogueItem>[],
      totalCount: 0,
      page: request.page,
      pageSize: request.pageSize,
    );
  }

  @override
  Future<CollectionResult<SeerrGenre>> getGenres(
    GetSeerrGenresRequest request,
  ) async {
    genreRequests.add(request);
    if (onGetGenres != null) {
      return onGetGenres!(request);
    }
    return CollectionResult<SeerrGenre>.success(
      actionType: request.actionType,
      items: const <SeerrGenre>[],
      totalCount: 0,
    );
  }
}
