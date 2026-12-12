import 'package:openfin_connector_jellyfin/src/data/dtos/jellyfin_media_source_dto.dart';
import 'package:openfin_connector_jellyfin/src/data/mappers/jellyfin_media_source_option_mapper.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinMediaSourceOptionMapperTest', () {
    // Context: A multi-version Jellyfin MediaSources payload contains a 4K HDR10 HEVC remux and a 1080p SDR H.264 encode.
    // Expected result: toDomainList extracts video dimensions, resolutionLabel, dynamicRangeLabel, videoCodecLabel, container, bitrate, sizeBytes, and runTimeTicks for every source.
    test(
      'toDomainList_multiVersionPayload_extractsResolutionHdrCodecBitrateAndSize',
      () {
        final List<JellyfinMediaSourceDto> dtos = <JellyfinMediaSourceDto>[
          JellyfinMediaSourceDto.fromJson(const <String, Object?>{
            'Id': 'src-4k',
            'Name': '4K Remux',
            'Container': 'mkv',
            'Bitrate': 52400000,
            'Size': 45000000000,
            'RunTimeTicks': 72000000000,
            'SupportsDirectPlay': true,
            'SupportsDirectStream': true,
            'SupportsTranscoding': true,
            'MediaStreams': <Object?>[
              <String, Object?>{
                'Type': 'Video',
                'Codec': 'hevc',
                'Width': 3840,
                'Height': 2160,
                'VideoRange': 'HDR',
                'VideoRangeType': 'HDR10',
                'IsDefault': true,
              },
              <String, Object?>{
                'Type': 'Audio',
                'Codec': 'eac3',
                'Channels': 6,
                'Language': 'eng',
              },
            ],
          }),
          JellyfinMediaSourceDto.fromJson(const <String, Object?>{
            'Id': 'src-1080p',
            'Name': '1080p Web-DL',
            'Container': 'mp4',
            'Bitrate': 8400000,
            'Size': 6400000000,
            'RunTimeTicks': 71500000000,
            'SupportsDirectPlay': true,
            'SupportsDirectStream': true,
            'SupportsTranscoding': true,
            'MediaStreams': <Object?>[
              <String, Object?>{
                'Type': 'Video',
                'Codec': 'h264',
                'Width': 1920,
                'Height': 1080,
                'VideoRange': 'SDR',
                'IsDefault': true,
              },
            ],
          }),
        ];

        final List<JellyfinMediaSourceOption> options =
            JellyfinMediaSourceOptionMapper.toDomainList(dtos);

        expect(options, hasLength(2));

        final JellyfinMediaSourceOption first = options[0];
        expect(first.id, 'src-4k');
        expect(first.name, '4K Remux');
        expect(first.container, 'mkv');
        expect(first.bitrate, 52400000);
        expect(first.sizeBytes, 45000000000);
        expect(first.runTimeTicks, 72000000000);
        expect(first.videoWidth, 3840);
        expect(first.videoHeight, 2160);
        expect(first.resolutionLabel, '4K');
        expect(first.dynamicRangeLabel, 'HDR10');
        expect(first.videoCodecLabel, 'HEVC');

        final JellyfinMediaSourceOption second = options[1];
        expect(second.id, 'src-1080p');
        expect(second.name, '1080p Web-DL');
        expect(second.container, 'mp4');
        expect(second.bitrate, 8400000);
        expect(second.sizeBytes, 6400000000);
        expect(second.videoWidth, 1920);
        expect(second.videoHeight, 1080);
        expect(second.resolutionLabel, '1080p');
        expect(second.dynamicRangeLabel, isNull);
        expect(second.videoCodecLabel, 'H.264');
      },
    );

    // Context: A JellyfinMediaSourceDto has no video stream in MediaStreams (audio-only or empty streams).
    // Expected result: toDomainList succeeds without throwing and leaves video dimensions and badges null.
    test('toDomainList_missingVideoStream_omitsVideoFieldsWithoutThrowing', () {
      final List<JellyfinMediaSourceDto> dtos = <JellyfinMediaSourceDto>[
        JellyfinMediaSourceDto.fromJson(const <String, Object?>{
          'Id': 'src-no-video',
          'Name': 'Audio Only',
          'Container': 'flac',
          'Bitrate': 1411000,
          'MediaStreams': <Object?>[
            <String, Object?>{
              'Type': 'Audio',
              'Codec': 'flac',
              'Channels': 2,
              'Language': 'eng',
            },
          ],
        }),
        JellyfinMediaSourceDto.fromJson(const <String, Object?>{
          'Id': 'src-empty-streams',
          'Name': 'Minimal Source',
          'MediaStreams': <Object?>[],
        }),
      ];

      final List<JellyfinMediaSourceOption> options =
          JellyfinMediaSourceOptionMapper.toDomainList(dtos);

      expect(options, hasLength(2));
      for (final JellyfinMediaSourceOption option in options) {
        expect(option.videoWidth, isNull);
        expect(option.videoHeight, isNull);
        expect(option.resolutionLabel, isNull);
        expect(option.dynamicRangeLabel, isNull);
        expect(option.videoCodecLabel, isNull);
      }
    });
  });
}
