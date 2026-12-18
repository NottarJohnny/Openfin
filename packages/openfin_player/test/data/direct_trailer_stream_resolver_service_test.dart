import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_player/openfin_player.dart';

void main() {
  group('DirectTrailerStreamResolverServiceTest', () {
    const DirectTrailerStreamResolverService resolver =
        DirectTrailerStreamResolverService();

    test(
      'resolveTrailerStream_jellyfinLocalHttps_passesThroughWithHeaders',
      () async {
        // Context: Jellyfin server-hosted LocalTrailer with valid HTTPS URL and
        // Authorization header.
        final MediaTrailerSource trailer = MediaTrailerSource(
          id: 'jf-local-1',
          origin: MediaTrailerOrigin.jellyfinLocal,
          kind: MediaTrailerKind.trailer,
          name: 'Local Trailer',
          directStreamUrl:
              'https://media.example.com/Videos/jf-local-1/stream?Static=true',
          httpHeaders: <String, String>{
            'Authorization': 'MediaBrowser Token="secret"',
          },
        );

        final ObjectResult<ResolvedTrailerStream> result = await resolver
            .resolveTrailerStream(
              ResolveTrailerStreamRequest(trailer: trailer),
            );

        // Expected result: Direct stream URL and headers pass through intact.
        expect(result.isSuccess, isTrue);
        expect(result.data?.origin, MediaTrailerOrigin.jellyfinLocal);
        expect(
          result.data?.videoStreamUrl,
          'https://media.example.com/Videos/jf-local-1/stream?Static=true',
        );
        expect(
          result.data?.httpHeaders['Authorization'],
          'MediaBrowser Token="secret"',
        );
      },
    );

    test(
      'resolveTrailerStream_youtubeValidKey_returnsOfficialEmbedAndWatchUrls',
      () async {
        // Context: Remote YouTube trailer from Seerr or Jellyfin RemoteTrailers.
        final MediaTrailerSource trailer = MediaTrailerSource(
          id: 'Way9Dexny3w',
          origin: MediaTrailerOrigin.youtube,
          kind: MediaTrailerKind.trailer,
          name: 'Official Trailer',
          youtubeVideoKey: 'Way9Dexny3w',
        );

        final ObjectResult<ResolvedTrailerStream> result = await resolver
            .resolveTrailerStream(
              ResolveTrailerStreamRequest(trailer: trailer),
            );

        // Expected result: Returns canonical HTTPS YouTube embed + watch URLs.
        expect(result.isSuccess, isTrue);
        expect(result.data?.origin, MediaTrailerOrigin.youtube);
        expect(
          result.data?.videoStreamUrl,
          'https://www.youtube.com/embed/Way9Dexny3w',
        );
        expect(
          result.data?.externalLaunchUrl,
          'https://www.youtube.com/watch?v=Way9Dexny3w',
        );
      },
    );

    test(
      'resolveTrailerStream_youtubeInvalidKey_returnsValidationFailure',
      () async {
        // Context: Malformed video key containing script injection characters.
        final MediaTrailerSource trailer = MediaTrailerSource(
          id: 'bad',
          origin: MediaTrailerOrigin.youtube,
          kind: MediaTrailerKind.trailer,
          name: 'Bad Trailer',
          youtubeVideoKey: "';alert(1);//",
        );

        final ObjectResult<ResolvedTrailerStream> result = await resolver
            .resolveTrailerStream(
              ResolveTrailerStreamRequest(trailer: trailer),
            );

        // Expected result: Rejected before reaching HTML builder.
        expect(result.isFailure, isTrue);
        expect(result.status, ResultStatus.validationError);
      },
    );

    // Context: A Jellyfin local trailer carries a verified 127.0.0.1 loopback capability-bridge stream URL vs an unverified raw HTTP URL.
    // Expected result: Accepts the verified loopback bridge trailer URL and rejects unverified loopback or LAN cleartext HTTP trailer URLs.
    test(
      'resolveTrailerStream_verifiedLoopbackBridgeLocalTrailer_returnsSuccess',
      () async {
        const String bridgeToken =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        const String verifiedLoopbackTrailerUrl =
            'http://127.0.0.1:53111/t/$bridgeToken/jellyfin/Videos/trailer-1/stream?Static=true';

        final ObjectResult<ResolvedTrailerStream> validResult = await resolver
            .resolveTrailerStream(
              ResolveTrailerStreamRequest(
                trailer: MediaTrailerSource(
                  id: 'trailer-1',
                  origin: MediaTrailerOrigin.jellyfinLocal,
                  kind: MediaTrailerKind.trailer,
                  name: 'VPN Local Trailer',
                  directStreamUrl: verifiedLoopbackTrailerUrl,
                ),
              ),
            );

        expect(validResult.isSuccess, isTrue);
        expect(validResult.data?.videoStreamUrl, verifiedLoopbackTrailerUrl);

        for (final String rejectedUrl in <String>[
          'http://127.0.0.1:53111/Videos/trailer-1/stream',
          'http://10.8.0.1:8096/Videos/trailer-1/stream',
        ]) {
          final ObjectResult<ResolvedTrailerStream> invalidResult =
              await resolver.resolveTrailerStream(
                ResolveTrailerStreamRequest(
                  trailer: MediaTrailerSource(
                    id: 'trailer-bad',
                    origin: MediaTrailerOrigin.jellyfinLocal,
                    kind: MediaTrailerKind.trailer,
                    name: 'Unverified HTTP Trailer',
                    directStreamUrl: rejectedUrl,
                  ),
                ),
              );
          expect(
            invalidResult.status,
            ResultStatus.validationError,
            reason: rejectedUrl,
          );
        }
      },
    );
  });
}
