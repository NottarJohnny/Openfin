import 'package:feature_player/feature_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('PlayerLaunchBackdropUrlBuilderTest', () {
    const String proxyServerUrl = 'https://media.example.com:8920/jellyfin';
    const String accessToken = 'secret-token-42';

    // Context: A movie playback intent already carries a valid HTTPS warm-cache
    // backdropUrl from Media Detail along with a valid Jellyfin server URL.
    // Expected result: Prioritizes the warm-cache URL first, followed by
    // Backdrop/0 and Thumb, deduplicating when warm-cache matches Backdrop/0.
    test(
      'buildBackdropCandidateUrls_movieWithValidWarmCacheUrl_prioritizesAndDeduplicates',
      () {
        const String customWarmCacheUrl =
            'https://media.example.com:8920/jellyfin/Items/movie-1/Images/Backdrop/0?maxWidth=1920&quality=90&api_key=secret-token-42';
        const MediaPlaybackIntent movieIntent = MediaPlaybackIntent(
          itemId: 'movie-1',
          title: 'Dune',
          isSeries: false,
          backdropUrl: customWarmCacheUrl,
        );

        final List<String> candidates =
            PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
              serverUrl: proxyServerUrl,
              intent: movieIntent,
              accessToken: accessToken,
            );

        expect(candidates, <String>[
          customWarmCacheUrl,
          'https://media.example.com:8920/jellyfin/Items/movie-1/Images/Backdrop/0?maxWidth=1280&quality=85&api_key=secret-token-42',
          'https://media.example.com:8920/jellyfin/Items/movie-1/Images/Thumb?maxWidth=1280&quality=85&api_key=secret-token-42',
        ]);

        // Duplicate warm-cache URL matching the generated Backdrop/0 URL is
        // emitted only once.
        const String matchingBackdropUrl =
            'https://media.example.com:8920/jellyfin/Items/movie-1/Images/Backdrop/0?maxWidth=1280&quality=85&api_key=secret-token-42';
        const MediaPlaybackIntent deduplicatedIntent = MediaPlaybackIntent(
          itemId: 'movie-1',
          title: 'Dune',
          isSeries: false,
          backdropUrl: matchingBackdropUrl,
        );

        final List<String> deduplicated =
            PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
              serverUrl: proxyServerUrl,
              intent: deduplicatedIntent,
              accessToken: accessToken,
            );

        expect(deduplicated, <String>[
          matchingBackdropUrl,
          'https://media.example.com:8920/jellyfin/Items/movie-1/Images/Thumb?maxWidth=1280&quality=85&api_key=secret-token-42',
        ]);
      },
    );

    // Context: A movie playback intent has no pre-resolved backdropUrl on a
    // reverse-proxy HTTPS Jellyfin server with an api_key token.
    // Expected result: Returns Backdrop/0 then Thumb preserving subpath,
    // maxWidth=1280, quality=85, and api_key query parameter.
    test(
      'buildBackdropCandidateUrls_movieWithoutBackdropUrl_preservesSubpathAndAuth',
      () {
        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-42',
          title: 'Arrival',
          isSeries: false,
        );

        final List<String> candidates =
            PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
              serverUrl: '$proxyServerUrl/',
              intent: intent,
              accessToken: accessToken,
            );

        expect(candidates, <String>[
          'https://media.example.com:8920/jellyfin/Items/movie-42/Images/Backdrop/0?maxWidth=1280&quality=85&api_key=secret-token-42',
          'https://media.example.com:8920/jellyfin/Items/movie-42/Images/Thumb?maxWidth=1280&quality=85&api_key=secret-token-42',
        ]);
      },
    );

    // Context: A TV episode playback intent includes both parent series itemId
    // and a valid episodeId.
    // Expected result: Returns Series Backdrop/0, Series Thumb, then Episode
    // Primary still in spoiler-free priority order.
    test(
      'buildBackdropCandidateUrls_tvEpisodeWithEpisodeId_returnsSeriesThenEpisodePrimary',
      () {
        const MediaPlaybackIntent episodeIntent = MediaPlaybackIntent(
          itemId: 'series-7',
          episodeId: 'ep-101',
          title: 'Severance',
          isSeries: true,
          seasonNumber: 1,
          episodeNumber: 1,
        );

        final List<String> candidates =
            PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
              serverUrl: proxyServerUrl,
              intent: episodeIntent,
              accessToken: accessToken,
            );

        expect(candidates, <String>[
          'https://media.example.com:8920/jellyfin/Items/series-7/Images/Backdrop/0?maxWidth=1280&quality=85&api_key=secret-token-42',
          'https://media.example.com:8920/jellyfin/Items/series-7/Images/Thumb?maxWidth=1280&quality=85&api_key=secret-token-42',
          'https://media.example.com:8920/jellyfin/Items/ep-101/Images/Primary?maxWidth=1280&quality=85&api_key=secret-token-42',
        ]);
      },
    );

    // Context: A TV episode playback intent omits episodeId.
    // Expected result: Returns only parent Series Backdrop/0 and Series Thumb
    // without appending an Episode Primary candidate.
    test(
      'buildBackdropCandidateUrls_tvEpisodeWithoutEpisodeId_omitsEpisodePrimary',
      () {
        const MediaPlaybackIntent seriesIntent = MediaPlaybackIntent(
          itemId: 'series-7',
          title: 'Severance',
          isSeries: true,
        );

        final List<String> candidates =
            PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
              serverUrl: proxyServerUrl,
              intent: seriesIntent,
              accessToken: accessToken,
            );

        expect(candidates, <String>[
          'https://media.example.com:8920/jellyfin/Items/series-7/Images/Backdrop/0?maxWidth=1280&quality=85&api_key=secret-token-42',
          'https://media.example.com:8920/jellyfin/Items/series-7/Images/Thumb?maxWidth=1280&quality=85&api_key=secret-token-42',
        ]);
      },
    );

    // Context: The Jellyfin server URL is cleartext http://, empty, or null.
    // Expected result: Returns an empty candidate list without building any
    // insecure or malformed URLs.
    test(
      'buildBackdropCandidateUrls_cleartextOrUnconfiguredServer_returnsEmptyList',
      () {
        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-1',
          title: 'Interstellar',
          isSeries: false,
        );

        expect(
          PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
            serverUrl: 'http://media.example.com/jellyfin',
            intent: intent,
            accessToken: accessToken,
          ),
          isEmpty,
        );
        expect(
          PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
            serverUrl: '',
            intent: intent,
            accessToken: accessToken,
          ),
          isEmpty,
        );
        expect(
          PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
            serverUrl: null,
            intent: intent,
            accessToken: accessToken,
          ),
          isEmpty,
        );
      },
    );

    // Context: The playback intent contains empty or path-traversal itemId or
    // episodeId segments containing '/' or '\'.
    // Expected result: Rejects malformed IDs, returning empty for invalid
    // itemId and skipping invalid episodeId while keeping valid series art.
    test(
      'buildBackdropCandidateUrls_malformedItemOrEpisodeIds_rejectsInvalidSegments',
      () {
        const MediaPlaybackIntent emptyItemId = MediaPlaybackIntent(
          itemId: '   ',
          title: 'Invalid',
          isSeries: false,
        );
        const MediaPlaybackIntent slashItemId = MediaPlaybackIntent(
          itemId: '../evil/id',
          title: 'Invalid',
          isSeries: false,
        );
        const MediaPlaybackIntent backslashItemId = MediaPlaybackIntent(
          itemId: r'evil\id',
          title: 'Invalid',
          isSeries: false,
        );

        expect(
          PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
            serverUrl: proxyServerUrl,
            intent: emptyItemId,
            accessToken: accessToken,
          ),
          isEmpty,
        );
        expect(
          PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
            serverUrl: proxyServerUrl,
            intent: slashItemId,
            accessToken: accessToken,
          ),
          isEmpty,
        );
        expect(
          PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
            serverUrl: proxyServerUrl,
            intent: backslashItemId,
            accessToken: accessToken,
          ),
          isEmpty,
        );

        const MediaPlaybackIntent invalidEpisodeIdIntent = MediaPlaybackIntent(
          itemId: 'series-9',
          episodeId: 'ep/bad\\segment',
          title: 'Series',
          isSeries: true,
        );

        final List<String> candidates =
            PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
              serverUrl: proxyServerUrl,
              intent: invalidEpisodeIdIntent,
              accessToken: accessToken,
            );

        expect(candidates, <String>[
          'https://media.example.com:8920/jellyfin/Items/series-9/Images/Backdrop/0?maxWidth=1280&quality=85&api_key=secret-token-42',
          'https://media.example.com:8920/jellyfin/Items/series-9/Images/Thumb?maxWidth=1280&quality=85&api_key=secret-token-42',
        ]);
      },
    );

    // Context: intent.backdropUrl uses cleartext http:// instead of https://.
    // Expected result: Rejects the insecure warm-cache URL while still
    // generating HTTPS fallback candidates from the configured server URL.
    test(
      'buildBackdropCandidateUrls_cleartextWarmCacheUrl_rejectsInsecureWarmCache',
      () {
        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-secure',
          title: 'Secure Movie',
          isSeries: false,
          backdropUrl:
              'http://insecure.example.com/Items/movie-secure/Backdrop',
        );

        final List<String> candidates =
            PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
              serverUrl: proxyServerUrl,
              intent: intent,
              accessToken: accessToken,
            );

        expect(candidates, hasLength(2));
        expect(
          candidates.every((String url) => url.startsWith('https://')),
          isTrue,
        );
        expect(
          candidates.first,
          'https://media.example.com:8920/jellyfin/Items/movie-secure/Images/Backdrop/0?maxWidth=1280&quality=85&api_key=secret-token-42',
        );
      },
    );
  });
}
