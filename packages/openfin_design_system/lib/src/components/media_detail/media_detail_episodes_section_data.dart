import 'package:material_ui/material_ui.dart';

import 'media_detail_action_data.dart';
import 'media_detail_episode_data.dart';
import 'media_detail_season_data.dart';

/// Pure-UI bundle describing the Series Seasons & Episodes section rendered
/// beneath the Base Detail header when viewing a TV series.
@immutable
final class MediaDetailEpisodesSectionData {
  /// Creates an immutable [MediaDetailEpisodesSectionData].
  MediaDetailEpisodesSectionData({
    required Iterable<MediaDetailSeasonData> seasons,
    required Iterable<MediaDetailEpisodeData> episodes,
    required this.emptySeasonsMessage,
    required this.emptyEpisodesMessage,
    this.selectedSeasonQuickAction,
    this.isLoadingEpisodes = false,
    this.episodesErrorMessage,
    this.retryLabel,
    this.onRetryEpisodes,
  }) : seasons = List<MediaDetailSeasonData>.unmodifiable(seasons),
       episodes = List<MediaDetailEpisodeData>.unmodifiable(episodes);

  /// Unmodifiable ordered list of selectable seasons (`Specials` placed last).
  final List<MediaDetailSeasonData> seasons;

  /// Optional quick action button displayed alongside the season rail (for
  /// example Seerr *"Request Season X"* when the selected season is
  /// unrequested).
  final MediaDetailActionData? selectedSeasonQuickAction;

  /// Unmodifiable list of episodes belonging to the currently selected season.
  final List<MediaDetailEpisodeData> episodes;

  /// Renders `MediaDetailEpisodesSkeletonListWidget` when `true`.
  final bool isLoadingEpisodes;

  /// Localized empty message shown when [seasons] is empty.
  final String emptySeasonsMessage;

  /// Localized empty message shown when [episodes] is empty for a loaded
  /// season.
  final String emptyEpisodesMessage;

  /// Optional localized error message shown inline when fetching season
  /// episodes failed.
  final String? episodesErrorMessage;

  /// Optional localized retry button label paired with [onRetryEpisodes].
  final String? retryLabel;

  /// Optional retry callback invoked from the inline episodes error panel.
  final VoidCallback? onRetryEpisodes;
}
