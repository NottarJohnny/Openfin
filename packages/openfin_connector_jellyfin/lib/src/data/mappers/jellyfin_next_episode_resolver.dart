import 'package:openfin_core/openfin_core.dart';

import 'jellyfin_image_url_builder.dart';

/// Resolves eligible adjacent (previous and next) TV episodes from a Jellyfin
/// series episode list for in-player Previous/Next navigation, Up Next display,
/// and seamless Auto-Play continuity.
///
/// ### Selection Invariants
/// 1. **Strict `Season 0` Specials Isolation**: Episodes whose
///    `ParentIndexNumber` is `null` or `<= 0` are excluded from eligible
///    candidates, and playing a Special directly returns
///    [JellyfinAdjacentEpisodes.empty] so Specials remain completely isolated
///    from regular season continuity.
/// 2. **Skips Unreleased / Virtual Items**: Episodes marked with
///    `LocationType == 'Virtual'`, `IsUnaired == true`, or a future
///    `PremiereDate` are excluded.
/// 3. **Cross-Season Continuity**: Remaining episodes are sorted ascending by
///    `(ParentIndexNumber, IndexNumber)` so the season finale (`S01E10`)
///    transitions seamlessly into the next season premiere (`S02E01`) and
///    vice versa.
abstract final class JellyfinNextEpisodeResolver {
  /// Resolves both the immediately preceding and immediately following eligible
  /// regular episodes around [currentEpisodeId] (with fallback ordering via
  /// [currentSeasonNumber] and [currentEpisodeNumber]).
  ///
  /// Returns [JellyfinAdjacentEpisodes.empty] when playing a Special
  /// (`Season 0`) directly or when no eligible regular episodes exist.
  static JellyfinAdjacentEpisodes resolveAdjacentEpisodes({
    required List<Object?> rawEpisodeItems,
    required String canonicalServerUrl,
    required String seriesId,
    required String currentEpisodeId,
    int? currentSeasonNumber,
    int? currentEpisodeNumber,
    DateTime? referenceUtcNow,
  }) {
    // WHY: Specials (`Season 0`) must remain strictly isolated from regular
    // season Previous/Next navigation. If the caller already knows the active
    // episode is a Special, or if its raw Jellyfin entry has
    // `ParentIndexNumber <= 0`, return empty immediately so neither Previous
    // nor Next jumps into or out of Season 0.
    if (currentSeasonNumber != null && currentSeasonNumber <= 0) {
      return JellyfinAdjacentEpisodes.empty;
    }
    if (_isCurrentEpisodeSpecialInRawItems(
      rawEpisodeItems: rawEpisodeItems,
      currentEpisodeId: currentEpisodeId,
    )) {
      return JellyfinAdjacentEpisodes.empty;
    }

    final DateTime nowUtc = (referenceUtcNow ?? DateTime.now()).toUtc();
    final List<_EligibleEpisodeCandidate> candidates =
        _collectSortedEligibleCandidates(
          rawEpisodeItems: rawEpisodeItems,
          canonicalServerUrl: canonicalServerUrl,
          seriesId: seriesId,
          nowUtc: nowUtc,
        );

    if (candidates.isEmpty) {
      return JellyfinAdjacentEpisodes.empty;
    }

    // Primary lookup: find exact current episode ID in the sorted eligible list.
    final int exactIndex = candidates.indexWhere(
      (candidate) => candidate.target.episodeId == currentEpisodeId,
    );
    if (exactIndex >= 0) {
      final JellyfinNextEpisodeTarget? previousEpisode = exactIndex > 0
          ? candidates[exactIndex - 1].target
          : null;
      final JellyfinNextEpisodeTarget? nextEpisode =
          exactIndex + 1 < candidates.length
          ? candidates[exactIndex + 1].target
          : null;
      return JellyfinAdjacentEpisodes(
        previousEpisode: previousEpisode,
        nextEpisode: nextEpisode,
      );
    }

    // Fallback lookup: if the currently playing regular episode was omitted
    // from the eligible list (for example a transiently missing entry), use
    // `(currentSeasonNumber, currentEpisodeNumber)` ordering to locate its
    // nearest strictly preceding and strictly following regular episodes.
    if (currentSeasonNumber != null &&
        currentSeasonNumber > 0 &&
        currentEpisodeNumber != null) {
      JellyfinNextEpisodeTarget? previousEpisode;
      JellyfinNextEpisodeTarget? nextEpisode;
      for (final _EligibleEpisodeCandidate candidate in candidates) {
        final bool isEarlierSeason =
            candidate.seasonNumber < currentSeasonNumber;
        final bool isEarlierInSameSeason =
            candidate.seasonNumber == currentSeasonNumber &&
            candidate.episodeNumber < currentEpisodeNumber;
        if (isEarlierSeason || isEarlierInSameSeason) {
          previousEpisode = candidate.target;
          continue;
        }

        final bool isLaterSeason = candidate.seasonNumber > currentSeasonNumber;
        final bool isLaterInSameSeason =
            candidate.seasonNumber == currentSeasonNumber &&
            candidate.episodeNumber > currentEpisodeNumber;
        if (nextEpisode == null && (isLaterSeason || isLaterInSameSeason)) {
          nextEpisode = candidate.target;
        }
      }
      return JellyfinAdjacentEpisodes(
        previousEpisode: previousEpisode,
        nextEpisode: nextEpisode,
      );
    }

    return JellyfinAdjacentEpisodes.empty;
  }

  /// Resolves the next eligible episode after [currentEpisodeId] (with
  /// fallback ordering via [currentSeasonNumber] and [currentEpisodeNumber]).
  ///
  /// Returns `null` when the user is watching the last available episode of
  /// the series.
  static JellyfinNextEpisodeTarget? resolveNextEpisode({
    required List<Object?> rawEpisodeItems,
    required String canonicalServerUrl,
    required String seriesId,
    required String currentEpisodeId,
    int? currentSeasonNumber,
    int? currentEpisodeNumber,
    DateTime? referenceUtcNow,
  }) {
    final DateTime nowUtc = (referenceUtcNow ?? DateTime.now()).toUtc();
    final List<_EligibleEpisodeCandidate> candidates =
        _collectSortedEligibleCandidates(
          rawEpisodeItems: rawEpisodeItems,
          canonicalServerUrl: canonicalServerUrl,
          seriesId: seriesId,
          nowUtc: nowUtc,
        );

    if (candidates.isEmpty) {
      return null;
    }

    // Primary lookup: find exact current episode ID in the sorted eligible list.
    final int exactIndex = candidates.indexWhere(
      (candidate) => candidate.target.episodeId == currentEpisodeId,
    );
    if (exactIndex >= 0) {
      final int nextIndex = exactIndex + 1;
      if (nextIndex < candidates.length) {
        return candidates[nextIndex].target;
      }
      return null;
    }

    // Fallback lookup: if the currently playing episode was not in the eligible
    // list (for example a missing season number or Special), pick the first
    // eligible episode strictly after `(currentSeasonNumber, currentEpisodeNumber)`.
    if (currentSeasonNumber != null && currentEpisodeNumber != null) {
      for (final _EligibleEpisodeCandidate candidate in candidates) {
        final bool isLaterSeason = candidate.seasonNumber > currentSeasonNumber;
        final bool isLaterInSameSeason =
            candidate.seasonNumber == currentSeasonNumber &&
            candidate.episodeNumber > currentEpisodeNumber;
        if (isLaterSeason || isLaterInSameSeason) {
          return candidate.target;
        }
      }
    }

    return null;
  }

  static bool _isCurrentEpisodeSpecialInRawItems({
    required List<Object?> rawEpisodeItems,
    required String currentEpisodeId,
  }) {
    for (final Object? rawEntry in rawEpisodeItems) {
      if (rawEntry is! Map<Object?, Object?>) {
        continue;
      }
      final Object? rawId = rawEntry['Id'];
      if (rawId is String && rawId.trim() == currentEpisodeId) {
        final int? seasonNumber = _parseOptionalInt(
          rawEntry['ParentIndexNumber'],
        );
        return seasonNumber != null && seasonNumber <= 0;
      }
    }
    return false;
  }

  static List<_EligibleEpisodeCandidate> _collectSortedEligibleCandidates({
    required List<Object?> rawEpisodeItems,
    required String canonicalServerUrl,
    required String seriesId,
    required DateTime nowUtc,
  }) {
    final List<_EligibleEpisodeCandidate> candidates =
        <_EligibleEpisodeCandidate>[];

    for (final Object? rawEntry in rawEpisodeItems) {
      if (rawEntry is! Map<Object?, Object?>) {
        continue;
      }
      final _EligibleEpisodeCandidate? candidate = _parseCandidate(
        rawEntry: rawEntry,
        canonicalServerUrl: canonicalServerUrl,
        fallbackSeriesId: seriesId,
        nowUtc: nowUtc,
      );
      if (candidate != null) {
        candidates.add(candidate);
      }
    }

    candidates.sort((first, second) {
      final int seasonComparison = first.seasonNumber.compareTo(
        second.seasonNumber,
      );
      if (seasonComparison != 0) {
        return seasonComparison;
      }
      return first.episodeNumber.compareTo(second.episodeNumber);
    });

    return candidates;
  }

  static _EligibleEpisodeCandidate? _parseCandidate({
    required Map<Object?, Object?> rawEntry,
    required String canonicalServerUrl,
    required String fallbackSeriesId,
    required DateTime nowUtc,
  }) {
    final Object? rawId = rawEntry['Id'];
    final Object? rawName = rawEntry['Name'];
    if (rawId is! String ||
        rawId.trim().isEmpty ||
        rawName is! String ||
        rawName.trim().isEmpty) {
      return null;
    }

    // Exclude virtual / missing / unaired episodes.
    final Object? rawLocationType = rawEntry['LocationType'];
    if (rawLocationType is String &&
        rawLocationType.trim().toLowerCase() == 'virtual') {
      return null;
    }
    if (rawEntry['IsUnaired'] == true) {
      return null;
    }

    final Object? rawPremiereDate = rawEntry['PremiereDate'];
    if (rawPremiereDate is String && rawPremiereDate.trim().isNotEmpty) {
      final DateTime? parsedPremiere = DateTime.tryParse(
        rawPremiereDate.trim(),
      );
      if (parsedPremiere != null && parsedPremiere.toUtc().isAfter(nowUtc)) {
        return null;
      }
    }

    final int? seasonNumber = _parseOptionalInt(rawEntry['ParentIndexNumber']);
    final int? episodeNumber = _parseOptionalInt(rawEntry['IndexNumber']);

    // Exclude Specials (`S00`) and unnumbered episodes from Auto-Play.
    if (seasonNumber == null || seasonNumber <= 0 || episodeNumber == null) {
      return null;
    }

    final String resolvedEpisodeId = rawId.trim();
    final String? primaryImageTag = _extractPrimaryImageTag(
      rawEntry['ImageTags'],
    );
    final String? thumbnailUrl = JellyfinImageUrlBuilder.buildPrimaryPosterUrl(
      canonicalServerUrl: canonicalServerUrl,
      itemId: resolvedEpisodeId,
      primaryImageTag: primaryImageTag,
      maxWidth: JellyfinImageUrlBuilder.defaultEpisodeStillMaxWidth,
    );

    final Object? rawSeriesName = rawEntry['SeriesName'];
    final String? seriesTitle =
        rawSeriesName is String && rawSeriesName.trim().isNotEmpty
        ? rawSeriesName.trim()
        : null;

    return (
      seasonNumber: seasonNumber,
      episodeNumber: episodeNumber,
      target: JellyfinNextEpisodeTarget(
        episodeId: resolvedEpisodeId,
        seriesId: fallbackSeriesId,
        title: rawName.trim(),
        seriesTitle: seriesTitle,
        seasonNumber: seasonNumber,
        episodeNumber: episodeNumber,
        thumbnailUrl: thumbnailUrl,
        runTimeTicks: _parseOptionalInt(rawEntry['RunTimeTicks']),
      ),
    );
  }

  static String? _extractPrimaryImageTag(Object? rawImageTags) {
    if (rawImageTags is! Map<Object?, Object?>) {
      return null;
    }
    final Object? primaryTag = rawImageTags['Primary'];
    if (primaryTag is String && primaryTag.trim().isNotEmpty) {
      return primaryTag.trim();
    }
    return null;
  }

  static int? _parseOptionalInt(Object? rawValue) {
    if (rawValue is int) {
      return rawValue;
    }
    if (rawValue is num) {
      return rawValue.toInt();
    }
    return null;
  }
}

typedef _EligibleEpisodeCandidate = ({
  int seasonNumber,
  int episodeNumber,
  JellyfinNextEpisodeTarget target,
});
