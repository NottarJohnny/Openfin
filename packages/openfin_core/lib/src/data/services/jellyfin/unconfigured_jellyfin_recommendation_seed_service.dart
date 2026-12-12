import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/jellyfin/jellyfin_recommendation_seed.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_recommendation_seeds_request.dart';
import '../../../domain/results/collection_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/jellyfin/jellyfin_recommendation_seed_service.dart';

/// Safe fallback implementation of [JellyfinRecommendationSeedService] used
/// when no concrete Jellyfin HTTP connector is wired at the composition root.
///
/// Returns a structured [CollectionResult.failure] carrying
/// [OpenfinErrorCodes.jellyfinConnectorNotConfigured] instead of throwing.
final class UnconfiguredJellyfinRecommendationSeedService
    implements JellyfinRecommendationSeedService {
  /// Creates an [UnconfiguredJellyfinRecommendationSeedService].
  const UnconfiguredJellyfinRecommendationSeedService();

  static const OpenfinError _notConfiguredError = OpenfinError(
    code: OpenfinErrorCodes.jellyfinConnectorNotConfigured,
    localizationKey:
        OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured,
    technicalMessage:
        'No JellyfinRecommendationSeedService implementation is configured in '
        'the active composition root.',
  );

  @override
  Future<CollectionResult<JellyfinRecommendationSeed>> getRecommendationSeeds(
    GetJellyfinRecommendationSeedsRequest request,
  ) async {
    return CollectionResult<JellyfinRecommendationSeed>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }
}
