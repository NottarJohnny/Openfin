import '../../models/seerr/seerr_catalogue_item.dart';
import '../../models/seerr/seerr_genre.dart';
import '../../requests/seerr/add_seerr_watchlist_item_request.dart';
import '../../requests/seerr/discover_seerr_catalogue_request.dart';
import '../../requests/seerr/get_seerr_genres_request.dart';
import '../../requests/seerr/get_seerr_recommendations_request.dart';
import '../../requests/seerr/get_seerr_trending_request.dart';
import '../../requests/seerr/get_seerr_upcoming_media_request.dart';
import '../../requests/seerr/get_seerr_user_requests_request.dart';
import '../../requests/seerr/get_seerr_user_watchlist_request.dart';
import '../../requests/seerr/remove_seerr_watchlist_item_request.dart';
import '../../requests/seerr/search_seerr_catalogue_request.dart';
import '../../results/action_result.dart';
import '../../results/collection_result.dart';

/// Pure-Dart domain service contract for browsing, searching, filtering, and
/// managing watchlist discovery rails in Seerr's global movie and TV series
/// catalogue.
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

  /// Fetches a paginated list of upcoming movies or TV series from Seerr.
  Future<CollectionResult<SeerrCatalogueItem>> getUpcomingMedia(
    GetSeerrUpcomingMediaRequest request,
  );

  /// Fetches paginated Seerr recommendations seeded by a specific TMDB title
  /// ([request.mediaType] + [request.tmdbId]).
  Future<CollectionResult<SeerrCatalogueItem>> getRecommendations(
    GetSeerrRecommendationsRequest request,
  );

  /// Fetches the authenticated user's native Seerr Watchlist.
  Future<CollectionResult<SeerrCatalogueItem>> getUserWatchlist(
    GetSeerrUserWatchlistRequest request,
  );

  /// Fetches media requests strictly scoped to the signed-in Seerr user
  /// (`GET /api/v1/user/{userId}/requests`), even for Seerr administrators.
  Future<CollectionResult<SeerrCatalogueItem>> getUserRequests(
    GetSeerrUserRequestsRequest request,
  );

  /// Adds a movie or TV series to the signed-in user's native Seerr Watchlist
  /// (`POST /api/v1/watchlist`).
  Future<ActionResult> addToWatchlist(AddSeerrWatchlistItemRequest request);

  /// Removes a movie or TV series from the signed-in user's native Seerr
  /// Watchlist (`DELETE /api/v1/watchlist/{tmdbId}`).
  Future<ActionResult> removeFromWatchlist(
    RemoveSeerrWatchlistItemRequest request,
  );

  /// Searches Seerr for movies and/or TV series matching [request.query].
  Future<CollectionResult<SeerrCatalogueItem>> searchMedia(
    SearchSeerrCatalogueRequest request,
  );

  /// Fetches the localized TMDB genre catalog for [request.mediaType].
  Future<CollectionResult<SeerrGenre>> getGenres(GetSeerrGenresRequest request);
}
