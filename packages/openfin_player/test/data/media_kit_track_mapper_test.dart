import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_player/src/data/media_kit_track_mapper.dart';

void main() {
  group('MediaKitTrackMapperTest', () {
    // Context: media_kit emits synthetic 'auto' and 'no' audio tracks alongside real embedded and external URI tracks.
    // Expected result: Filters out synthetic sentinels and maps real audio tracks with normalized metadata and isExternal flags.
    test('mapAudioTracks_filtersSentinelsAndMapsMetadata', () {
      final List<AudioTrack> rawTracks = <AudioTrack>[
        AudioTrack.auto(),
        AudioTrack.no(),
        const AudioTrack('1', 'English 5.1', 'eng', codec: 'eac3'),
        AudioTrack.uri(
          'https://media.example.com/audio.m4a',
          title: 'Commentary',
          language: 'eng',
        ),
      ];

      final List<PlayerEngineTrack> mapped = MediaKitTrackMapper.mapAudioTracks(
        rawTracks,
      );

      expect(mapped, hasLength(2));
      expect(mapped[0].id, '1');
      expect(mapped[0].title, 'English 5.1');
      expect(mapped[0].languageCode, 'eng');
      expect(mapped[0].codec, 'eac3');
      expect(mapped[0].isExternal, isFalse);

      expect(mapped[1].id, 'https://media.example.com/audio.m4a');
      expect(mapped[1].title, 'Commentary');
      expect(mapped[1].isExternal, isTrue);
    });

    // Context: media_kit emits embedded, external URI, external data, and sentinel subtitle tracks.
    // Expected result: Excludes sentinels and marks both URI and data subtitle tracks as external.
    test('mapSubtitleTracks_handlesEmbeddedAndExternalSubtitles', () {
      final List<SubtitleTrack> rawTracks = <SubtitleTrack>[
        SubtitleTrack.auto(),
        SubtitleTrack.no(),
        const SubtitleTrack('2', 'French', 'fre', codec: 'subrip'),
        SubtitleTrack.uri(
          'https://media.example.com/sub.srt',
          title: 'English (External)',
          language: 'eng',
        ),
        SubtitleTrack.data(
          '1\n00:00:01,000 --> 00:00:02,000\nHello',
          title: 'Inline',
          language: 'eng',
        ),
      ];

      final List<PlayerEngineTrack> mapped =
          MediaKitTrackMapper.mapSubtitleTracks(rawTracks);

      expect(mapped, hasLength(3));
      expect(mapped[0].id, '2');
      expect(mapped[0].isExternal, isFalse);
      expect(mapped[1].title, 'English (External)');
      expect(mapped[1].isExternal, isTrue);
      expect(mapped[2].title, 'Inline');
      expect(mapped[2].isExternal, isTrue);
    });

    // Context: resolveActiveTrackId is called with null, 'auto', 'no', blank, and real track IDs.
    // Expected result: Returns null for sentinels/empty strings and trims valid track IDs.
    test('resolveActiveTrackId_sentinelsAndRealIds_returnsExpectedId', () {
      expect(MediaKitTrackMapper.resolveActiveTrackId(null), isNull);
      expect(MediaKitTrackMapper.resolveActiveTrackId('auto'), isNull);
      expect(MediaKitTrackMapper.resolveActiveTrackId('no'), isNull);
      expect(MediaKitTrackMapper.resolveActiveTrackId('   '), isNull);
      expect(MediaKitTrackMapper.resolveActiveTrackId(' 3 '), '3');
    });
  });
}
