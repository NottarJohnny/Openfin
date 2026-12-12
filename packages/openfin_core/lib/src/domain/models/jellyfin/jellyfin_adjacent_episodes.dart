import 'package:meta/meta.dart';

import 'jellyfin_next_episode_target.dart';

/// Immutable pair of eligible adjacent TV episodes surrounding the currently
/// playing episode for in-player Previous/Next navigation and Up Next
/// continuity.
///
/// Both [previousEpisode] and [nextEpisode] follow Openfin's regular-season
/// navigation rules (excluding `Season 0` Specials and unreleased/virtual
/// episodes). Either or both fields may be `null` at series boundaries or when
/// playing a Special directly.
@immutable
final class JellyfinAdjacentEpisodes {
  /// Creates an immutable [JellyfinAdjacentEpisodes] pair.
  const JellyfinAdjacentEpisodes({this.previousEpisode, this.nextEpisode});

  /// Empty sentinel representing no available previous or next episode.
  static const JellyfinAdjacentEpisodes empty = JellyfinAdjacentEpisodes();

  /// Immediately preceding eligible regular episode, or `null` at the start
  /// of the series or when playing a Special (`Season 0`).
  final JellyfinNextEpisodeTarget? previousEpisode;

  /// Immediately following eligible regular episode, or `null` at the end of
  /// the series or when playing a Special (`Season 0`).
  final JellyfinNextEpisodeTarget? nextEpisode;

  /// Whether a preceding eligible episode is available for Previous Episode
  /// navigation.
  bool get hasPrevious => previousEpisode != null;

  /// Whether a following eligible episode is available for Next Episode
  /// navigation or Up Next auto-play.
  bool get hasNext => nextEpisode != null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinAdjacentEpisodes &&
        other.previousEpisode == previousEpisode &&
        other.nextEpisode == nextEpisode;
  }

  @override
  int get hashCode => Object.hash(previousEpisode, nextEpisode);

  @override
  String toString() {
    return 'JellyfinAdjacentEpisodes('
        'previousEpisode: $previousEpisode, '
        'nextEpisode: $nextEpisode'
        ')';
  }
}
