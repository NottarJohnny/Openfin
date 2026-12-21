import 'package:feature_player/feature_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('PlayerCastArtworkUrlBuilderTest', () {
    const String bridgeToken =
        'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';

    // Context: Player operates in WireGuard VPN mode with a verified 127.0.0.1 loopback capability-bridge base URL (including a reverse-proxy subpath).
    // Expected result: buildArtworkUrl produces a valid loopback Backdrop/0 URL preserving the token, slot, subpath, dimensions, and api_key.
    test(
      'buildArtworkUrl_verifiedLoopbackBridgeUrl_buildsLoopbackArtworkUrl',
      () {
        const MediaPlaybackIntent movieIntent = MediaPlaybackIntent(
          itemId: 'movie-42',
          title: 'Arrival',
          isSeries: false,
        );

        final String? artworkUrl = PlayerCastArtworkUrlBuilder.buildArtworkUrl(
          serverUrl: 'http://127.0.0.1:51234/t/$bridgeToken/jellyfin/media/',
          intent: movieIntent,
          accessToken: 'tok-99',
        );

        expect(
          artworkUrl,
          'http://127.0.0.1:51234/t/$bridgeToken/jellyfin/media/Items/movie-42/Images/Backdrop/0?maxWidth=1280&quality=88&api_key=tok-99',
        );
      },
    );

    // Context: Player operates in Web HTTPS mode for a TV series episode behind a reverse-proxy subpath.
    // Expected result: buildArtworkUrl produces the episode Primary image URL preserving the subpath.
    test('buildArtworkUrl_httpsSeriesEpisodeWithSubpath_buildsPrimaryUrl', () {
      const MediaPlaybackIntent episodeIntent = MediaPlaybackIntent(
        itemId: 'series-1',
        episodeId: 'ep-7',
        title: 'Andor',
        isSeries: true,
        seasonNumber: 1,
        episodeNumber: 7,
      );

      final String? artworkUrl = PlayerCastArtworkUrlBuilder.buildArtworkUrl(
        serverUrl: 'https://media.example.com:8920/jellyfin/',
        intent: episodeIntent,
        accessToken: 'tok-99',
      );

      expect(
        artworkUrl,
        'https://media.example.com:8920/jellyfin/Items/ep-7/Images/Primary?maxWidth=1280&quality=88&api_key=tok-99',
      );
    });

    // Context: An unverified raw cleartext HTTP server URL is passed to buildArtworkUrl.
    // Expected result: Returns null because raw cleartext endpoints are never valid wire URLs.
    test('buildArtworkUrl_unverifiedCleartextUrl_returnsNull', () {
      const MediaPlaybackIntent movieIntent = MediaPlaybackIntent(
        itemId: 'movie-42',
        title: 'Arrival',
        isSeries: false,
      );

      expect(
        PlayerCastArtworkUrlBuilder.buildArtworkUrl(
          serverUrl: 'http://10.8.0.10:8096',
          intent: movieIntent,
        ),
        isNull,
      );
    });
  });
}
