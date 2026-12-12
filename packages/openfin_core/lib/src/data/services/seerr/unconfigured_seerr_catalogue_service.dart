import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/seerr/seerr_catalogue_item.dart';
import '../../../domain/models/seerr/seerr_genre.dart';
import '../../../domain/requests/seerr/add_seerr_watchlist_item_request.dart';
import '../../../domain/requests/seerr/discover_seerr_catalogue_request.dart';
import '../../../domain/requests/seerr/get_seerr_genres_request.dart';
import '../../../domain/requests/seerr/get_seerr_recommendations_request.dart';
import '../../../domain/requests/seerr/get_seerr_trending_request.dart';
import '../../../domain/requests/seerr/get_seerr_upcoming_media_request.dart';
import '../../../domain/requests/seerr/get_seerr_user_requests_request.dart';
import '../../../domain/requests/seerr/get_seerr_user_watchlist_request.dart';
import '../../../domain/requests/seerr/remove_seerr_watchlist_item_request.dart';
import '../../../domain/requests/seerr/search_seerr_catalogue_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/collection_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/seerr/seerr_catalogue_service.dart';

/// Safe fallback implementation of [SeerrCatalogueService] used when no
/// concrete HTTP connector has been overridden at the composition root.
///
/// Every operation returns a structured failure result carrying
/// [OpenfinErrorCodes.seerrConnectorNotConfigured] instead of throwing.
final class UnconfiguredSeerrCatalogueService implements SeerrCatalogueService {
  /// Creates an [UnconfiguredSeerrCatalogueService].
  const UnconfiguredSeerrCatalogueService();

  static const OpenfinError _notConfiguredError = OpenfinError(
    code: OpenfinErrorCodes.seerrConnectorNotConfigured,
    localizationKey: OpenfinErrorLocalizationKeys.seerrConnectorNotConfigured,
    technicalMessage:
        'No SeerrCatalogueService implementation is configured in the active '
        'composition root.',
  );

  @override
  Future<CollectionResult<SeerrCatalogueItem>> discoverMedia(
    DiscoverSeerrCatalogueRequest request,
  ) async {
    return CollectionResult<SeerrCatalogueItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getTrending(
    GetSeerrTrendingRequest request,
  ) async {
    return CollectionResult<SeerrCatalogueItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getUpcomingMedia(
    GetSeerrUpcomingMediaRequest request,
  ) async {
    return CollectionResult<SeerrCatalogueItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getRecommendations(
    GetSeerrRecommendationsRequest request,
  ) async {
    return CollectionResult<SeerrCatalogueItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getUserWatchlist(
    GetSeerrUserWatchlistRequest request,
  ) async {
    return CollectionResult<SeerrCatalogueItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getUserRequests(
    GetSeerrUserRequestsRequest request,
  ) async {
    return CollectionResult<SeerrCatalogueItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> addToWatchlist(
    AddSeerrWatchlistItemRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> removeFromWatchlist(
    RemoveSeerrWatchlistItemRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> searchMedia(
    SearchSeerrCatalogueRequest request,
  ) async {
    return CollectionResult<SeerrCatalogueItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<SeerrGenre>> getGenres(
    GetSeerrGenresRequest request,
  ) async {
    return CollectionResult<SeerrGenre>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }
}
