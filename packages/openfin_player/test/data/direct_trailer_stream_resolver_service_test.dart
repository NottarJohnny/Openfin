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
  });
}
