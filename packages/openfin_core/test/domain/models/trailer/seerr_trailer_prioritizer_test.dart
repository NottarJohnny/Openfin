import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrTrailerPrioritizerTest', () {
    MediaTrailerSource buildCandidate({
      required String id,
      required MediaTrailerKind kind,
      required bool isOfficial,
      String? languageCode,
    }) {
      return MediaTrailerSource(
        id: id,
        origin: MediaTrailerOrigin.youtube,
        kind: kind,
        name: 'Candidate $id',
        isOfficial: isOfficial,
        languageCode: languageCode,
        youtubeVideoKey: id,
        externalLaunchUrl: 'https://www.youtube.com/watch?v=$id',
      );
    }

    // Context: The Seerr relatedVideos list has no trailer or teaser candidates.
    // Expected result: Returns null cleanly without throwing.
    test('selectPrimaryTrailer_emptyList_returnsNull', () {
      final MediaTrailerSource? selected =
          SeerrTrailerPrioritizer.selectPrimaryTrailer(
            candidates: const <MediaTrailerSource>[],
            preferredLanguageCode: 'fr',
          );

      expect(selected, isNull);
    });

    // Context: Candidates span all 8 priority tiers for active locale `fr`.
    // Expected result: Selects Tier 1 (official Trailer matching `fr`) first.
    test(
      'selectPrimaryTrailer_allEightTiersPresent_prefersOfficialLocaleTrailer',
      () {
        final List<MediaTrailerSource> candidates = <MediaTrailerSource>[
          buildCandidate(
            id: 'tier8',
            kind: MediaTrailerKind.teaser,
            isOfficial: false,
            languageCode: 'es',
          ),
          buildCandidate(
            id: 'tier7',
            kind: MediaTrailerKind.teaser,
            isOfficial: true,
            languageCode: 'en',
          ),
          buildCandidate(
            id: 'tier6',
            kind: MediaTrailerKind.teaser,
            isOfficial: false,
            languageCode: 'fr',
          ),
          buildCandidate(
            id: 'tier5',
            kind: MediaTrailerKind.teaser,
            isOfficial: true,
            languageCode: 'fr',
          ),
          buildCandidate(
            id: 'tier4',
            kind: MediaTrailerKind.trailer,
            isOfficial: false,
            languageCode: 'en',
          ),
          buildCandidate(
            id: 'tier3',
            kind: MediaTrailerKind.trailer,
            isOfficial: true,
            languageCode: 'en',
          ),
          buildCandidate(
            id: 'tier2',
            kind: MediaTrailerKind.trailer,
            isOfficial: false,
            languageCode: 'fr',
          ),
          buildCandidate(
            id: 'tier1',
            kind: MediaTrailerKind.trailer,
            isOfficial: true,
            languageCode: 'fr',
          ),
        ];

        final MediaTrailerSource? selected =
            SeerrTrailerPrioritizer.selectPrimaryTrailer(
              candidates: candidates,
              preferredLanguageCode: 'fr',
            );

        expect(selected?.id, equals('tier1'));
      },
    );

    // Context: Candidates are progressively pruned from Tier 1 down to Tier 8.
    // Expected result: Selects the exact expected tier at every step of the 8-tier hierarchy.
    test(
      'selectPrimaryTrailer_progressiveTierFallback_followsEightTierHierarchy',
      () {
        final List<MediaTrailerSource> orderedByTier = <MediaTrailerSource>[
          buildCandidate(
            id: 'tier1_official_locale_trailer',
            kind: MediaTrailerKind.trailer,
            isOfficial: true,
            languageCode: 'fr',
          ),
          buildCandidate(
            id: 'tier2_unofficial_locale_trailer',
            kind: MediaTrailerKind.trailer,
            isOfficial: false,
            languageCode: 'fr',
          ),
          buildCandidate(
            id: 'tier3_official_generic_trailer',
            kind: MediaTrailerKind.trailer,
            isOfficial: true,
            languageCode: 'en',
          ),
          buildCandidate(
            id: 'tier4_unofficial_generic_trailer',
            kind: MediaTrailerKind.trailer,
            isOfficial: false,
            languageCode: 'de',
          ),
          buildCandidate(
            id: 'tier5_official_locale_teaser',
            kind: MediaTrailerKind.teaser,
            isOfficial: true,
            languageCode: 'fr',
          ),
          buildCandidate(
            id: 'tier6_unofficial_locale_teaser',
            kind: MediaTrailerKind.teaser,
            isOfficial: false,
            languageCode: 'fr',
          ),
          buildCandidate(
            id: 'tier7_official_generic_teaser',
            kind: MediaTrailerKind.teaser,
            isOfficial: true,
            languageCode: 'en',
          ),
          buildCandidate(
            id: 'tier8_unofficial_generic_teaser',
            kind: MediaTrailerKind.teaser,
            isOfficial: false,
          ),
        ];

        for (
          int startIndex = 0;
          startIndex < orderedByTier.length;
          startIndex++
        ) {
          final List<MediaTrailerSource> remainingReversed = orderedByTier
              .sublist(startIndex)
              .reversed
              .toList();

          final MediaTrailerSource? selected =
              SeerrTrailerPrioritizer.selectPrimaryTrailer(
                candidates: remainingReversed,
                preferredLanguageCode: 'fr',
              );

          expect(selected?.id, equals(orderedByTier[startIndex].id));
        }
      },
    );

    // Context: Preferred language tag includes regional suffix and mixed casing (`fr-FR`, `FR_CA`).
    // Expected result: Normalizes subtags to primary ISO 639-1 code and matches locale candidates.
    test(
      'selectPrimaryTrailer_regionalLocaleCode_normalizesAndMatchesPrimarySubtag',
      () {
        final List<MediaTrailerSource> candidates = <MediaTrailerSource>[
          buildCandidate(
            id: 'en_official',
            kind: MediaTrailerKind.trailer,
            isOfficial: true,
            languageCode: 'en',
          ),
          buildCandidate(
            id: 'fr_regional',
            kind: MediaTrailerKind.trailer,
            isOfficial: true,
            languageCode: 'FR_CA',
          ),
        ];

        final MediaTrailerSource? selected =
            SeerrTrailerPrioritizer.selectPrimaryTrailer(
              candidates: candidates,
              preferredLanguageCode: 'fr-FR',
            );

        expect(selected?.id, equals('fr_regional'));
      },
    );

    // Context: Two candidates share the exact same priority tier.
    // Expected result: Preserves upstream ordering by selecting the first encountered candidate.
    test('selectPrimaryTrailer_sameTierTie_preservesUpstreamOrder', () {
      final List<MediaTrailerSource> candidates = <MediaTrailerSource>[
        buildCandidate(
          id: 'first_official_en',
          kind: MediaTrailerKind.trailer,
          isOfficial: true,
          languageCode: 'en',
        ),
        buildCandidate(
          id: 'second_official_en',
          kind: MediaTrailerKind.trailer,
          isOfficial: true,
          languageCode: 'en',
        ),
      ];

      final MediaTrailerSource? selected =
          SeerrTrailerPrioritizer.selectPrimaryTrailer(
            candidates: candidates,
            preferredLanguageCode: 'en',
          );

      expect(selected?.id, equals('first_official_en'));
    });
  });
}
