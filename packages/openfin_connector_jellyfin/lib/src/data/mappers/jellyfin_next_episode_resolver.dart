import 'package:openfin_core/openfin_core.dart';

import 'jellyfin_image_url_builder.dart';

/// Resolves the next eligible TV episode from a Jellyfin series episode list
/// for Up Next display and seamless Auto-Play continuity.
///
/// ### Selection Invariants
/// 1. **Skips Specials (`S00`)**: Episodes whose `ParentIndexNumber` is `null`
///    or `<= 0` are excluded so Auto-Play never jumps into bonus extras.
/// 2. **Skips Unreleased / Virtual Items**: Episodes marked with
///    `LocationType == 'Virtual'`, `IsUnaired == true`, or a future
///    `PremiereDate` are excluded.
/// 3. **Cross-Season Continuity**: Remaining episodes are sorted ascending by
///    `(ParentIndexNumber, IndexNumber)` so the season finale (`S01E10`)
///    transitions seamlessly into the next season premiere (`S02E01`).
abstract final class JellyfinNextEpisodeResolver {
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

    if (candidates.isEmpty) {
      return null;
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
