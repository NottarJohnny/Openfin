import 'package:openfin_core/openfin_core.dart';

/// Configurable in-memory stub for [JellyfinSeriesService] used by
/// `feature_library` unit and widget tests.
final class StubJellyfinLibrarySeriesService implements JellyfinSeriesService {
  /// Creates a [StubJellyfinLibrarySeriesService].
  StubJellyfinLibrarySeriesService({
    this.onGetSeriesLibraries,
    this.onGetSeriesGenres,
    this.onGetSeries,
  });

  /// Optional handler overriding [getSeriesLibraries].
  Future<CollectionResult<JellyfinSeriesLibrary>> Function(
    GetJellyfinSeriesLibrariesRequest request,
  )?
  onGetSeriesLibraries;

  /// Optional handler overriding [getSeriesGenres].
  Future<CollectionResult<JellyfinSeriesGenre>> Function(
    GetJellyfinSeriesGenresRequest request,
  )?
  onGetSeriesGenres;

  /// Optional handler overriding [getSeries].
  Future<CollectionResult<JellyfinSeriesItem>> Function(
    GetJellyfinSeriesRequest request,
  )?
  onGetSeries;

  /// Recorded library discovery requests in call order.
  final List<GetJellyfinSeriesLibrariesRequest> libraryRequests =
      <GetJellyfinSeriesLibrariesRequest>[];

  /// Recorded genre discovery requests in call order.
  final List<GetJellyfinSeriesGenresRequest> genreRequests =
      <GetJellyfinSeriesGenresRequest>[];

  /// Recorded paginated series feed requests in call order.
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
      items: const <JellyfinSeriesLibrary>[
        JellyfinSeriesLibrary(id: 'lib-series-1', name: 'TV Shows'),
      ],
      actionType: ResultActionType.fetch,
      page: 1,
      pageSize: 1,
      totalCount: 1,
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
      items: const <JellyfinSeriesGenre>[
        JellyfinSeriesGenre(id: 'genre-thriller', name: 'Thriller'),
        JellyfinSeriesGenre(id: 'genre-comedy', name: 'Comedy'),
      ],
      actionType: ResultActionType.fetch,
      page: 1,
      pageSize: 2,
      totalCount: 2,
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
      items: <JellyfinSeriesItem>[
        JellyfinSeriesItem(
          id: 'series-1',
          title: 'Severance',
          premiereYear: 2022,
          status: JellyfinSeriesStatus.continuing,
          communityRating: 8.7,
          overview: 'Mark leads a team of office workers.',
          genres: const <String>['Sci-Fi', 'Thriller'],
          unplayedEpisodeCount: 9,
        ),
      ],
      actionType: ResultActionType.fetch,
      page: request.page,
      pageSize: request.pageSize,
      totalCount: 1,
    );
  }
}
