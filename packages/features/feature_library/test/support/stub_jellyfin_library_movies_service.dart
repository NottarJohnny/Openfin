import 'package:openfin_core/openfin_core.dart';

/// Configurable in-memory stub for [JellyfinMoviesService] used by
/// `feature_library` unit and widget tests.
final class StubJellyfinLibraryMoviesService implements JellyfinMoviesService {
  /// Creates a [StubJellyfinLibraryMoviesService].
  StubJellyfinLibraryMoviesService({
    this.onGetMovieLibraries,
    this.onGetMovieGenres,
    this.onGetMovies,
  });

  /// Optional handler overriding [getMovieLibraries].
  Future<CollectionResult<JellyfinMovieLibrary>> Function(
    GetJellyfinMovieLibrariesRequest request,
  )?
  onGetMovieLibraries;

  /// Optional handler overriding [getMovieGenres].
  Future<CollectionResult<JellyfinMovieGenre>> Function(
    GetJellyfinMovieGenresRequest request,
  )?
  onGetMovieGenres;

  /// Optional handler overriding [getMovies].
  Future<CollectionResult<JellyfinMovieItem>> Function(
    GetJellyfinMoviesRequest request,
  )?
  onGetMovies;

  /// Recorded library discovery requests in call order.
  final List<GetJellyfinMovieLibrariesRequest> libraryRequests =
      <GetJellyfinMovieLibrariesRequest>[];

  /// Recorded genre discovery requests in call order.
  final List<GetJellyfinMovieGenresRequest> genreRequests =
      <GetJellyfinMovieGenresRequest>[];

  /// Recorded paginated movie feed requests in call order.
  final List<GetJellyfinMoviesRequest> movieRequests =
      <GetJellyfinMoviesRequest>[];

  @override
  Future<CollectionResult<JellyfinMovieLibrary>> getMovieLibraries(
    GetJellyfinMovieLibrariesRequest request,
  ) async {
    libraryRequests.add(request);
    if (onGetMovieLibraries != null) {
      return onGetMovieLibraries!(request);
    }
    return CollectionResult<JellyfinMovieLibrary>.success(
      items: const <JellyfinMovieLibrary>[
        JellyfinMovieLibrary(id: 'lib-movies-1', name: 'Movies'),
      ],
      actionType: ResultActionType.fetch,
      page: 1,
      pageSize: 1,
      totalCount: 1,
    );
  }

  @override
  Future<CollectionResult<JellyfinMovieGenre>> getMovieGenres(
    GetJellyfinMovieGenresRequest request,
  ) async {
    genreRequests.add(request);
    if (onGetMovieGenres != null) {
      return onGetMovieGenres!(request);
    }
    return CollectionResult<JellyfinMovieGenre>.success(
      items: const <JellyfinMovieGenre>[
        JellyfinMovieGenre(id: 'genre-scifi', name: 'Sci-Fi'),
        JellyfinMovieGenre(id: 'genre-drama', name: 'Drama'),
      ],
      actionType: ResultActionType.fetch,
      page: 1,
      pageSize: 2,
      totalCount: 2,
    );
  }

  @override
  Future<CollectionResult<JellyfinMovieItem>> getMovies(
    GetJellyfinMoviesRequest request,
  ) async {
    movieRequests.add(request);
    if (onGetMovies != null) {
      return onGetMovies!(request);
    }
    return CollectionResult<JellyfinMovieItem>.success(
      items: <JellyfinMovieItem>[
        JellyfinMovieItem(
          id: 'movie-1',
          title: 'Dune: Part Two',
          releaseYear: 2024,
          runtimeMinutes: 166,
          communityRating: 8.4,
          overview: 'Paul Atreides unites with the Fremen.',
          genres: const <String>['Sci-Fi', 'Adventure'],
        ),
      ],
      actionType: ResultActionType.fetch,
      page: request.page,
      pageSize: request.pageSize,
      totalCount: 1,
    );
  }
}
