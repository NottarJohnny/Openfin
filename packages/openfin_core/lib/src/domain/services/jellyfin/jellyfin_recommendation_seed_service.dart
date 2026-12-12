import '../../models/jellyfin/jellyfin_recommendation_seed.dart';
import '../../requests/jellyfin/get_jellyfin_recommendation_seeds_request.dart';
import '../../results/collection_result.dart';

/// Pure-Dart domain service contract for extracting recent watched and favorite
/// TMDB recommendation seeds from the connected Jellyfin server.
///
/// Concrete HTTP implementations live in `openfin_connector_jellyfin` and are
/// wired at the application composition root so `feature_catalogue` can
/// request Jellyfin seeds without depending on `feature_library` or
/// `openfin_connector_jellyfin`.
abstract interface class JellyfinRecommendationSeedService {
  /// Fetches up to [request.limit] deduplicated [JellyfinRecommendationSeed]
  /// entries ordered by recency (recently played first, falling back to
  /// favorites when needed).
  ///
  /// Returns [CollectionResult.failure] with structured `OpenfinError` codes
  /// instead of throwing raw exceptions.
  Future<CollectionResult<JellyfinRecommendationSeed>> getRecommendationSeeds(
    GetJellyfinRecommendationSeedsRequest request,
  );
}
