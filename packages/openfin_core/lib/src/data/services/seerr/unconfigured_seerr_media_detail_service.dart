import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/seerr/seerr_arr_server_config.dart';
import '../../../domain/models/seerr/seerr_episode_item.dart';
import '../../../domain/models/seerr/seerr_media_detail.dart';
import '../../../domain/models/seerr/seerr_media_request_summary.dart';
import '../../../domain/requests/seerr/cancel_seerr_media_request.dart';
import '../../../domain/requests/seerr/create_seerr_issue_request.dart';
import '../../../domain/requests/seerr/create_seerr_media_request.dart';
import '../../../domain/requests/seerr/delete_seerr_media_request.dart';
import '../../../domain/requests/seerr/get_seerr_arr_servers_request.dart';
import '../../../domain/requests/seerr/get_seerr_movie_detail_request.dart';
import '../../../domain/requests/seerr/get_seerr_tv_detail_request.dart';
import '../../../domain/requests/seerr/get_seerr_tv_season_episodes_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/collection_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/seerr/seerr_media_detail_service.dart';

/// Safe fallback implementation of [SeerrMediaDetailService] used when no
/// concrete HTTP connector has been overridden at the composition root.
///
/// Every method returns a structured failure carrying
/// [OpenfinErrorCodes.seerrConnectorNotConfigured] instead of throwing.
final class UnconfiguredSeerrMediaDetailService
    implements SeerrMediaDetailService {
  /// Creates an [UnconfiguredSeerrMediaDetailService].
  const UnconfiguredSeerrMediaDetailService();

  static const OpenfinError _notConfiguredError = OpenfinError(
    code: OpenfinErrorCodes.seerrConnectorNotConfigured,
    localizationKey: OpenfinErrorLocalizationKeys.seerrConnectorNotConfigured,
    technicalMessage:
        'No SeerrMediaDetailService implementation is configured in the active '
        'composition root.',
  );

  @override
  Future<ObjectResult<SeerrMediaDetail>> getMovieDetail(
    GetSeerrMovieDetailRequest request,
  ) async {
    return ObjectResult<SeerrMediaDetail>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<SeerrMediaDetail>> getTvDetail(
    GetSeerrTvDetailRequest request,
  ) async {
    return ObjectResult<SeerrMediaDetail>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<SeerrEpisodeItem>> getTvSeasonEpisodes(
    GetSeerrTvSeasonEpisodesRequest request,
  ) async {
    return CollectionResult<SeerrEpisodeItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<SeerrArrServerConfig>> getArrServers(
    GetSeerrArrServersRequest request,
  ) async {
    return CollectionResult<SeerrArrServerConfig>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<SeerrMediaRequestSummary>> createMediaRequest(
    CreateSeerrMediaRequest request,
  ) async {
    return ObjectResult<SeerrMediaRequestSummary>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> cancelMediaRequest(
    CancelSeerrMediaRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> deleteMedia(DeleteSeerrMediaRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> createIssue(CreateSeerrIssueRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }
}
