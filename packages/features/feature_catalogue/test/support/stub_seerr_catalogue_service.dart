import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [SeerrCatalogueService] stub recording every
/// discovery, trending, search, and genre request with zero network I/O.
final class StubSeerrCatalogueService implements SeerrCatalogueService {
  /// Creates a [StubSeerrCatalogueService] with optional custom handlers.
  StubSeerrCatalogueService({
    this.onDiscoverMedia,
    this.onGetTrending,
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
