import 'package:dio/dio.dart';
import 'package:openfin_connector_seerr/openfin_connector_seerr.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../support/stub_seerr_http_client_adapter.dart';

void main() {
  group('DioSeerrCatalogueServiceTest', () {
    const String serverUrl = 'https://seerr.example.com';
    const String sessionCookie = 'connect.sid=s%3Avalid-session';

    // Context: discoverMedia requests page 1 of Movies and Seerr returns a paginated JSON payload.
    // Expected result: Returns a successful CollectionResult with mapped movie items, totalCount, page, and hasMore = true.
    test(
      'discoverMedia_moviesSuccess_returnsPaginatedCollectionResult',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: <String, Object?>{
              'page': 1,
              'totalPages': 3,
              'totalResults': 45,
              'results': <Object?>[
                <String, Object?>{
                  'id': 101,
                  'mediaType': 'movie',
                  'title': 'Inception',
                  'overview': 'Dreams within dreams.',
                  'posterPath': '/inception.jpg',
                  'voteAverage': 8.4,
                  'voteCount': 32000,
                  'releaseDate': '2010-07-16',
                  'genreIds': <int>[28, 878],
                  'originalLanguage': 'en',
                  'mediaInfo': <String, Object?>{'status': 5},
                },
              ],
            },
          );
        });

        final DioSeerrCatalogueService service = DioSeerrCatalogueService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<SeerrCatalogueItem> result = await service
            .discoverMedia(
              const DiscoverSeerrCatalogueRequest(
                serverUrl: serverUrl,
                sessionCredential: sessionCookie,
                mediaType: SeerrMediaType.movie,
                languageCode: 'fr',
              ),
            );

        expect(result.isSuccess, isTrue);
        final RequestOptions recorded = adapter.recordedRequests.single;
        expect(recorded.uri.path, '/api/v1/discover/movies');
        expect(recorded.headers['Cookie'], sessionCookie);
        expect(recorded.queryParameters['page'], 1);
        expect(recorded.queryParameters['language'], 'fr');
        expect(recorded.queryParameters['sortBy'], 'popularity.desc');
        expect(result.items.length, 1);
        expect(result.items.first.tmdbId, 101);
        expect(result.items.first.title, 'Inception');
        expect(
          result.items.first.availabilityStatus,
          SeerrMediaAvailabilityStatus.available,
        );
        expect(result.totalCount, 45);
        expect(result.page, 1);
        expect(result.hasMore, isTrue);
      },
    );

    // Context: Seerr responds with HTTP 401 Unauthorized when the stored session cookie has expired.
    // Expected result: Returns a failed CollectionResult with ResultStatus.unauthorized and seerrSessionExpired error code.
    test(
      'discoverMedia_unauthorized401_returnsSessionExpiredFailure',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 401,
            body: <String, Object?>{'message': 'Unauthorized'},
          );
        });

        final DioSeerrCatalogueService service = DioSeerrCatalogueService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<SeerrCatalogueItem> result = await service
            .discoverMedia(
              const DiscoverSeerrCatalogueRequest(
                serverUrl: serverUrl,
                sessionCredential: sessionCookie,
                mediaType: SeerrMediaType.movie,
                languageCode: 'en',
              ),
            );

        expect(result.isFailure, isTrue);
        expect(result.status, ResultStatus.unauthorized);
        expect(result.error?.code, OpenfinErrorCodes.seerrSessionExpired);
      },
    );

    // Context: HTTP transport raises a receiveTimeout DioException during discoverMedia.
    // Expected result: Returns a failed CollectionResult with ResultStatus.offline and seerrServerTimeout error code.
    test('discoverMedia_timeout_returnsOfflineFailure', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        );
      });

      final DioSeerrCatalogueService service = DioSeerrCatalogueService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<SeerrCatalogueItem> result = await service
          .discoverMedia(
            const DiscoverSeerrCatalogueRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              mediaType: SeerrMediaType.tv,
              languageCode: 'en',
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.offline);
      expect(result.error?.code, OpenfinErrorCodes.seerrServerTimeout);
    });

    // Context: getTrending fetches /api/v1/discover/trending returning a mix of movie, tv, and person entries.
    // Expected result: Returns both movie and tv items while dropping person entries cleanly.
    test('getTrending_success_returnsMixedItems', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        return StubSeerrHttpClientAdapter.jsonResponse(
          statusCode: 200,
          body: <String, Object?>{
            'page': 1,
            'totalPages': 1,
            'totalResults': 3,
            'results': <Object?>[
              <String, Object?>{
                'id': 1,
                'mediaType': 'movie',
                'title': 'Arrival',
                'releaseDate': '2016-11-11',
              },
              <String, Object?>{
                'id': 2,
                'mediaType': 'tv',
                'name': 'Severance',
                'firstAirDate': '2022-02-18',
              },
              <String, Object?>{
                'id': 3,
                'mediaType': 'person',
                'name': 'Denis Villeneuve',
              },
            ],
          },
        );
      });

      final DioSeerrCatalogueService service = DioSeerrCatalogueService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<SeerrCatalogueItem> result = await service
          .getTrending(
            const GetSeerrTrendingRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              languageCode: 'en',
            ),
          );

      expect(result.isSuccess, isTrue);
      final RequestOptions recorded = adapter.recordedRequests.single;
      expect(recorded.uri.path, '/api/v1/discover/trending');
      expect(recorded.queryParameters['page'], 1);
      expect(recorded.queryParameters['language'], 'en');
      expect(result.items.length, 2);
      expect(result.items[0].mediaType, SeerrMediaType.movie);
      expect(result.items[0].title, 'Arrival');
      expect(result.items[1].mediaType, SeerrMediaType.tv);
      expect(result.items[1].title, 'Severance');
      expect(result.hasMore, isFalse);
    });

    // Context: searchMedia is scoped to SeerrMediaType.movie while Seerr /api/v1/search returns movie, tv, and person results.
    // Expected result: Filters out tv and person entries, returning only matching movie items.
    test('searchMedia_scopedToMovies_filtersOutTvAndPerson', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        return StubSeerrHttpClientAdapter.jsonResponse(
          statusCode: 200,
          body: <String, Object?>{
            'page': 1,
            'totalPages': 1,
            'totalResults': 3,
            'results': <Object?>[
              <String, Object?>{
                'id': 438631,
                'mediaType': 'movie',
                'title': 'Dune',
                'releaseDate': '2021-09-15',
              },
              <String, Object?>{
                'id': 90228,
                'mediaType': 'tv',
                'name': 'Dune: Prophecy',
                'firstAirDate': '2024-11-17',
              },
              <String, Object?>{
                'id': 1190668,
                'mediaType': 'person',
                'name': 'Timothée Chalamet',
              },
            ],
          },
        );
      });

      final DioSeerrCatalogueService service = DioSeerrCatalogueService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<SeerrCatalogueItem> result = await service
          .searchMedia(
            const SearchSeerrCatalogueRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              query: '  dune  ',
              languageCode: 'en',
              mediaTypeFilter: SeerrMediaType.movie,
            ),
          );

      expect(result.isSuccess, isTrue);
      final RequestOptions recorded = adapter.recordedRequests.single;
      expect(recorded.uri.path, '/api/v1/search');
      expect(recorded.queryParameters['query'], 'dune');
      expect(recorded.queryParameters['language'], 'en');
      expect(result.items.length, 1);
      expect(result.items.first.tmdbId, 438631);
      expect(result.items.first.mediaType, SeerrMediaType.movie);
    });

    // Context: getGenres requests TV genres with French locale ('fr').
    // Expected result: Calls /api/v1/genres/tv with language=fr and returns the parsed SeerrGenre list.
    test('getGenres_forwardsLanguageCode_returnsGenreList', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        return StubSeerrHttpClientAdapter.jsonResponse(
          statusCode: 200,
          body: <Object?>[
            <String, Object?>{'id': 18, 'name': 'Drame'},
            <String, Object?>{'id': 10765, 'name': 'Science-Fiction'},
          ],
        );
      });

      final DioSeerrCatalogueService service = DioSeerrCatalogueService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<SeerrGenre> result = await service.getGenres(
        const GetSeerrGenresRequest(
          serverUrl: serverUrl,
          sessionCredential: sessionCookie,
          mediaType: SeerrMediaType.tv,
          languageCode: 'fr',
        ),
      );

      expect(result.isSuccess, isTrue);
      final RequestOptions recorded = adapter.recordedRequests.single;
      expect(recorded.uri.path, '/api/v1/genres/tv');
      expect(recorded.queryParameters['language'], 'fr');
      expect(recorded.headers['Cookie'], sessionCookie);
      expect(result.items.length, 2);
      expect(result.items[0].id, 18);
      expect(result.items[0].name, 'Drame');
      expect(result.items[1].id, 10765);
      expect(result.items[1].name, 'Science-Fiction');
    });
  });
}
