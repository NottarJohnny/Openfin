import 'package:feature_player/feature_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('PlayerVpnCastRelayUrlRewriterTest', () {
    const String bridgeToken =
        'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
    const String relayToken =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
    const String loopbackPrefix =
        'http://127.0.0.1:50000/t/$bridgeToken/jellyfin';
    const String relayBaseUrl = 'http://192.168.1.42:54321/c/$relayToken';

    // Context: A Direct Play LoadCastMediaRequest uses verified loopback bridge URLs for video, external WebVTT subtitle, and backdrop artwork.
    // Expected result: extractAllowlist captures strictly those exact upstream paths and produces zero HLS directory prefixes.
    test(
      'extractAllowlist_directPlayWithSubtitlesAndArtwork_extractsExactPathsOnly',
      () {
        const LoadCastMediaRequest request = LoadCastMediaRequest(
          mediaUrl:
              '$loopbackPrefix/Videos/movie-1/stream.mp4?Static=true&api_key=secret',
          contentType: 'video/mp4',
          title: 'Dune',
          artworkUrl:
              '$loopbackPrefix/Items/movie-1/Images/Backdrop/0?maxWidth=1280&api_key=secret',
          subtitleTracks: <CastSubtitleTrackDescriptor>[
            CastSubtitleTrackDescriptor(
              trackId: 1,
              streamIndex: 3,
              url:
                  '$loopbackPrefix/Videos/movie-1/Subtitles/3/Stream.vtt?api_key=secret',
              title: 'French',
              languageCode: 'fre',
            ),
          ],
          activeSubtitleTrackId: 1,
        );

        final VpnCastRelayAllowlist allowlist =
            PlayerVpnCastRelayUrlRewriter.extractAllowlist(request);

        expect(
          allowlist.exactPaths,
          unorderedEquals(<String>[
            '/Videos/movie-1/stream.mp4',
            '/Videos/movie-1/Subtitles/3/Stream.vtt',
            '/Items/movie-1/Images/Backdrop/0',
          ]),
        );
        expect(allowlist.hlsDirectoryPrefixes, isEmpty);
      },
    );

    // Context: An HLS transcode LoadCastMediaRequest targets Jellyfin behind a reverse-proxy subpath (`/jellyfin/Videos/item-9/master.m3u8`).
    // Expected result: extractAllowlist includes the exact playlist path plus the strictly scoped directory prefix `/jellyfin/Videos/item-9/`.
    test(
      'extractAllowlist_hlsTranscodeWithReverseProxySubpath_extractsScopedDirectoryPrefix',
      () {
        const LoadCastMediaRequest request = LoadCastMediaRequest(
          mediaUrl:
              '$loopbackPrefix/jellyfin/Videos/item-9/master.m3u8?PlaySessionId=ps1&api_key=secret',
          contentType: PlayerCastLoadRequestBuilder.hlsContentType,
          title: 'Foundation S01E01',
        );

        final VpnCastRelayAllowlist allowlist =
            PlayerVpnCastRelayUrlRewriter.extractAllowlist(request);

        expect(allowlist.exactPaths, <String>[
          '/jellyfin/Videos/item-9/master.m3u8',
        ]);
        expect(allowlist.hlsDirectoryPrefixes, <String>[
          '/jellyfin/Videos/item-9/',
        ]);
      },
    );

    // Context: A LoadCastMediaRequest containing verified loopback bridge media, subtitle, artwork URLs with query strings, and non-null receiver subtitle metadata is rewritten onto an active LAN relay base URL.
    // Expected result: All URLs rewrite to `http://192.168.1.42:54321/c/<64-hex>/...` while preserving exact upstream paths, query strings, title/subtitle metadata, subtitle tracks, and activeSubtitleTrackId.
    test('rewriteLoadRequest_loopbackUrls_rewritesToLanRelayPreservingQuery', () {
      const LoadCastMediaRequest request = LoadCastMediaRequest(
        mediaUrl:
            '$loopbackPrefix/jellyfin/Videos/movie-1/master.m3u8?PlaySessionId=p1&api_key=tok',
        contentType: PlayerCastLoadRequestBuilder.hlsContentType,
        title: 'Dune',
        subtitle: 'S01E03 · Pilot',
        artworkUrl:
            '$loopbackPrefix/jellyfin/Items/movie-1/Images/Backdrop/0?maxWidth=1280&api_key=tok',
        startPosition: Duration(minutes: 5),
        subtitleTracks: <CastSubtitleTrackDescriptor>[
          CastSubtitleTrackDescriptor(
            trackId: 1,
            streamIndex: 4,
            url:
                '$loopbackPrefix/jellyfin/Videos/movie-1/Subtitles/4/Stream.vtt?api_key=tok',
            title: 'English',
            languageCode: 'eng',
          ),
        ],
        activeSubtitleTrackId: 1,
      );

      final LoadCastMediaRequest? rewritten =
          PlayerVpnCastRelayUrlRewriter.rewriteLoadRequest(
            request: request,
            relayBaseUrl: relayBaseUrl,
          );

      expect(rewritten, isNotNull);
      expect(
        rewritten!.mediaUrl,
        '$relayBaseUrl/jellyfin/Videos/movie-1/master.m3u8?PlaySessionId=p1&api_key=tok',
      );
      expect(rewritten.title, request.title);
      expect(rewritten.subtitle, request.subtitle);
      expect(
        rewritten.artworkUrl,
        '$relayBaseUrl/jellyfin/Items/movie-1/Images/Backdrop/0?maxWidth=1280&api_key=tok',
      );
      expect(rewritten.subtitleTracks, hasLength(1));
      expect(
        rewritten.subtitleTracks.first.url,
        '$relayBaseUrl/jellyfin/Videos/movie-1/Subtitles/4/Stream.vtt?api_key=tok',
      );
      expect(rewritten.activeSubtitleTrackId, 1);
      expect(rewritten.startPosition, const Duration(minutes: 5));
    });

    // Context: A LoadCastMediaRequest carries a non-loopback media URL (for example a direct HTTPS or raw private LAN URL).
    // Expected result: rewriteLoadRequest refuses rewriting and returns null.
    test('rewriteLoadRequest_nonLoopbackUrl_returnsNull', () {
      const LoadCastMediaRequest request = LoadCastMediaRequest(
        mediaUrl: 'https://media.example.com/Videos/movie-1/stream.mp4',
        contentType: 'video/mp4',
        title: 'Dune',
      );

      final LoadCastMediaRequest? rewritten =
          PlayerVpnCastRelayUrlRewriter.rewriteLoadRequest(
            request: request,
            relayBaseUrl: relayBaseUrl,
          );

      expect(rewritten, isNull);
    });
  });
}
