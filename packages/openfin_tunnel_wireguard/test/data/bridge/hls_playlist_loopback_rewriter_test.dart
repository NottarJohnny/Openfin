import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';
import 'package:test/test.dart';

void main() {
  group('HlsPlaylistLoopbackRewriterTest', () {
    const String capabilityPrefix =
        '/t/0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef/jellyfin';
    final LoopbackOriginTarget allowedJellyfinOrigin =
        LoopbackOriginTarget.tryFromServerUrl(
          slot: VpnOriginSlot.jellyfin,
          serverOrOriginUrl: 'http://10.8.0.1:8096',
        )!;

    // Context: An HLS playlist contains root-relative /Videos/... paths, same-origin http://10.8.0.1:8096 URLs, and relative segment filenames.
    // Expected result: Root-relative and same-origin entries are prefixed with capabilityPathPrefix while relative segment filenames remain intact.
    test(
      'rewritePlaylist_rootRelativeAndSameOriginUrls_rewritesToCapabilityPrefix',
      () {
        const String rawPlaylist = '''
#EXTM3U
#EXT-X-VERSION:6
#EXT-X-STREAM-INF:BANDWIDTH=8000000
/Videos/item-1/hls1/main.m3u8?api_key=abc
#EXT-X-STREAM-INF:BANDWIDTH=4000000
http://10.8.0.1:8096/Videos/item-1/hls1/low.m3u8?api_key=abc
#EXTINF:6.000,
hls1/main/0.ts?api_key=abc
''';

        final String? rewritten = HlsPlaylistLoopbackRewriter.rewritePlaylist(
          rawPlaylist: rawPlaylist,
          capabilityPathPrefix: capabilityPrefix,
          allowedOrigin: allowedJellyfinOrigin,
        );

        expect(rewritten, isNotNull);
        expect(
          rewritten,
          contains(
            '$capabilityPrefix/Videos/item-1/hls1/main.m3u8?api_key=abc',
          ),
        );
        expect(
          rewritten,
          contains('$capabilityPrefix/Videos/item-1/hls1/low.m3u8?api_key=abc'),
        );
        expect(rewritten, contains('\nhls1/main/0.ts?api_key=abc\n'));
      },
    );

    // Context: An HLS media playlist embeds URI="..." attributes inside #EXT-X-KEY, #EXT-X-MAP, and #EXT-X-MEDIA tags.
    // Expected result: Every embedded root-relative and same-origin URI attribute is rewritten under capabilityPathPrefix.
    test('rewritePlaylist_extXKeyAndMapAttributes_rewritesEmbeddedUris', () {
      const String rawPlaylist = '''
#EXTM3U
#EXT-X-KEY:METHOD=AES-128,URI="/Videos/item-1/hls.key?api_key=abc"
#EXT-X-MAP:URI="http://10.8.0.1:8096/Videos/item-1/init.mp4"
#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="aac",NAME="English",URI="/Videos/item-1/audio.m3u8"
#EXTINF:4.000,
segment0.m4s
''';

      final String? rewritten = HlsPlaylistLoopbackRewriter.rewritePlaylist(
        rawPlaylist: rawPlaylist,
        capabilityPathPrefix: capabilityPrefix,
        allowedOrigin: allowedJellyfinOrigin,
      );

      expect(rewritten, isNotNull);
      expect(
        rewritten,
        contains('URI="$capabilityPrefix/Videos/item-1/hls.key?api_key=abc"'),
      );
      expect(
        rewritten,
        contains('URI="$capabilityPrefix/Videos/item-1/init.mp4"'),
      );
      expect(
        rewritten,
        contains('URI="$capabilityPrefix/Videos/item-1/audio.m3u8"'),
      );
    });

    // Context: Crafted HLS playlists attempt to reference a cross-origin LAN IP, external HTTPS host, or protocol-relative //host URI.
    // Expected result: rewritePlaylist aborts and returns null so the loopback bridge blocks the SSRF attempt with 403 Forbidden.
    test('rewritePlaylist_crossOriginAbsoluteUrl_blocksExternalTarget', () {
      const List<String> maliciousPlaylists = <String>[
        '#EXTM3U\n#EXTINF:4.0,\nhttp://192.168.1.99:8096/admin/secret.ts',
        '#EXTM3U\n#EXTINF:4.0,\nhttps://evil.example.com/track.ts',
        '#EXTM3U\n#EXTINF:4.0,\n//evil.example.com/track.ts',
        '#EXTM3U\n#EXT-X-KEY:METHOD=AES-128,URI="http://10.8.0.99:80/steal"\nseg0.ts',
      ];

      for (final String maliciousPlaylist in maliciousPlaylists) {
        expect(
          HlsPlaylistLoopbackRewriter.rewritePlaylist(
            rawPlaylist: maliciousPlaylist,
            capabilityPathPrefix: capabilityPrefix,
            allowedOrigin: allowedJellyfinOrigin,
          ),
          isNull,
          reason: maliciousPlaylist,
        );
      }
    });
  });
}
