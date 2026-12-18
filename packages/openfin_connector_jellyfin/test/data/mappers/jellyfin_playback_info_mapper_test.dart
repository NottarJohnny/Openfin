import 'package:openfin_connector_jellyfin/src/data/dtos/jellyfin_media_source_dto.dart';
import 'package:openfin_connector_jellyfin/src/data/dtos/jellyfin_playback_info_dto.dart';
import 'package:openfin_connector_jellyfin/src/data/mappers/jellyfin_playback_info_mapper.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinPlaybackInfoMapperTest', () {
    const String serverUrlWithSubpath =
        'https://media.example.com:8920/jellyfin';
    const String itemId = 'item-42';
    const String accessToken = 'secret-token-123';

    JellyfinPlaybackInfoDto buildDto({
      bool supportsDirectPlay = true,
      bool supportsDirectStream = true,
      bool supportsTranscoding = true,
      String? transcodingUrl =
          '/videos/item-42/master.m3u8?MediaSourceId=src-1&api_key=secret-token-123',
      List<Map<Object?, Object?>> mediaStreams =
          const <Map<Object?, Object?>>[],
    }) {
      return JellyfinPlaybackInfoDto(
        playSessionId: 'play-session-1',
        mediaSources: <JellyfinMediaSourceDto>[
          JellyfinMediaSourceDto(
            id: 'src-1',
            name: 'Movie.2024.1080p.mkv',
            container: 'mkv',
            bitrate: 8000000,
            runTimeTicks: 72000000000,
            supportsDirectPlay: supportsDirectPlay,
            supportsDirectStream: supportsDirectStream,
            supportsTranscoding: supportsTranscoding,
            transcodingUrl: transcodingUrl,
            defaultAudioStreamIndex: 1,
            defaultSubtitleStreamIndex: 2,
            mediaStreams: mediaStreams,
          ),
        ],
      );
    }

    // Context: MediaSource supports Direct Play and forceTranscoding is false on a server behind a reverse-proxy subpath.
    // Expected result: Resolves JellyfinPlaybackMethod.directPlay with a subpath-preserving direct stream URL and preserves transcodingUrl.
    test(
      'toDomain_directPlaySupported_resolvesDirectPlayAndPreservesSubpath',
      () {
        final JellyfinPlaybackInfo info = JellyfinPlaybackInfoMapper.toDomain(
          dto: buildDto(),
          canonicalServerUrl: serverUrlWithSubpath,
          itemId: itemId,
          accessToken: accessToken,
          forceTranscoding: false,
        );

        expect(info.playSessionId, 'play-session-1');
        expect(info.sources, hasLength(1));
        final JellyfinPlaybackSource source = info.sources.first;
        expect(source.resolvedPlayMethod, JellyfinPlaybackMethod.directPlay);
        expect(
          source.resolvedStreamUrl,
          'https://media.example.com:8920/jellyfin/Videos/item-42/stream'
          '?static=true&mediaSourceId=src-1&playSessionId=play-session-1'
          '&api_key=secret-token-123',
        );
        expect(
          source.transcodingUrl,
          'https://media.example.com:8920/jellyfin/videos/item-42/master.m3u8'
          '?MediaSourceId=src-1&api_key=secret-token-123',
        );
      },
    );

    // Context: MediaSource does not support Direct Play, supports Direct Stream, and forceTranscoding is false.
    // Expected result: Resolves JellyfinPlaybackMethod.directStream using the direct stream URL.
    test('toDomain_directStreamOnly_resolvesDirectStream', () {
      final JellyfinPlaybackInfo info = JellyfinPlaybackInfoMapper.toDomain(
        dto: buildDto(supportsDirectPlay: false),
        canonicalServerUrl: serverUrlWithSubpath,
        itemId: itemId,
        accessToken: accessToken,
        forceTranscoding: false,
      );

      final JellyfinPlaybackSource source = info.sources.first;
      expect(source.resolvedPlayMethod, JellyfinPlaybackMethod.directStream);
      expect(source.resolvedStreamUrl, source.directPlayUrl);
    });

    // Context: forceTranscoding is true even though Direct Play is supported, and TranscodingUrl already includes the subpath.
    // Expected result: Resolves JellyfinPlaybackMethod.transcode without duplicating the reverse-proxy subpath.
    test(
      'toDomain_forceTranscodingWithPrefixedSubpath_resolvesHlsWithoutDuplicateSubpath',
      () {
        final JellyfinPlaybackInfo info = JellyfinPlaybackInfoMapper.toDomain(
          dto: buildDto(
            transcodingUrl:
                '/jellyfin/videos/item-42/master.m3u8?MediaSourceId=src-1',
          ),
          canonicalServerUrl: serverUrlWithSubpath,
          itemId: itemId,
          accessToken: accessToken,
          forceTranscoding: true,
        );

        final JellyfinPlaybackSource source = info.sources.first;
        expect(source.resolvedPlayMethod, JellyfinPlaybackMethod.transcode);
        expect(
          source.resolvedStreamUrl,
          'https://media.example.com:8920/jellyfin/videos/item-42/master.m3u8'
          '?MediaSourceId=src-1&api_key=secret-token-123',
        );
      },
    );

    // Context: MediaStreams contain video, audio, plain-text SRT external subtitle, and styled ASS subtitle tracks.
    // Expected result: Video is omitted, audio and subtitle tracks are separated with subpath-safe DeliveryUrl and accurate isTextSubtitle flags.
    test('toDomain_mediaStreams_mapsAudioAndSubtitleTracksAccurately', () {
      final JellyfinPlaybackInfo info = JellyfinPlaybackInfoMapper.toDomain(
        dto: buildDto(
          mediaStreams: const <Map<Object?, Object?>>[
            <String, Object?>{'Type': 'Video', 'Index': 0, 'Codec': 'hevc'},
            <String, Object?>{
              'Type': 'Audio',
              'Index': 1,
              'Language': 'eng',
              'Codec': 'eac3',
              'Channels': 6,
              'ChannelLayout': '5.1',
              'DisplayTitle': 'English EAC3 5.1',
              'IsDefault': true,
            },
            <String, Object?>{
              'Type': 'Subtitle',
              'Index': 2,
              'Language': 'fre',
              'Codec': 'subrip',
              'DisplayTitle': 'French (SRT)',
              'IsExternal': true,
              'DeliveryMethod': 'External',
              'DeliveryUrl': '/Videos/item-42/src-1/Subtitles/2/Stream.srt',
            },
            <String, Object?>{
              'Type': 'Subtitle',
              'Index': 3,
              'Language': 'jpn',
              'Codec': 'ass',
              'IsForced': true,
            },
          ],
        ),
        canonicalServerUrl: serverUrlWithSubpath,
        itemId: itemId,
        accessToken: accessToken,
        forceTranscoding: false,
      );

      final JellyfinPlaybackSource source = info.sources.first;
      expect(source.audioTracks, hasLength(1));
      expect(source.audioTracks.first.index, 1);
      expect(source.audioTracks.first.languageCode, 'eng');
      expect(source.audioTracks.first.channels, 6);
      expect(source.audioTracks.first.isDefault, isTrue);

      expect(source.subtitleTracks, hasLength(2));
      final JellyfinMediaStreamTrack srtTrack = source.subtitleTracks[0];
      expect(srtTrack.index, 2);
      expect(srtTrack.isTextSubtitle, isTrue);
      expect(srtTrack.isExternal, isTrue);
      expect(
        srtTrack.externalDeliveryUrl,
        'https://media.example.com:8920/jellyfin/Videos/item-42/src-1/Subtitles/2/Stream.srt'
        '?api_key=secret-token-123',
      );

      final JellyfinMediaStreamTrack assTrack = source.subtitleTracks[1];
      expect(assTrack.index, 3);
      expect(assTrack.isTextSubtitle, isFalse);
      expect(assTrack.isForced, isTrue);
      expect(assTrack.displayTitle, 'JPN · ASS');
    });

    // Context: Server returns cleartext http://, uppercase HTTP://, file://,
    // or protocol-relative ///host URLs for TranscodingUrl / DeliveryUrl.
    // Expected result: resolveSubpathSafeUrl rejects all non-HTTPS or
    // protocol-relative payloads by returning null.
    test(
      'resolveSubpathSafeUrl_cleartextFileOrProtocolRelative_returnsNull',
      () {
        expect(
          JellyfinPlaybackInfoMapper.resolveSubpathSafeUrl(
            canonicalServerUrl: serverUrlWithSubpath,
            relativeOrAbsoluteUrl:
                'http://media.example.com/videos/item-42/master.m3u8',
          ),
          isNull,
        );
        expect(
          JellyfinPlaybackInfoMapper.resolveSubpathSafeUrl(
            canonicalServerUrl: serverUrlWithSubpath,
            relativeOrAbsoluteUrl:
                'HTTP://media.example.com/videos/item-42/master.m3u8',
          ),
          isNull,
        );
        expect(
          JellyfinPlaybackInfoMapper.resolveSubpathSafeUrl(
            canonicalServerUrl: serverUrlWithSubpath,
            relativeOrAbsoluteUrl: 'file:///etc/passwd',
          ),
          isNull,
        );
        expect(
          JellyfinPlaybackInfoMapper.resolveSubpathSafeUrl(
            canonicalServerUrl: serverUrlWithSubpath,
            relativeOrAbsoluteUrl: '///evil.example/sub.srt',
          ),
          isNull,
        );
        expect(
          JellyfinPlaybackInfoMapper.resolveSubpathSafeUrl(
            canonicalServerUrl: serverUrlWithSubpath,
            relativeOrAbsoluteUrl: '//evil.example/sub.srt',
          ),
          isNull,
        );
      },
    );

    // Context: External subtitle DeliveryUrl points to a cross-origin HTTPS
    // CDN rather than the configured Jellyfin origin.
    // Expected result: Preserves the HTTPS URL without leaking api_key to the
    // third-party origin.
    test('toDomain_crossOriginExternalSubtitle_doesNotAppendApiKey', () {
      final JellyfinPlaybackInfo info = JellyfinPlaybackInfoMapper.toDomain(
        dto: buildDto(
          mediaStreams: const <Map<Object?, Object?>>[
            <String, Object?>{
              'Type': 'Subtitle',
              'Index': 4,
              'Language': 'eng',
              'Codec': 'srt',
              'IsExternal': true,
              'DeliveryMethod': 'External',
              'DeliveryUrl': 'https://cdn.other.example/subtitles/en.srt',
            },
          ],
        ),
        canonicalServerUrl: serverUrlWithSubpath,
        itemId: itemId,
        accessToken: accessToken,
        forceTranscoding: false,
      );

      final JellyfinMediaStreamTrack track =
          info.sources.first.subtitleTracks.single;
      expect(
        track.externalDeliveryUrl,
        'https://cdn.other.example/subtitles/en.srt',
      );
      expect(track.externalDeliveryUrl, isNot(contains('api_key')));
    });

    // Context: Canonical server URL is a verified 127.0.0.1 loopback capability-bridge wire URL with an upstream /jellyfin reverse-proxy subpath.
    // Expected result: Preserves /t/<64-hex>/jellyfin/jellyfin without duplicating /jellyfin/jellyfin on HLS TranscodingUrl and external subtitle DeliveryUrl.
    test(
      'toDomain_loopbackBridgeBaseUrlWithReverseProxySubpath_preservesTokenAndAvoidsDuplicateSubpath',
      () {
        const String bridgeToken =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        const String loopbackSubpathBaseUrl =
            'http://127.0.0.1:54123/t/$bridgeToken/jellyfin/jellyfin';

        final JellyfinPlaybackInfo info = JellyfinPlaybackInfoMapper.toDomain(
          dto: buildDto(
            transcodingUrl:
                '/jellyfin/videos/item-42/master.m3u8?MediaSourceId=src-1',
            mediaStreams: const <Map<Object?, Object?>>[
              <String, Object?>{
                'Type': 'Subtitle',
                'Index': 2,
                'Language': 'fre',
                'Codec': 'srt',
                'IsExternal': true,
                'DeliveryMethod': 'External',
                'DeliveryUrl':
                    '/jellyfin/Videos/item-42/src-1/Subtitles/2/Stream.srt',
              },
            ],
          ),
          canonicalServerUrl: loopbackSubpathBaseUrl,
          itemId: itemId,
          accessToken: accessToken,
          forceTranscoding: true,
        );

        final JellyfinPlaybackSource source = info.sources.single;
        expect(source.resolvedPlayMethod, JellyfinPlaybackMethod.transcode);
        expect(
          source.resolvedStreamUrl,
          'http://127.0.0.1:54123/t/$bridgeToken/jellyfin/jellyfin/videos/item-42/master.m3u8'
          '?MediaSourceId=src-1&api_key=secret-token-123',
        );
        expect(
          source.directPlayUrl,
          'http://127.0.0.1:54123/t/$bridgeToken/jellyfin/jellyfin/Videos/item-42/stream'
          '?static=true&mediaSourceId=src-1&playSessionId=play-session-1'
          '&api_key=secret-token-123',
        );
        expect(
          source.subtitleTracks.single.externalDeliveryUrl,
          'http://127.0.0.1:54123/t/$bridgeToken/jellyfin/jellyfin/Videos/item-42/src-1/Subtitles/2/Stream.srt'
          '?api_key=secret-token-123',
        );
      },
    );
  });
}
