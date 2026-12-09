import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory stub of [JellyfinSeriesService] for unit and widget
/// testing `feature_series` with zero live network I/O.
///
/// Records every incoming request in chronological order so tests can assert
/// exact server query parameters, pagination offsets, and generation-guarded
/// concurrency behavior.
final class StubJellyfinSeriesService implements JellyfinSeriesService {
  /// Creates a [StubJellyfinSeriesService] with optional programmable handlers.
  StubJellyfinSeriesService({
    this.onGetSeriesLibraries,
    this.onGetSeriesGenres,
    this.onGetSeries,
  });

  /// Programmable handler for [getSeriesLibraries].
  Future<CollectionResult<JellyfinSeriesLibrary>> Function(
    GetJellyfinSeriesLibrariesRequest request,
  )?
  onGetSeriesLibraries;

  /// Programmable handler for [getSeriesGenres].
  Future<CollectionResult<JellyfinSeriesGenre>> Function(
    GetJellyfinSeriesGenresRequest request,
  )?
  onGetSeriesGenres;

  /// Programmable handler for [getSeries].
  Future<CollectionResult<JellyfinSeriesItem>> Function(
    GetJellyfinSeriesRequest request,
  )?
  onGetSeries;

  /// Chronological log of all [GetJellyfinSeriesLibrariesRequest] calls.
  final List<GetJellyfinSeriesLibrariesRequest> libraryRequests =
      <GetJellyfinSeriesLibrariesRequest>[];

  /// Chronological log of all [GetJellyfinSeriesGenresRequest] calls.
  final List<GetJellyfinSeriesGenresRequest> genreRequests =
      <GetJellyfinSeriesGenresRequest>[];

  /// Chronological log of all [GetJellyfinSeriesRequest] calls.
  final List<GetJellyfinSeriesRequest> seriesRequests =
      <GetJellyfinSeriesRequest>[];

  @override
  Future<CollectionResult<JellyfinSeriesLibrary>> getSeriesLibraries(
    GetJellyfinSeriesLibrariesRequest request,
  ) async {
    libraryRequests.add(request);
    if (onGetSeriesLibraries != null) {
      return onGetSeriesLibraries!(request);
    }
    return CollectionResult<JellyfinSeriesLibrary>.success(
      actionType: request.actionType,
      items: const <JellyfinSeriesLibrary>[],
      totalCount: 0,
    );
  }

  @override
  Future<CollectionResult<JellyfinSeriesGenre>> getSeriesGenres(
    GetJellyfinSeriesGenresRequest request,
  ) async {
    genreRequests.add(request);
    if (onGetSeriesGenres != null) {
      return onGetSeriesGenres!(request);
    }
    return CollectionResult<JellyfinSeriesGenre>.success(
      actionType: request.actionType,
      items: const <JellyfinSeriesGenre>[],
      totalCount: 0,
    );
  }

  @override
  Future<CollectionResult<JellyfinSeriesItem>> getSeries(
    GetJellyfinSeriesRequest request,
  ) async {
    seriesRequests.add(request);
    if (onGetSeries != null) {
      return onGetSeries!(request);
    }
    return CollectionResult<JellyfinSeriesItem>.success(
      actionType: request.actionType,
      items: const <JellyfinSeriesItem>[],
      totalCount: 0,
      page: request.page,
      pageSize: request.pageSize,
    );
  }
}
