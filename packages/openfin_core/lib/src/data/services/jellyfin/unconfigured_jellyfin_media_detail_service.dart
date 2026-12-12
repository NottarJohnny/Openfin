import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/jellyfin/jellyfin_cross_link_match.dart';
import '../../../domain/models/jellyfin/jellyfin_episode_item.dart';
import '../../../domain/models/jellyfin/jellyfin_media_detail.dart';
import '../../../domain/models/jellyfin/jellyfin_season_item.dart';
import '../../../domain/models/trailer/media_trailer_source.dart';
import '../../../domain/requests/jellyfin/find_jellyfin_item_by_external_ids_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_local_trailers_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_media_detail_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_next_up_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_season_episodes_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_series_seasons_request.dart';
import '../../../domain/requests/jellyfin/toggle_jellyfin_favorite_request.dart';
import '../../../domain/requests/jellyfin/toggle_jellyfin_played_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/collection_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/jellyfin/jellyfin_media_detail_service.dart';

/// Safe fallback implementation of [JellyfinMediaDetailService] used when no
/// concrete HTTP connector has been overridden at the composition root.
///
/// Every method returns a structured failure carrying
/// [OpenfinErrorCodes.jellyfinConnectorNotConfigured] instead of throwing.
final class UnconfiguredJellyfinMediaDetailService
    implements JellyfinMediaDetailService {
  /// Creates an [UnconfiguredJellyfinMediaDetailService].
  const UnconfiguredJellyfinMediaDetailService();

  static const OpenfinError _notConfiguredError = OpenfinError(
    code: OpenfinErrorCodes.jellyfinConnectorNotConfigured,
    localizationKey:
        OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured,
    technicalMessage:
        'No JellyfinMediaDetailService implementation is configured in the '
        'active composition root.',
  );

  @override
  Future<ObjectResult<JellyfinMediaDetail>> getMediaDetail(
    GetJellyfinMediaDetailRequest request,
  ) async {
    return ObjectResult<JellyfinMediaDetail>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<JellyfinSeasonItem>> getSeriesSeasons(
    GetJellyfinSeriesSeasonsRequest request,
  ) async {
    return CollectionResult<JellyfinSeasonItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<JellyfinEpisodeItem>> getSeasonEpisodes(
    GetJellyfinSeasonEpisodesRequest request,
  ) async {
    return CollectionResult<JellyfinEpisodeItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<JellyfinEpisodeItem?>> getNextUpEpisode(
    GetJellyfinNextUpRequest request,
  ) async {
    return ObjectResult<JellyfinEpisodeItem?>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> toggleFavorite(
    ToggleJellyfinFavoriteRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> togglePlayed(ToggleJellyfinPlayedRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<JellyfinCrossLinkMatch?>> findItemByExternalIds(
    FindJellyfinItemByExternalIdsRequest request,
  ) async {
    return ObjectResult<JellyfinCrossLinkMatch?>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<MediaTrailerSource>> getLocalTrailers(
    GetJellyfinLocalTrailersRequest request,
  ) async {
    return CollectionResult<MediaTrailerSource>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }
}
