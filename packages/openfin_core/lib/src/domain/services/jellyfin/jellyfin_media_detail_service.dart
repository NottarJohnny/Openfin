import '../../models/jellyfin/jellyfin_cross_link_match.dart';
import '../../models/jellyfin/jellyfin_episode_item.dart';
import '../../models/jellyfin/jellyfin_media_detail.dart';
import '../../models/jellyfin/jellyfin_season_item.dart';
import '../../models/trailer/media_trailer_source.dart';
import '../../requests/jellyfin/find_jellyfin_item_by_external_ids_request.dart';
import '../../requests/jellyfin/get_jellyfin_local_trailers_request.dart';
import '../../requests/jellyfin/get_jellyfin_media_detail_request.dart';
import '../../requests/jellyfin/get_jellyfin_next_up_request.dart';
import '../../requests/jellyfin/get_jellyfin_season_episodes_request.dart';
import '../../requests/jellyfin/get_jellyfin_series_seasons_request.dart';
import '../../requests/jellyfin/toggle_jellyfin_favorite_request.dart';
import '../../requests/jellyfin/toggle_jellyfin_played_request.dart';
import '../../results/action_result.dart';
import '../../results/collection_result.dart';
import '../../results/object_result.dart';

/// Core domain service contract for inspecting Jellyfin Movie & Series detail
/// records, browsing seasons and episodes, resolving NextUp playback targets,
/// mutating favorite/watched states, and matching Seerr items by external IDs.
abstract interface class JellyfinMediaDetailService {
  /// Fetches full detail metadata for a single Jellyfin movie or series.
  Future<ObjectResult<JellyfinMediaDetail>> getMediaDetail(
    GetJellyfinMediaDetailRequest request,
  );

  /// Fetches all seasons belonging to a Jellyfin TV series.
  Future<CollectionResult<JellyfinSeasonItem>> getSeriesSeasons(
    GetJellyfinSeriesSeasonsRequest request,
  );

  /// Fetches all episodes belonging to a specific Jellyfin season.
  Future<CollectionResult<JellyfinEpisodeItem>> getSeasonEpisodes(
    GetJellyfinSeasonEpisodesRequest request,
  );

  /// Fetches the NextUp episode for a Jellyfin TV series, returning `data: null`
  /// with `ResultStatus.success` when Jellyfin reports no NextUp entry.
  Future<ObjectResult<JellyfinEpisodeItem?>> getNextUpEpisode(
    GetJellyfinNextUpRequest request,
  );

  /// Marks or unmarks a Jellyfin item as favorite for the authenticated user.
  Future<ActionResult> toggleFavorite(ToggleJellyfinFavoriteRequest request);

  /// Marks or unmarks a Jellyfin movie, series, season, or episode as played
  /// for the authenticated user.
  Future<ActionResult> togglePlayed(ToggleJellyfinPlayedRequest request);

  /// Searches the user's Jellyfin library for a movie or series matching a
  /// Seerr TMDB or IMDb identifier, returning `data: null` with
  /// `ResultStatus.success` when no matching item exists.
  Future<ObjectResult<JellyfinCrossLinkMatch?>> findItemByExternalIds(
    FindJellyfinItemByExternalIdsRequest request,
  );

  /// Fetches server-hosted Local Trailers for a Jellyfin movie or series via
  /// `GET Users/{userId}/Items/{itemId}/LocalTrailers` without reporting any
  /// playback progress or altering parent watch status.
  Future<CollectionResult<MediaTrailerSource>> getLocalTrailers(
    GetJellyfinLocalTrailersRequest request,
  );
}
