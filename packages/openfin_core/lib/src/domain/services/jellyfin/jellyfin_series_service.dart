import '../../models/jellyfin/jellyfin_series_genre.dart';
import '../../models/jellyfin/jellyfin_series_item.dart';
import '../../models/jellyfin/jellyfin_series_library.dart';
import '../../requests/jellyfin/get_jellyfin_series_genres_request.dart';
import '../../requests/jellyfin/get_jellyfin_series_libraries_request.dart';
import '../../requests/jellyfin/get_jellyfin_series_request.dart';
import '../../results/collection_result.dart';

/// Pure-Dart domain contract for browsing, searching, sorting, and filtering
/// Jellyfin TV series libraries.
///
/// Implementations live exclusively in `openfin_connector_jellyfin` (or safe
/// fallbacks such as `UnconfiguredJellyfinSeriesService`) and must never throw
/// raw HTTP or parsing exceptions across package boundaries.
abstract interface class JellyfinSeriesService {
  /// Fetches all Jellyfin libraries whose `CollectionType` is `tvshows` for the
  /// authenticated user specified in [request].
  ///
  /// Returns a [CollectionResult] failure with typed `ResultStatus` and
  /// `OpenfinError` on validation, auth (`401`/`403`), network/timeout, or
  /// malformed payload errors.
  Future<CollectionResult<JellyfinSeriesLibrary>> getSeriesLibraries(
    GetJellyfinSeriesLibrariesRequest request,
  );

  /// Fetches available TV series genres, optionally scoped to
  /// `request.libraryId`.
  ///
  /// Returns a [CollectionResult] failure on validation, auth, network, or
  /// parsing errors.
  Future<CollectionResult<JellyfinSeriesGenre>> getSeriesGenres(
    GetJellyfinSeriesGenresRequest request,
  );

  /// Fetches a paginated slice of Jellyfin TV series matching [request]'s
  /// library scope, search query, and sort/filter criteria.
  ///
  /// The returned [CollectionResult] includes `totalCount`, `page`, `pageSize`,
  /// and `hasMore` pagination metadata.
  Future<CollectionResult<JellyfinSeriesItem>> getSeries(
    GetJellyfinSeriesRequest request,
  );
}
