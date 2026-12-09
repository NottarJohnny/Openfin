import '../../models/seerr/seerr_catalogue_item.dart';
import '../../models/seerr/seerr_genre.dart';
import '../../requests/seerr/discover_seerr_catalogue_request.dart';
import '../../requests/seerr/get_seerr_genres_request.dart';
import '../../requests/seerr/get_seerr_trending_request.dart';
import '../../requests/seerr/search_seerr_catalogue_request.dart';
import '../../results/collection_result.dart';

/// Pure-Dart domain service contract for browsing, searching, and filtering
/// Seerr's global movie and TV series catalogue.
///
/// Concrete HTTP implementations live in `openfin_connector_seerr` and are
/// wired at the application composition root so feature packages never depend
/// on HTTP or connector internals.
abstract interface class SeerrCatalogueService {
  /// Fetches a paginated discovery list of movies or TV series matching
  /// [request.filters].
  ///
  /// Returns [CollectionResult.failure] with structured `OpenfinError` codes
  /// (such as offline, timeout, unauthorized, or unexpected response) instead
  /// of throwing raw exceptions.
  Future<CollectionResult<SeerrCatalogueItem>> discoverMedia(
    DiscoverSeerrCatalogueRequest request,
  );

  /// Fetches a paginated mixed list of trending movies and TV series from
  /// Seerr.
  Future<CollectionResult<SeerrCatalogueItem>> getTrending(
    GetSeerrTrendingRequest request,
  );

  /// Searches Seerr for movies and/or TV series matching [request.query].
  Future<CollectionResult<SeerrCatalogueItem>> searchMedia(
    SearchSeerrCatalogueRequest request,
  );

  /// Fetches the localized TMDB genre catalog for [request.mediaType].
  Future<CollectionResult<SeerrGenre>> getGenres(GetSeerrGenresRequest request);
}
