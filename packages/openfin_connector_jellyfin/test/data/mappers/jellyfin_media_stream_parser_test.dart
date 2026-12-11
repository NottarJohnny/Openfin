import 'package:openfin_connector_jellyfin/src/data/dtos/jellyfin_media_stream_dto.dart';
import 'package:openfin_connector_jellyfin/src/data/mappers/jellyfin_media_stream_parser.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinMediaStreamParserTest', () {
    // Context: MediaStreams contain a 4K Dolby Vision HEVC video track, multiple audio tracks (AAC 2.0 default + Dolby Atmos 7.1), duplicate audio languages, and separate subtitle languages.
    // Expected result: Extracts 4K / DV / HEVC video badges, ranks Dolby Atmos 7.1 as primary audio, and deduplicates audio and subtitle languages independently.
    test(
      'parseStreams_4kDolbyVisionAtmosAndLanguages_extractsAllBadgesSeparately',
      () {
        const List<JellyfinMediaStreamDto> streams = <JellyfinMediaStreamDto>[
          JellyfinMediaStreamDto(
            type: 'Video',
            codec: 'hevc',
            width: 3840,
            height: 1600,
            videoRange: 'HDR',
            videoRangeType: 'DOVIWithHDR10',
            isDefault: true,
          ),
          JellyfinMediaStreamDto(
            type: 'Audio',
            codec: 'aac',
            channels: 2,
            channelLayout: 'stereo',
            language: 'fre',
            displayTitle: 'French AAC 2.0',
            isDefault: true,
          ),
          JellyfinMediaStreamDto(
            type: 'Audio',
            codec: 'truehd',
            profile: 'Dolby TrueHD + Dolby Atmos',
            channels: 8,
            channelLayout: '7.1',
            language: 'eng',
            displayTitle: 'English TrueHD Atmos 7.1',
          ),
          JellyfinMediaStreamDto(
            type: 'Audio',
            codec: 'ac3',
            channels: 6,
            language: 'ENG',
            displayTitle: 'English Commentary',
          ),
          JellyfinMediaStreamDto(
            type: 'Subtitle',
            language: 'eng',
            displayTitle: 'English',
          ),
          JellyfinMediaStreamDto(
            type: 'Subtitle',
            language: 'eng',
            displayTitle: 'English SDH',
            isDefault: true,
          ),
          JellyfinMediaStreamDto(
            type: 'Subtitle',
            language: 'jpn',
            displayTitle: 'Japanese',
          ),
          JellyfinMediaStreamDto(
            type: 'Subtitle',
            language: 'und',
            displayTitle: 'Unknown',
          ),
        ];

        final JellyfinMediaStreamSummary summary =
            JellyfinMediaStreamParser.parse(streams);

        expect(summary.videoQuality?.resolutionLabel, '4K');
        expect(summary.videoQuality?.dynamicRangeLabel, 'DV');
        expect(summary.videoQuality?.codecLabel, 'HEVC');

        expect(summary.audioQuality?.formatLabel, 'Dolby Atmos');
        expect(summary.audioQuality?.channelLayoutLabel, '7.1');

        expect(
          summary.audioLanguages.map(
            (JellyfinLanguageTrack t) => t.languageCode,
          ),
          <String>['fre', 'eng'],
        );
        expect(
          summary.subtitleLanguages.map(
            (JellyfinLanguageTrack t) => t.languageCode,
          ),
          <String>['eng', 'jpn'],
        );
        expect(summary.subtitleLanguages.first.isDefault, isTrue);
      },
    );

    // Context: MediaStreams list is empty or contains only non-media stream types.
    // Expected result: Returns JellyfinMediaStreamSummary.empty with null video/audio quality and empty language lists.
    test('parseStreams_emptyStreams_returnsEmptySummary', () {
      final JellyfinMediaStreamSummary emptyResult =
          JellyfinMediaStreamParser.parse(const <JellyfinMediaStreamDto>[]);

      expect(emptyResult, JellyfinMediaStreamSummary.empty);
      expect(emptyResult.videoQuality, isNull);
      expect(emptyResult.audioQuality, isNull);
      expect(emptyResult.audioLanguages, isEmpty);
      expect(emptyResult.subtitleLanguages, isEmpty);
    });
  });
}
