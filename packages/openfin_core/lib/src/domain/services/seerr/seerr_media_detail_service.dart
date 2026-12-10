import '../../models/seerr/seerr_arr_server_config.dart';
import '../../models/seerr/seerr_episode_item.dart';
import '../../models/seerr/seerr_media_detail.dart';
import '../../models/seerr/seerr_media_request_summary.dart';
import '../../requests/seerr/cancel_seerr_media_request.dart';
import '../../requests/seerr/create_seerr_issue_request.dart';
import '../../requests/seerr/create_seerr_media_request.dart';
import '../../requests/seerr/delete_seerr_media_request.dart';
import '../../requests/seerr/get_seerr_arr_servers_request.dart';
import '../../requests/seerr/get_seerr_movie_detail_request.dart';
import '../../requests/seerr/get_seerr_tv_detail_request.dart';
import '../../requests/seerr/get_seerr_tv_season_episodes_request.dart';
import '../../results/action_result.dart';
import '../../results/collection_result.dart';
import '../../results/object_result.dart';

/// Core domain service contract for inspecting Seerr Movie & TV Series detail
/// records, browsing season episodes, loading Radarr/Sonarr quality profiles,
/// submitting or cancelling media requests, and executing adaptive media
/// removal or removal-request issues.
abstract interface class SeerrMediaDetailService {
  /// Fetches full Seerr movie details via `GET /api/v1/movie/{tmdbId}`.
  Future<ObjectResult<SeerrMediaDetail>> getMovieDetail(
    GetSeerrMovieDetailRequest request,
  );

  /// Fetches full Seerr TV series details via `GET /api/v1/tv/{tmdbId}`.
  Future<ObjectResult<SeerrMediaDetail>> getTvDetail(
    GetSeerrTvDetailRequest request,
  );

  /// Fetches episodes for a specific Seerr TV season via
  /// `GET /api/v1/tv/{tmdbId}/season/{seasonNumber}`.
  Future<CollectionResult<SeerrEpisodeItem>> getTvSeasonEpisodes(
    GetSeerrTvSeasonEpisodesRequest request,
  );

  /// Fetches Radarr or Sonarr server configurations, quality profiles, and
  /// root folders.
  ///
  /// When the authenticated user lacks advanced request permissions (`403`),
  /// implementations must return a structured failure with
  /// `ResultStatus.unauthorized` and
  /// `OpenfinErrorCodes.seerrInsufficientPermissions` so the Request modal can
  /// seamlessly degrade to Seerr's default profile flow.
  Future<CollectionResult<SeerrArrServerConfig>> getArrServers(
    GetSeerrArrServersRequest request,
  );

  /// Submits a new movie or TV series request via `POST /api/v1/request`.
  Future<ObjectResult<SeerrMediaRequestSummary>> createMediaRequest(
    CreateSeerrMediaRequest request,
  );

  /// Cancels a pending media request via `DELETE /api/v1/request/{requestId}`.
  Future<ActionResult> cancelMediaRequest(CancelSeerrMediaRequest request);

  /// Deletes a Seerr media record (and optionally its Radarr/Sonarr files when
  /// [DeleteSeerrMediaRequest.deleteFiles] is `true`).
  Future<ActionResult> deleteMedia(DeleteSeerrMediaRequest request);

  /// Files a Seerr issue (such as a standard user's removal request) via
  /// `POST /api/v1/issue`.
  Future<ActionResult> createIssue(CreateSeerrIssueRequest request);
}
