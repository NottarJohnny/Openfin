import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/jellyfin/jellyfin_adjacent_episodes.dart';
import '../../../domain/models/jellyfin/jellyfin_media_segment.dart';
import '../../../domain/models/jellyfin/jellyfin_next_episode_target.dart';
import '../../../domain/models/jellyfin/jellyfin_playback_info.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_adjacent_episodes_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_media_segments_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_next_episode_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_playback_info_request.dart';
import '../../../domain/requests/jellyfin/report_jellyfin_playback_progress_request.dart';
import '../../../domain/requests/jellyfin/report_jellyfin_playback_start_request.dart';
import '../../../domain/requests/jellyfin/report_jellyfin_playback_stopped_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/collection_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/jellyfin/jellyfin_playback_service.dart';

/// Safe fallback implementation of [JellyfinPlaybackService] used when no
/// concrete HTTP connector has been wired at the composition root.
///
/// Every method returns a structured failure carrying
/// [OpenfinErrorCodes.jellyfinConnectorNotConfigured] instead of throwing.
final class UnconfiguredJellyfinPlaybackService
    implements JellyfinPlaybackService {
  /// Creates an [UnconfiguredJellyfinPlaybackService].
  const UnconfiguredJellyfinPlaybackService();

  static const OpenfinError _notConfiguredError = OpenfinError(
    code: OpenfinErrorCodes.jellyfinConnectorNotConfigured,
    localizationKey:
        OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured,
    technicalMessage:
        'No JellyfinPlaybackService implementation is configured in the active '
        'composition root.',
  );

  @override
  Future<ObjectResult<JellyfinPlaybackInfo>> getPlaybackInfo(
    GetJellyfinPlaybackInfoRequest request,
  ) async {
    return ObjectResult<JellyfinPlaybackInfo>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> reportPlaybackStart(
    ReportJellyfinPlaybackStartRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> reportPlaybackProgress(
    ReportJellyfinPlaybackProgressRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> reportPlaybackStopped(
    ReportJellyfinPlaybackStoppedRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<JellyfinMediaSegment>> getMediaSegments(
    GetJellyfinMediaSegmentsRequest request,
  ) async {
    return CollectionResult<JellyfinMediaSegment>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<JellyfinNextEpisodeTarget?>> getNextEpisode(
    GetJellyfinNextEpisodeRequest request,
  ) async {
    return ObjectResult<JellyfinNextEpisodeTarget?>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ObjectResult<JellyfinAdjacentEpisodes>> getAdjacentEpisodes(
    GetJellyfinAdjacentEpisodesRequest request,
  ) async {
    return ObjectResult<JellyfinAdjacentEpisodes>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }
}
