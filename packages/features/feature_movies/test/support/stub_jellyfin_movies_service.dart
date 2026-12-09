import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory stub of [JellyfinMoviesService] for unit and widget
/// testing `feature_movies` with zero live network I/O.
///
/// Records every incoming request in chronological order so tests can assert
/// exact server query parameters, pagination offsets, and generation-guarded
/// concurrency behavior.
final class StubJellyfinMoviesService implements JellyfinMoviesService {
  /// Creates a [StubJellyfinMoviesService] with optional programmable handlers.
  StubJellyfinMoviesService({
    this.onGetMovieLibraries,
    this.onGetMovieGenres,
    this.onGetMovies,
  });

  /// Programmable handler for [getMovieLibraries].
  Future<CollectionResult<JellyfinMovieLibrary>> Function(
    GetJellyfinMovieLibrariesRequest request,
  )?
  onGetMovieLibraries;

  /// Programmable handler for [getMovieGenres].
  Future<CollectionResult<JellyfinMovieGenre>> Function(
    GetJellyfinMovieGenresRequest request,
  )?
  onGetMovieGenres;

  /// Programmable handler for [getMovies].
  Future<CollectionResult<JellyfinMovieItem>> Function(
    GetJellyfinMoviesRequest request,
  )?
  onGetMovies;

  /// Chronological log of all [GetJellyfinMovieLibrariesRequest] calls.
  final List<GetJellyfinMovieLibrariesRequest> libraryRequests =
      <GetJellyfinMovieLibrariesRequest>[];

  /// Chronological log of all [GetJellyfinMovieGenresRequest] calls.
  final List<GetJellyfinMovieGenresRequest> genreRequests =
      <GetJellyfinMovieGenresRequest>[];

  /// Chronological log of all [GetJellyfinMoviesRequest] calls.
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
      actionType: request.actionType,
      items: const <JellyfinMovieLibrary>[],
      totalCount: 0,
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
      actionType: request.actionType,
      items: const <JellyfinMovieGenre>[],
      totalCount: 0,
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
      actionType: request.actionType,
      items: const <JellyfinMovieItem>[],
      totalCount: 0,
      page: request.page,
      pageSize: request.pageSize,
    );
  }
}
