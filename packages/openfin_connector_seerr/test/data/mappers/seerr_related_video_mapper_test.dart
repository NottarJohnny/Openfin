import 'package:openfin_connector_seerr/src/data/dtos/seerr_related_video_dto.dart';
import 'package:openfin_connector_seerr/src/data/mappers/seerr_related_video_mapper.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrRelatedVideoMapperTest', () {
    // Context: Seerr returns mixed relatedVideos including Featurette, Behind the Scenes, Vimeo, and YouTube Trailer/Teaser entries.
    // Expected result: Filters out non-trailer/teaser clips and non-YouTube providers, keeping only valid YouTube Trailer and Teaser sources.
    test(
      'toDomainList_mixedRelatedVideos_filtersToYoutubeTrailersAndTeasers',
      () {
        const List<SeerrRelatedVideoDto> dtos = <SeerrRelatedVideoDto>[
          SeerrRelatedVideoDto(
            key: 'dQw4w9WgXcQ',
            name: 'Official Trailer',
            type: 'Trailer',
            site: 'YouTube',
            official: true,
            languageCode: 'EN',
          ),
          SeerrRelatedVideoDto(
            key: 'featurette1',
            name: 'Making Of',
            type: 'Featurette',
            site: 'YouTube',
            official: true,
            languageCode: 'en',
          ),
          SeerrRelatedVideoDto(
            key: 'bts12345678',
            name: 'Behind the Scenes',
            type: 'Behind the Scenes',
            site: 'YouTube',
          ),
          SeerrRelatedVideoDto(
            key: 'vimeo999999',
            name: 'Vimeo Trailer',
            type: 'Trailer',
            site: 'Vimeo',
          ),
          SeerrRelatedVideoDto(
            url: 'https://youtu.be/abc123XYZ09',
            name: 'French Teaser',
            type: 'Teaser',
            languageCode: 'FR',
          ),
        ];

        final List<MediaTrailerSource> result =
            SeerrRelatedVideoMapper.toDomainList(dtos);

        expect(result, hasLength(2));
        expect(result[0].id, equals('dQw4w9WgXcQ'));
        expect(result[0].kind, equals(MediaTrailerKind.trailer));
        expect(result[0].origin, equals(MediaTrailerOrigin.youtube));
        expect(result[0].isOfficial, isTrue);
        expect(result[0].languageCode, equals('en'));
        expect(
          result[0].externalLaunchUrl,
          equals('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        );

        expect(result[1].id, equals('abc123XYZ09'));
        expect(result[1].kind, equals(MediaTrailerKind.teaser));
        expect(result[1].languageCode, equals('fr'));
        expect(
          result[1].externalLaunchUrl,
          equals('https://www.youtube.com/watch?v=abc123XYZ09'),
        );
      },
    );

    // Context: Duplicate video keys appear across multiple relatedVideos entries.
    // Expected result: Deduplicates by canonical video key while preserving first occurrence.
    test('toDomainList_duplicateVideoKeys_deduplicatesEntries', () {
      const List<SeerrRelatedVideoDto> dtos = <SeerrRelatedVideoDto>[
        SeerrRelatedVideoDto(
          key: 'dupKey12345',
          name: 'Primary Trailer',
          type: 'Trailer',
          site: 'YouTube',
          official: true,
        ),
        SeerrRelatedVideoDto(
          url: 'https://www.youtube.com/watch?v=dupKey12345',
          name: 'Duplicate Trailer',
          type: 'Trailer',
          site: 'YouTube',
        ),
      ];

      final List<MediaTrailerSource> result =
          SeerrRelatedVideoMapper.toDomainList(dtos);

      expect(result, hasLength(1));
      expect(result.single.name, equals('Primary Trailer'));
    });

    // Context: YouTube URLs appear in watch, short (youtu.be), embed, and shorts formats.
    // Expected result: Extracts the canonical video key from every supported YouTube URL shape.
    test('extractYouTubeVideoKey_supportedUrlFormats_extractsCanonicalKey', () {
      expect(
        SeerrRelatedVideoMapper.extractYouTubeVideoKey(
          rawUrl: 'https://www.youtube.com/watch?v=watchKey123&feature=share',
        ),
        equals('watchKey123'),
      );
      expect(
        SeerrRelatedVideoMapper.extractYouTubeVideoKey(
          rawUrl: 'https://youtu.be/shortKey456?t=12',
        ),
        equals('shortKey456'),
      );
      expect(
        SeerrRelatedVideoMapper.extractYouTubeVideoKey(
          rawUrl: 'https://www.youtube-nocookie.com/embed/embedKey789',
        ),
        equals('embedKey789'),
      );
      expect(
        SeerrRelatedVideoMapper.extractYouTubeVideoKey(
          rawUrl: 'https://m.youtube.com/shorts/shortsKey00',
        ),
        equals('shortsKey00'),
      );
    });

    // Context: URL points to a non-YouTube host or is malformed.
    // Expected result: Returns null instead of throwing or returning an invalid key.
    test('extractYouTubeVideoKey_unsupportedOrInvalidUrl_returnsNull', () {
      expect(
        SeerrRelatedVideoMapper.extractYouTubeVideoKey(
          rawUrl: 'https://vimeo.com/123456789',
        ),
        isNull,
      );
      expect(
        SeerrRelatedVideoMapper.extractYouTubeVideoKey(rawUrl: '   '),
        isNull,
      );
    });
  });
}
