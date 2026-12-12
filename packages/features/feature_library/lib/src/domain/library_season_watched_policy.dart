import 'package:openfin_core/openfin_core.dart';

/// Pure-Dart domain policy governing season-level watched/unwatched quick
/// action visibility, target state, and released-only episode counts for
/// Jellyfin TV series.
///
/// ### Released-Only Invariant
/// Unreleased / upcoming episodes are never counted as unwatched blockers and
/// are never mutated by season-level watched actions:
/// - A season with zero episodes or **only** unreleased episodes hides the
///   season watched/unwatched quick action (`resolveTargetPlayedState` returns
///   `null`).
/// - A season mixing released and unreleased episodes switches to
///   *Mark season as unwatched* (`false`) as soon as every **released**
///   episode is watched, and otherwise offers *Mark season as watched* (`true`).
abstract final class LibrarySeasonWatchedPolicy {
  /// Returns `true` when [episodes] contains at least one released episode.
  static bool hasReleasedEpisodes(
    List<JellyfinEpisodeItem> episodes, {
    DateTime? referenceUtcNow,
  }) {
    for (final JellyfinEpisodeItem episode in episodes) {
      if (!episode.isUnreleased(referenceTime: referenceUtcNow)) {
        return true;
      }
    }
    return false;
  }

  /// Returns `true` when [episodes] contains at least one released episode and
  /// every released episode is marked watched.
  static bool areAllReleasedEpisodesWatched(
    List<JellyfinEpisodeItem> episodes, {
    DateTime? referenceUtcNow,
  }) {
    bool foundReleased = false;
    for (final JellyfinEpisodeItem episode in episodes) {
      if (episode.isUnreleased(referenceTime: referenceUtcNow)) {
        continue;
      }
      foundReleased = true;
      if (!episode.isPlayed) {
        return false;
      }
    }
    return foundReleased;
  }

  /// Counts the number of released episodes in [episodes] that are not yet
  /// marked watched.
  static int countUnplayedReleasedEpisodes(
    List<JellyfinEpisodeItem> episodes, {
    DateTime? referenceUtcNow,
  }) {
    int unplayedCount = 0;
    for (final JellyfinEpisodeItem episode in episodes) {
      if (!episode.isUnreleased(referenceTime: referenceUtcNow) &&
          !episode.isPlayed) {
        unplayedCount += 1;
      }
    }
    return unplayedCount;
  }

  /// Resolves the target played state (`true` = mark season as watched,
  /// `false` = mark season as unwatched) for the selected season, or returns
  /// `null` when the quick action must be hidden.
  ///
  /// Returns `null` when [cachedEpisodes] is `null` (still loading), empty, or
  /// contains exclusively unreleased/upcoming episodes.
  static bool? resolveTargetPlayedState({
    required List<JellyfinEpisodeItem>? cachedEpisodes,
    DateTime? referenceUtcNow,
  }) {
    if (cachedEpisodes == null || cachedEpisodes.isEmpty) {
      return null;
    }
    if (!hasReleasedEpisodes(
      cachedEpisodes,
      referenceUtcNow: referenceUtcNow,
    )) {
      return null;
    }
    final bool allReleasedWatched = areAllReleasedEpisodesWatched(
      cachedEpisodes,
      referenceUtcNow: referenceUtcNow,
    );
    return !allReleasedWatched;
  }
}
