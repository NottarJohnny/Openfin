import 'package:dio/dio.dart';
import 'package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../support/stub_jellyfin_http_client_adapter.dart';

void main() {
  group('DioJellyfinRecommendationSeedServiceTest', () {
    const String serverUrl = 'https://jellyfin.example.com';
    const String userId = 'jf-user-42';
    const String deviceId = 'device-abc';
    const String accessToken = 'jf-valid-token';

    // Context: Jellyfin played query returns enough valid TMDB items (plus one missing TMDB ID and one duplicate).
    // Expected result: Filters invalid/duplicate entries, maps Movie/Series accurately, respects limit, and skips the favorites fallback query.
    test(
      'getRecommendationSeeds_playedFillsLimit_returnsSeedsWithoutFavoritesCall',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? jsonBody,
            ) async {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  'Items': <Object?>[
                    <String, Object?>{
                      'Id': 'jf-1',
                      'Name': 'Dune',
                      'Type': 'Movie',
                      'ProviderIds': <String, Object?>{'Tmdb': '438631'},
                      'UserData': <String, Object?>{'IsFavorite': true},
                    },
                    <String, Object?>{
                      'Id': 'jf-unmatched',
                      'Name': 'Home Video',
                      'Type': 'Movie',
                      'ProviderIds': <String, Object?>{},
                    },
                    <String, Object?>{
                      'Id': 'jf-dup',
                      'Name': 'Dune (4K)',
                      'Type': 'Movie',
                      'ProviderIds': <String, Object?>{'Tmdb': '438631'},
                    },
                    <String, Object?>{
                      'Id': 'jf-2',
                      'Name': 'Severance',
                      'Type': 'Series',
                      'ProviderIds': <String, Object?>{'Tmdb': '95396'},
                      'UserData': <String, Object?>{'IsFavorite': false},
                    },
                  ],
                },
              );
            });

        final DioJellyfinRecommendationSeedService service =
            DioJellyfinRecommendationSeedService(httpClientAdapter: adapter);

        final CollectionResult<JellyfinRecommendationSeed> result =
            await service.getRecommendationSeeds(
              const GetJellyfinRecommendationSeedsRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                limit: 2,
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(adapter.recordedRequests.length, 1);
        expect(
          adapter.recordedRequests.single.queryParameters['Filters'],
          'IsPlayed',
        );
        expect(
          adapter.recordedRequests.single.queryParameters['SortBy'],
          'DatePlayed',
        );
        expect(result.items.length, 2);
        expect(result.items[0].tmdbId, 438631);
        expect(result.items[0].mediaType, SeerrMediaType.movie);
        expect(result.items[0].isFavorite, isTrue);
        expect(result.items[1].tmdbId, 95396);
        expect(result.items[1].mediaType, SeerrMediaType.tv);
      },
    );

    // Context: Played query returns only 1 valid seed while limit is 3, so service falls back to IsFavorite query.
    // Expected result: Issues second query with Filters=IsFavorite, deduplicates overlapping TMDB IDs, and appends new favorite seeds.
    test(
      'getRecommendationSeeds_playedUnderLimit_fallsBackToFavoritesAndDeduplicates',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? jsonBody,
            ) async {
              final Object? filter = options.queryParameters['Filters'];
              if (filter == 'IsPlayed') {
                return StubJellyfinHttpClientAdapter.jsonResponse(
                  statusCode: 200,
                  body: <String, Object?>{
                    'Items': <Object?>[
                      <String, Object?>{
                        'Id': 'jf-1',
                        'Name': 'Arrival',
                        'Type': 'Movie',
                        'ProviderIds': <String, Object?>{'Tmdb': '329865'},
                      },
                    ],
                  },
                );
              }
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  'Items': <Object?>[
                    <String, Object?>{
                      'Id': 'jf-1',
                      'Name': 'Arrival',
                      'Type': 'Movie',
                      'ProviderIds': <String, Object?>{'Tmdb': '329865'},
                      'UserData': <String, Object?>{'IsFavorite': true},
                    },
                    <String, Object?>{
                      'Id': 'jf-3',
                      'Name': 'Dark',
                      'Type': 'Series',
                      'ProviderIds': <String, Object?>{'Tmdb': '70523'},
                      'UserData': <String, Object?>{'IsFavorite': true},
                    },
                  ],
                },
              );
            });

        final DioJellyfinRecommendationSeedService service =
            DioJellyfinRecommendationSeedService(httpClientAdapter: adapter);

        final CollectionResult<JellyfinRecommendationSeed> result =
            await service.getRecommendationSeeds(
              const GetJellyfinRecommendationSeedsRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                limit: 3,
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(adapter.recordedRequests.length, 2);
        expect(
          adapter.recordedRequests[0].queryParameters['Filters'],
          'IsPlayed',
        );
        expect(
          adapter.recordedRequests[1].queryParameters['Filters'],
          'IsFavorite',
        );
        expect(result.items.length, 2);
        expect(result.items[0].tmdbId, 329865);
        expect(result.items[1].tmdbId, 70523);
        expect(result.items[1].isFavorite, isTrue);
      },
    );

    // Context: Request uses a cleartext http:// URL.
    // Expected result: Rejects locally with validationError and insecureHttpUrlRejected without issuing HTTP requests.
    test(
      'getRecommendationSeeds_cleartextHttpUrl_returnsInsecureUrlValidationError',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? jsonBody,
            ) async {
              fail('Cleartext HTTP must be rejected before network I/O');
            });

        final DioJellyfinRecommendationSeedService service =
            DioJellyfinRecommendationSeedService(httpClientAdapter: adapter);

        final CollectionResult<JellyfinRecommendationSeed> result =
            await service.getRecommendationSeeds(
              const GetJellyfinRecommendationSeedsRequest(
                serverUrl: 'http://jellyfin.local',
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
              ),
            );

        expect(result.isFailure, isTrue);
        expect(result.status, ResultStatus.validationError);
        expect(result.error?.code, OpenfinErrorCodes.insecureHttpUrlRejected);
        expect(adapter.recordedRequests, isEmpty);
      },
    );

    // Context: Jellyfin transport times out during played seed fetch.
    // Expected result: Returns a failed CollectionResult with ResultStatus.offline.
    test('getRecommendationSeeds_timeout_returnsOfflineFailure', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((
            RequestOptions options,
            Map<String, Object?>? jsonBody,
          ) async {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionTimeout,
            );
          });

      final DioJellyfinRecommendationSeedService service =
          DioJellyfinRecommendationSeedService(httpClientAdapter: adapter);

      final CollectionResult<JellyfinRecommendationSeed> result = await service
          .getRecommendationSeeds(
            const GetJellyfinRecommendationSeedsRequest(
              serverUrl: serverUrl,
              userId: userId,
              deviceId: deviceId,
              accessToken: accessToken,
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.offline);
    });
  });
}
