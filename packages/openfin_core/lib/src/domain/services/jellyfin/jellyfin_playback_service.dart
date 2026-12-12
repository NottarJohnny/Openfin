import '../../models/jellyfin/jellyfin_adjacent_episodes.dart';
import '../../models/jellyfin/jellyfin_media_segment.dart';
import '../../models/jellyfin/jellyfin_next_episode_target.dart';
import '../../models/jellyfin/jellyfin_playback_info.dart';
import '../../requests/jellyfin/get_jellyfin_adjacent_episodes_request.dart';
import '../../requests/jellyfin/get_jellyfin_media_segments_request.dart';
import '../../requests/jellyfin/get_jellyfin_next_episode_request.dart';
import '../../requests/jellyfin/get_jellyfin_playback_info_request.dart';
import '../../requests/jellyfin/report_jellyfin_playback_progress_request.dart';
import '../../requests/jellyfin/report_jellyfin_playback_start_request.dart';
import '../../requests/jellyfin/report_jellyfin_playback_stopped_request.dart';
import '../../results/action_result.dart';
import '../../results/collection_result.dart';
import '../../results/object_result.dart';

/// Core domain contract for Jellyfin video stream negotiation, playback
/// progress synchronization, media segment discovery, and next-episode
/// continuity resolution.
abstract interface class JellyfinPlaybackService {
  /// Negotiates Direct Play, Direct Stream, or HLS transcoding playback
  /// sources via `POST Items/{itemId}/PlaybackInfo`.
  Future<ObjectResult<JellyfinPlaybackInfo>> getPlaybackInfo(
    GetJellyfinPlaybackInfoRequest request,
  );

  /// Reports playback start to Jellyfin via `POST Sessions/Playing`.
  Future<ActionResult> reportPlaybackStart(
    ReportJellyfinPlaybackStartRequest request,
  );

  /// Reports periodic or event-driven playback progress to Jellyfin via
  /// `POST Sessions/Playing/Progress`.
  Future<ActionResult> reportPlaybackProgress(
    ReportJellyfinPlaybackProgressRequest request,
  );

  /// Reports playback stop/exit to Jellyfin via `POST Sessions/Playing/Stopped`.
  Future<ActionResult> reportPlaybackStopped(
    ReportJellyfinPlaybackStoppedRequest request,
  );

  /// Fetches Intro/Outro/Recap segments via `GET MediaSegments/{itemId}`.
  ///
  /// Implementations MUST degrade silently by returning an empty
  /// `CollectionResult.success` when the server responds with `404` or `501`
  /// (older Jellyfin servers or disabled MediaSegments plugin).
  Future<CollectionResult<JellyfinMediaSegment>> getMediaSegments(
    GetJellyfinMediaSegmentsRequest request,
  );

  /// Resolves the next eligible TV episode for Up Next / Auto-Play continuity,
  /// traversing across seasons (`S(N+1)E01`) while skipping Specials (`S00`)
  /// and unreleased/virtual episodes.
  Future<ObjectResult<JellyfinNextEpisodeTarget?>> getNextEpisode(
    GetJellyfinNextEpisodeRequest request,
  );

  /// Resolves both the immediately preceding and immediately following eligible
  /// regular TV episodes around the currently playing episode.
  ///
  /// Cross-season transitions (e.g., `S01` finale ↔ `S02E01`) are supported
  /// while excluding Specials (`Season 0`) and unreleased/virtual episodes.
  /// When playing a Special directly, both adjacent targets are returned as
  /// `null` via [JellyfinAdjacentEpisodes.empty].
  Future<ObjectResult<JellyfinAdjacentEpisodes>> getAdjacentEpisodes(
    GetJellyfinAdjacentEpisodesRequest request,
  );
}
