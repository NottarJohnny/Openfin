import 'media_trailer_kind.dart';
import 'media_trailer_source.dart';

/// Pure-Dart deterministic prioritizer selecting the single best trailer
/// candidate from Seerr `relatedVideos` according to Openfin's 8-tier locale
/// and officiality hierarchy.
abstract final class SeerrTrailerPrioritizer {
  /// Selects the highest-priority [MediaTrailerSource] from [candidates] for
  /// [preferredLanguageCode] (for example `'fr'` or `'en'`), returning `null`
  /// when [candidates] is empty.
  ///
  /// ### Priority Order (1 = highest, 8 = lowest)
  /// 1. Official `Trailer` matching [preferredLanguageCode].
  /// 2. Any `Trailer` matching [preferredLanguageCode].
  /// 3. Official `Trailer` in a generic/default language.
  /// 4. Any `Trailer` in a generic/default language.
  /// 5. Official `Teaser` matching [preferredLanguageCode].
  /// 6. Any `Teaser` matching [preferredLanguageCode].
  /// 7. Official `Teaser` in a generic/default language.
  /// 8. Any `Teaser` in a generic/default language.
  static MediaTrailerSource? selectPrimaryTrailer({
    required List<MediaTrailerSource> candidates,
    required String preferredLanguageCode,
  }) {
    if (candidates.isEmpty) {
      return null;
    }

    // WHY: Normalize locale tags such as `fr-FR` or `en_US` down to their
    // primary ISO 639-1 subtag so Seerr's 2-letter `iso_639_1` metadata matches
    // reliably regardless of regional suffix or casing.
    final String normalizedPreferredLanguage = _normalizeLanguageCode(
      preferredLanguageCode,
    );

    MediaTrailerSource? bestCandidate;
    int bestRank = 999;

    // Step 1: Score every candidate against the 8-tier hierarchy while keeping
    // the first candidate encountered within the same tier (stable tie-break
    // preserving upstream ordering).
    for (final MediaTrailerSource candidate in candidates) {
      final int candidateRank = _computePriorityRank(
        candidate: candidate,
        normalizedPreferredLanguage: normalizedPreferredLanguage,
      );
      if (candidateRank < bestRank) {
        bestRank = candidateRank;
        bestCandidate = candidate;
        // Short-circuit immediately once a Tier-1 match is found.
        if (bestRank == 1) {
          break;
        }
      }
    }

    return bestCandidate;
  }

  /// Computes a `1..8` priority rank (lower is better) for [candidate].
  static int _computePriorityRank({
    required MediaTrailerSource candidate,
    required String normalizedPreferredLanguage,
  }) {
    final bool isTrailer = candidate.kind == MediaTrailerKind.trailer;
    final String candidateLanguage = _normalizeLanguageCode(
      candidate.languageCode ?? '',
    );
    final bool matchesPreferredLocale =
        normalizedPreferredLanguage.isNotEmpty &&
        candidateLanguage == normalizedPreferredLanguage;

    // Step 2: Partition first by kind (Trailer tiers 1..4 vs Teaser tiers 5..8),
    // then by locale match, and finally by official flag.
    final int kindOffset = isTrailer ? 0 : 4;
    if (matchesPreferredLocale) {
      return kindOffset + (candidate.isOfficial ? 1 : 2);
    }
    return kindOffset + (candidate.isOfficial ? 3 : 4);
  }

  /// Extracts the lowercase primary ISO 639-1 language subtag from [rawCode].
  static String _normalizeLanguageCode(String rawCode) {
    final String trimmed = rawCode.trim().toLowerCase();
    if (trimmed.isEmpty) {
      return '';
    }
    final int dashIndex = trimmed.indexOf('-');
    final int underscoreIndex = trimmed.indexOf('_');
    int separatorIndex = -1;
    if (dashIndex > 0 && underscoreIndex > 0) {
      separatorIndex = dashIndex < underscoreIndex
          ? dashIndex
          : underscoreIndex;
    } else if (dashIndex > 0) {
      separatorIndex = dashIndex;
    } else if (underscoreIndex > 0) {
      separatorIndex = underscoreIndex;
    }
    return separatorIndex > 0 ? trimmed.substring(0, separatorIndex) : trimmed;
  }
}
