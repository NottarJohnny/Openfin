import '../../models/jellyfin/jellyfin_movie_genre.dart';
import '../../models/jellyfin/jellyfin_movie_item.dart';
import '../../models/jellyfin/jellyfin_movie_library.dart';
import '../../requests/jellyfin/get_jellyfin_movie_genres_request.dart';
import '../../requests/jellyfin/get_jellyfin_movie_libraries_request.dart';
import '../../requests/jellyfin/get_jellyfin_movies_request.dart';
import '../../results/collection_result.dart';

/// Pure-Dart domain contract for browsing, searching, sorting, and filtering
/// Jellyfin movie libraries.
///
/// Implementations live exclusively in `openfin_connector_jellyfin` (or safe
/// fallbacks such as `UnconfiguredJellyfinMoviesService`) and must never throw
/// raw HTTP or parsing exceptions across package boundaries.
abstract interface class JellyfinMoviesService {
  /// Fetches all Jellyfin libraries whose `CollectionType` is `movies` for the
  /// authenticated user specified in [request].
  ///
  /// Returns a [CollectionResult] failure with typed `ResultStatus` and
  /// `OpenfinError` on validation, auth (`401`/`403`), network/timeout, or
  /// malformed payload errors.
  Future<CollectionResult<JellyfinMovieLibrary>> getMovieLibraries(
    GetJellyfinMovieLibrariesRequest request,
  );

  /// Fetches available movie genres, optionally scoped to `request.libraryId`.
  ///
  /// Returns a [CollectionResult] failure on validation, auth, network, or
  /// parsing errors.
  Future<CollectionResult<JellyfinMovieGenre>> getMovieGenres(
    GetJellyfinMovieGenresRequest request,
  );

  /// Fetches a paginated slice of Jellyfin movies matching [request]'s library
  /// scope, search query, and sort/filter criteria.
  ///
  /// The returned [CollectionResult] includes `totalCount`, `page`, `pageSize`,
  /// and `hasMore` pagination metadata.
  Future<CollectionResult<JellyfinMovieItem>> getMovies(
    GetJellyfinMoviesRequest request,
  );
}
