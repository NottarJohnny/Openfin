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
      expect(recorded.uri.query, 'query=dune&page=1&language=en');
      expect(recorded.queryParameters, isEmpty);
      expect(result.items.length, 1);
      expect(result.items.first.tmdbId, 438631);
      expect(result.items.first.mediaType, SeerrMediaType.movie);
    });

    // Context: searchMedia receives a multi-word query with leading, trailing, and mixed internal whitespace.
    // Expected result: Sends %20-encoded spaces on the wire without + or double-encoding, preserves the Cookie header, and returns mapped items.
    test(
      'searchMedia_multiWordQuery_encodesSpacesWithPercent20AndZeroDoubleEncoding',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: <String, Object?>{
              'page': 1,
              'totalPages': 1,
              'totalResults': 1,
              'results': <Object?>[
                <String, Object?>{
                  'id': 11,
                  'mediaType': 'movie',
                  'title': 'Star Wars',
                  'releaseDate': '1977-05-25',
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
                query: '  star   wars\t ',
                languageCode: 'en',
              ),
            );

        expect(result.isSuccess, isTrue);
        final RequestOptions recordedRequest = adapter.recordedRequests.single;
        expect(
          recordedRequest.uri.toString(),
          'https://seerr.example.com/api/v1/search?query=star%20wars&page=1&language=en',
        );
        expect(recordedRequest.uri.query, isNot(contains('+')));
        expect(recordedRequest.uri.query, isNot(contains('%2520')));
        expect(recordedRequest.queryParameters, isEmpty);
        expect(recordedRequest.headers['Cookie'], sessionCookie);
        expect(result.items.length, 1);
        expect(result.items.first.tmdbId, 11);
        expect(result.items.first.title, 'Star Wars');
      },
    );

    // Context: searchMedia is called with titles containing RFC 3986 reserved punctuation, percent signs, and UTF-8 accented characters.
    // Expected result: Emits exact RFC 3986 uppercase percent-encoded query values on the wire with zero reserved characters and no double-encoding.
    test(
      'searchMedia_rfc3986ReservedAndUnicodeChars_emitsZeroReservedCharsOnWire',
      () async {
        final RegExp rfc3986ReservedPattern = RegExp(r"[:/?#\[\]@!$&'()*+,;=]");
        final Map<String, String> queryExpectations = <String, String>{
          "ocean's eleven": 'ocean%27s%20eleven',
          'shazam!': 'shazam%21',
          'spider-man (2002)': 'spider-man%20%282002%29',
          'm*a*s*h': 'm%2Aa%2As%2Ah',
          '100% wolf': '100%25%20wolf',
          "le fabuleux destin d'amélie":
              'le%20fabuleux%20destin%20d%27am%C3%A9lie',
          'a+b&c=d/e:f?g#h': 'a%2Bb%26c%3Dd%2Fe%3Af%3Fg%23h',
        };

        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: <String, Object?>{
              'page': 1,
              'totalPages': 1,
              'totalResults': 0,
              'results': <Object?>[],
            },
          );
        });

        final DioSeerrCatalogueService service = DioSeerrCatalogueService(
          httpClientAdapter: adapter,
        );

        for (final MapEntry<String, String> queryCase
            in queryExpectations.entries) {
          final int previousRequestCount = adapter.recordedRequests.length;
          final CollectionResult<SeerrCatalogueItem> result = await service
              .searchMedia(
                SearchSeerrCatalogueRequest(
                  serverUrl: serverUrl,
                  sessionCredential: sessionCookie,
                  query: queryCase.key,
                  languageCode: 'en',
                ),
              );

          expect(result.isSuccess, isTrue);
          expect(adapter.recordedRequests.length, previousRequestCount + 1);
          final RequestOptions recordedRequest = adapter.recordedRequests.last;
          final String rawQuerySegment = recordedRequest.uri.query
              .split('&')
              .firstWhere((String segment) => segment.startsWith('query='));
          final String rawQueryValue = rawQuerySegment.substring(
            'query='.length,
          );

          expect(rawQueryValue, queryCase.value);
          expect(rfc3986ReservedPattern.hasMatch(rawQueryValue), isFalse);
          expect(rawQueryValue, isNot(contains('%2520')));
          expect(rawQueryValue, isNot(contains('%2525')));
          expect(rawQueryValue, isNot(contains('%2527')));
        }
      },
    );

    // Context: searchMedia receives a query containing only spaces, tabs, and newlines.
    // Expected result: Short-circuits with an empty successful CollectionResult and performs zero HTTP requests.
    test(
      'searchMedia_whitespaceOnlyQuery_shortCircuitsWithoutHttpCall',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          fail('No HTTP call should be issued for a whitespace-only query');
        });

        final DioSeerrCatalogueService service = DioSeerrCatalogueService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<SeerrCatalogueItem> result = await service
            .searchMedia(
              const SearchSeerrCatalogueRequest(
                serverUrl: serverUrl,
                sessionCredential: sessionCookie,
                query: '   \t\n ',
                languageCode: 'en',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(result.items, isEmpty);
        expect(result.totalCount, 0);
        expect(result.hasMore, isFalse);
        expect(adapter.recordedRequests, isEmpty);
      },
    );

    // Context: searchMedia requests page 2 of a multi-word query with a blank languageCode.
    // Expected result: Preserves page=2, omits the language parameter from the raw query string, and returns page 2 results.
    test(
      'searchMedia_pageTwoAndBlankLanguage_preservesPaginationAndOmitsLanguage',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: <String, Object?>{
              'page': 2,
              'totalPages': 3,
              'totalResults': 45,
              'results': <Object?>[
                <String, Object?>{
                  'id': 1891,
                  'mediaType': 'movie',
                  'title': 'The Empire Strikes Back',
                  'releaseDate': '1980-05-20',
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
                query: 'star wars',
                page: 2,
                languageCode: '   ',
              ),
            );

        expect(result.isSuccess, isTrue);
        final RequestOptions recordedRequest = adapter.recordedRequests.single;
        expect(recordedRequest.uri.query, 'query=star%20wars&page=2');
        expect(result.page, 2);
        expect(result.hasMore, isTrue);
        expect(result.items.single.tmdbId, 1891);
        expect(result.items.single.title, 'The Empire Strikes Back');
      },
    );

    // Context: searchMedia targets a Seerr instance hosted behind a reverse-proxy subpath on a custom HTTPS port.
    // Expected result: Preserves the /seerr subpath alongside the RFC 3986 encoded search query string.
    test(
      'searchMedia_reverseProxySubpath_preservesSubpathAndEncodedQuery',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: <String, Object?>{
              'page': 1,
              'totalPages': 1,
              'totalResults': 0,
              'results': <Object?>[],
            },
          );
        });

        final DioSeerrCatalogueService service = DioSeerrCatalogueService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<SeerrCatalogueItem> result = await service
            .searchMedia(
              const SearchSeerrCatalogueRequest(
                serverUrl: 'https://media.example.com:8443/seerr',
                sessionCredential: sessionCookie,
                query: 'star wars',
                languageCode: 'en',
              ),
            );

        expect(result.isSuccess, isTrue);
        final RequestOptions recordedRequest = adapter.recordedRequests.single;
        expect(
          recordedRequest.uri.toString(),
          'https://media.example.com:8443/seerr/api/v1/search?query=star%20wars&page=1&language=en',
        );
      },
    );

    // Context: Multi-word searchMedia calls encounter an insecure HTTP URL, an HTTP 401 unauthorized response, and an HTTP 500 server error.
    // Expected result: Returns validationError (with zero HTTP calls), unauthorized (seerrSessionExpired), and failure (seerrUnexpectedResponse) respectively.
    test(
      'searchMedia_invalidUrlOrUnauthorizedOrServerError_returnsMappedFailure',
      () async {
        final StubSeerrHttpClientAdapter invalidUrlAdapter =
            StubSeerrHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? jsonBody,
            ) async {
              fail('No HTTP call should be issued for an insecure HTTP URL');
            });
        final DioSeerrCatalogueService invalidUrlService =
            DioSeerrCatalogueService(httpClientAdapter: invalidUrlAdapter);

        final CollectionResult<SeerrCatalogueItem> invalidUrlResult =
            await invalidUrlService.searchMedia(
              const SearchSeerrCatalogueRequest(
                serverUrl: 'http://seerr.example.com',
                sessionCredential: sessionCookie,
                query: 'star wars',
                languageCode: 'en',
              ),
            );

        expect(invalidUrlResult.isFailure, isTrue);
        expect(invalidUrlResult.status, ResultStatus.validationError);
        expect(invalidUrlAdapter.recordedRequests, isEmpty);

        final StubSeerrHttpClientAdapter unauthorizedAdapter =
            StubSeerrHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? jsonBody,
            ) async {
              return StubSeerrHttpClientAdapter.jsonResponse(
                statusCode: 401,
                body: <String, Object?>{'message': 'Unauthorized'},
              );
            });
        final DioSeerrCatalogueService unauthorizedService =
            DioSeerrCatalogueService(httpClientAdapter: unauthorizedAdapter);

        final CollectionResult<SeerrCatalogueItem> unauthorizedResult =
            await unauthorizedService.searchMedia(
              const SearchSeerrCatalogueRequest(
                serverUrl: serverUrl,
                sessionCredential: sessionCookie,
                query: 'star wars',
                languageCode: 'en',
              ),
            );

        expect(unauthorizedResult.isFailure, isTrue);
        expect(unauthorizedResult.status, ResultStatus.unauthorized);
        expect(
          unauthorizedResult.error?.code,
          OpenfinErrorCodes.seerrSessionExpired,
        );

        final StubSeerrHttpClientAdapter serverErrorAdapter =
            StubSeerrHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? jsonBody,
            ) async {
              return StubSeerrHttpClientAdapter.jsonResponse(
                statusCode: 500,
                body: <String, Object?>{'message': 'Internal Server Error'},
              );
            });
        final DioSeerrCatalogueService serverErrorService =
            DioSeerrCatalogueService(httpClientAdapter: serverErrorAdapter);

        final CollectionResult<SeerrCatalogueItem> serverErrorResult =
            await serverErrorService.searchMedia(
              const SearchSeerrCatalogueRequest(
                serverUrl: serverUrl,
                sessionCredential: sessionCookie,
                query: 'star wars',
                languageCode: 'en',
              ),
            );

        expect(serverErrorResult.isFailure, isTrue);
        expect(serverErrorResult.status, ResultStatus.failure);
        expect(
          serverErrorResult.error?.code,
          OpenfinErrorCodes.seerrUnexpectedResponse,
        );
      },
    );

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

    // Context: getUpcomingMedia requests upcoming TV series with French locale.
    // Expected result: Calls /api/v1/discover/tv/upcoming with language=fr and maps paginated results.
    test('getUpcomingMedia_tvSuccess_returnsPaginatedUpcomingSeries', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        return StubSeerrHttpClientAdapter.jsonResponse(
          statusCode: 200,
          body: <String, Object?>{
            'page': 1,
            'totalPages': 2,
            'totalResults': 25,
            'results': <Object?>[
              <String, Object?>{
                'id': 5001,
                'name': 'Upcoming Odyssey',
                'firstAirDate': '2027-03-10',
                'posterPath': '/odyssey.jpg',
                'backdropPath': '/odyssey-bg.jpg',
              },
            ],
          },
        );
      });

      final DioSeerrCatalogueService service = DioSeerrCatalogueService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<SeerrCatalogueItem> result = await service
          .getUpcomingMedia(
            const GetSeerrUpcomingMediaRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              mediaType: SeerrMediaType.tv,
              languageCode: 'fr',
            ),
          );

      expect(result.isSuccess, isTrue);
      final RequestOptions recorded = adapter.recordedRequests.single;
      expect(recorded.uri.path, '/api/v1/discover/tv/upcoming');
      expect(recorded.queryParameters['page'], 1);
      expect(recorded.queryParameters['language'], 'fr');
      expect(result.items.length, 1);
      expect(result.items.first.mediaType, SeerrMediaType.tv);
      expect(result.items.first.title, 'Upcoming Odyssey');
      expect(result.hasMore, isTrue);
    });

    // Context: getRecommendations requests movie recommendations for TMDB ID 693134.
    // Expected result: Calls /api/v1/movie/693134/recommendations and returns mapped movie items.
    test('getRecommendations_movieSeed_returnsRecommendedCollection', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        return StubSeerrHttpClientAdapter.jsonResponse(
          statusCode: 200,
          body: <String, Object?>{
            'page': 1,
            'totalPages': 1,
            'totalResults': 1,
            'results': <Object?>[
              <String, Object?>{
                'id': 335984,
                'title': 'Blade Runner 2049',
                'releaseDate': '2017-10-04',
                'posterPath': '/br2049.jpg',
              },
            ],
          },
        );
      });

      final DioSeerrCatalogueService service = DioSeerrCatalogueService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<SeerrCatalogueItem> result = await service
          .getRecommendations(
            const GetSeerrRecommendationsRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              mediaType: SeerrMediaType.movie,
              tmdbId: 693134,
              languageCode: 'en',
            ),
          );

      expect(result.isSuccess, isTrue);
      final RequestOptions recorded = adapter.recordedRequests.single;
      expect(recorded.uri.path, '/api/v1/movie/693134/recommendations');
      expect(result.items.single.tmdbId, 335984);
      expect(result.items.single.mediaType, SeerrMediaType.movie);
    });

    // Context: getRecommendations is invoked with non-positive tmdbId (0).
    // Expected result: Fails immediately with ResultStatus.validationError and makes zero HTTP calls.
    test('getRecommendations_invalidTmdbId_returnsValidationError', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        fail('No network call should be made for invalid tmdbId');
      });

      final DioSeerrCatalogueService service = DioSeerrCatalogueService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<SeerrCatalogueItem> result = await service
          .getRecommendations(
            const GetSeerrRecommendationsRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              mediaType: SeerrMediaType.movie,
              tmdbId: 0,
              languageCode: 'en',
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.validationError);
      expect(adapter.recordedRequests, isEmpty);
    });

    // Context: getUserWatchlist returns one complete row, one minimal row needing hydration, and one deleted row (404 on hydration).
    // Expected result: Hydrates the minimal row via GET /api/v1/tv/{id}, keeps the complete row, and skips the 404 row gracefully.
    test('getUserWatchlist_minimalRows_hydratesMetadataAndSkips404', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        if (options.uri.path == '/api/v1/user/9/watchlist') {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: <String, Object?>{
              'page': 1,
              'totalPages': 1,
              'totalResults': 3,
              'results': <Object?>[
                <String, Object?>{
                  'tmdbId': 10,
                  'mediaType': 'movie',
                  'title': 'Complete Movie',
                  'posterPath': '/complete.jpg',
                  'backdropPath': '/complete-bg.jpg',
                  'mediaInfo': <String, Object?>{'status': 5},
                },
                <String, Object?>{
                  'tmdbId': 20,
                  'mediaType': 'tv',
                  'title': 'Minimal Series',
                },
                <String, Object?>{'tmdbId': 30, 'mediaType': 'movie'},
              ],
            },
          );
        }
        if (options.uri.path == '/api/v1/tv/20') {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: <String, Object?>{
              'id': 20,
              'name': 'Minimal Series Hydrated',
              'posterPath': '/minimal-tv.jpg',
              'backdropPath': '/minimal-tv-bg.jpg',
              'firstAirDate': '2024-01-15',
              'mediaInfo': <String, Object?>{'status': 3},
            },
          );
        }
        if (options.uri.path == '/api/v1/movie/30') {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 404,
            body: <String, Object?>{'message': 'Not found'},
          );
        }
        fail('Unexpected path: ${options.uri.path}');
      });

      final DioSeerrCatalogueService service = DioSeerrCatalogueService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<SeerrCatalogueItem> result = await service
          .getUserWatchlist(
            const GetSeerrUserWatchlistRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              userId: 9,
              languageCode: 'en',
            ),
          );

      expect(result.isSuccess, isTrue);
      expect(result.items.length, 2);
      expect(result.items[0].tmdbId, 10);
      expect(result.items[0].title, 'Complete Movie');
      expect(
        result.items[0].availabilityStatus,
        SeerrMediaAvailabilityStatus.available,
      );
      expect(result.items[1].tmdbId, 20);
      expect(result.items[1].title, 'Minimal Series Hydrated');
      expect(result.items[1].posterUrl, contains('/minimal-tv.jpg'));
      expect(
        result.items[1].availabilityStatus,
        SeerrMediaAvailabilityStatus.requested,
      );
    });

    // Context: getUserRequests returns duplicate season requests for the same TV series and a movie with unknown media.status but pending request.status.
    // Expected result: Calls user-scoped /api/v1/user/4/requests, deduplicates newest-first by (mediaType, tmdbId), hydrates metadata, and falls back to pending status.
    test(
      'getUserRequests_duplicateSeriesAndFallbackStatus_deduplicatesAndHydrates',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          if (options.uri.path == '/api/v1/user/4/requests') {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: <String, Object?>{
                'pageInfo': <String, Object?>{
                  'page': 1,
                  'pages': 1,
                  'results': 3,
                },
                'results': <Object?>[
                  <String, Object?>{
                    'id': 501,
                    'status': 2,
                    'type': 'tv',
                    'media': <String, Object?>{
                      'tmdbId': 1396,
                      'mediaType': 'tv',
                      'status': 4,
                    },
                  },
                  <String, Object?>{
                    'id': 500,
                    'status': 2,
                    'type': 'tv',
                    'media': <String, Object?>{
                      'tmdbId': 1396,
                      'mediaType': 'tv',
                      'status': 3,
                    },
                  },
                  <String, Object?>{
                    'id': 499,
                    'status': 1,
                    'type': 'movie',
                    'media': <String, Object?>{
                      'tmdbId': 603,
                      'mediaType': 'movie',
                      'status': 1,
                    },
                  },
                ],
              },
            );
          }
          if (options.uri.path == '/api/v1/tv/1396') {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: <String, Object?>{
                'id': 1396,
                'name': 'Breaking Bad',
                'posterPath': '/bb.jpg',
                'backdropPath': '/bb-bg.jpg',
                'mediaInfo': <String, Object?>{'status': 4},
              },
            );
          }
          if (options.uri.path == '/api/v1/movie/603') {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: <String, Object?>{
                'id': 603,
                'title': 'The Matrix',
                'posterPath': '/matrix.jpg',
              },
            );
          }
          fail('Unexpected path: ${options.uri.path}');
        });

        final DioSeerrCatalogueService service = DioSeerrCatalogueService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<SeerrCatalogueItem> result = await service
            .getUserRequests(
              const GetSeerrUserRequestsRequest(
                serverUrl: serverUrl,
                sessionCredential: sessionCookie,
                userId: 4,
                languageCode: 'en',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(
          adapter.recordedRequests.first.uri.path,
          '/api/v1/user/4/requests',
        );
        expect(adapter.recordedRequests.first.queryParameters['take'], 20);
        expect(adapter.recordedRequests.first.queryParameters['skip'], 0);
        expect(result.items.length, 2);
        expect(result.items[0].tmdbId, 1396);
        expect(result.items[0].title, 'Breaking Bad');
        expect(
          result.items[0].availabilityStatus,
          SeerrMediaAvailabilityStatus.partiallyAvailable,
        );
        expect(result.items[1].tmdbId, 603);
        expect(result.items[1].title, 'The Matrix');
        expect(
          result.items[1].availabilityStatus,
          SeerrMediaAvailabilityStatus.pending,
        );
      },
    );

    // Context: getUserRequests fetches page 1 and page 2 with pageSize 10 for userId 4.
    // Expected result: Sends strictly `take` and `skip` query parameters (`skip: 0` then `skip: 10`) and never includes an unsupported `sort` parameter.
    test('getUserRequests_omitsSortParam_sendsOnlyTakeAndSkip', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        if (options.uri.path == '/api/v1/user/4/requests') {
          final int skip = (options.queryParameters['skip'] as int?) ?? 0;
          final int currentPage = skip == 0 ? 1 : 2;
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: <String, Object?>{
              'pageInfo': <String, Object?>{
                'page': currentPage,
                'pages': 2,
                'results': 15,
              },
              'results': <Object?>[],
            },
          );
        }
        fail('Unexpected path: ${options.uri.path}');
      });

      final DioSeerrCatalogueService service = DioSeerrCatalogueService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<SeerrCatalogueItem> page1Result = await service
          .getUserRequests(
            const GetSeerrUserRequestsRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              userId: 4,
              pageSize: 10,
              languageCode: 'en',
            ),
          );
      final CollectionResult<SeerrCatalogueItem> page2Result = await service
          .getUserRequests(
            const GetSeerrUserRequestsRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              userId: 4,
              page: 2,
              pageSize: 10,
              languageCode: 'en',
            ),
          );

      expect(page1Result.isSuccess, isTrue);
      expect(page1Result.hasMore, isTrue);
      expect(page2Result.isSuccess, isTrue);
      expect(page2Result.hasMore, isFalse);
      expect(adapter.recordedRequests, hasLength(2));

      final RequestOptions page1Request = adapter.recordedRequests[0];
      expect(page1Request.uri.path, '/api/v1/user/4/requests');
      expect(page1Request.queryParameters.keys.toSet(), <String>{
        'take',
        'skip',
      });
      expect(page1Request.queryParameters.containsKey('sort'), isFalse);
      expect(page1Request.queryParameters['take'], 10);
      expect(page1Request.queryParameters['skip'], 0);

      final RequestOptions page2Request = adapter.recordedRequests[1];
      expect(page2Request.uri.path, '/api/v1/user/4/requests');
      expect(page2Request.queryParameters.keys.toSet(), <String>{
        'take',
        'skip',
      });
      expect(page2Request.queryParameters.containsKey('sort'), isFalse);
      expect(page2Request.queryParameters['take'], 10);
      expect(page2Request.queryParameters['skip'], 10);
    });

    // Context: getUserRequests returns 2 requests; TMDB detail hydration returns HTTP 404 or malformed JSON for the first item and HTTP 200 for the second.
    // Expected result: Returns CollectionResult.success containing the surviving hydrated item without failing the entire rail.
    test(
      'getUserRequests_singleItemHydrationFails_preservesRemainingItems',
      () async {
        // Case 1: First item hydration returns HTTP 404.
        final StubSeerrHttpClientAdapter notFoundAdapter =
            StubSeerrHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? jsonBody,
            ) async {
              if (options.uri.path == '/api/v1/user/4/requests') {
                return StubSeerrHttpClientAdapter.jsonResponse(
                  statusCode: 200,
                  body: <String, Object?>{
                    'pageInfo': <String, Object?>{
                      'page': 1,
                      'pages': 1,
                      'results': 2,
                    },
                    'results': <Object?>[
                      <String, Object?>{
                        'id': 701,
                        'status': 2,
                        'type': 'movie',
                        'media': <String, Object?>{
                          'tmdbId': 999999,
                          'mediaType': 'movie',
                          'status': 3,
                        },
                      },
                      <String, Object?>{
                        'id': 702,
                        'status': 2,
                        'type': 'movie',
                        'media': <String, Object?>{
                          'tmdbId': 603,
                          'mediaType': 'movie',
                          'status': 5,
                        },
                      },
                    ],
                  },
                );
              }
              if (options.uri.path == '/api/v1/movie/999999') {
                return StubSeerrHttpClientAdapter.jsonResponse(
                  statusCode: 404,
                  body: <String, Object?>{'message': 'Not Found'},
                );
              }
              if (options.uri.path == '/api/v1/movie/603') {
                return StubSeerrHttpClientAdapter.jsonResponse(
                  statusCode: 200,
                  body: <String, Object?>{
                    'id': 603,
                    'title': 'The Matrix',
                    'posterPath': '/matrix.jpg',
                    'mediaInfo': <String, Object?>{'status': 5},
                  },
                );
              }
              fail('Unexpected path: ${options.uri.path}');
            });

        final DioSeerrCatalogueService notFoundService =
            DioSeerrCatalogueService(httpClientAdapter: notFoundAdapter);
        final CollectionResult<SeerrCatalogueItem> notFoundResult =
            await notFoundService.getUserRequests(
              const GetSeerrUserRequestsRequest(
                serverUrl: serverUrl,
                sessionCredential: sessionCookie,
                userId: 4,
                languageCode: 'en',
              ),
            );

        expect(notFoundResult.isSuccess, isTrue);
        expect(notFoundResult.items, hasLength(1));
        expect(notFoundResult.items.single.tmdbId, 603);
        expect(notFoundResult.items.single.title, 'The Matrix');

        // Case 2: First item hydration returns malformed/unexpected-type JSON.
        final StubSeerrHttpClientAdapter malformedAdapter =
            StubSeerrHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? jsonBody,
            ) async {
              if (options.uri.path == '/api/v1/user/4/requests') {
                return StubSeerrHttpClientAdapter.jsonResponse(
                  statusCode: 200,
                  body: <String, Object?>{
                    'pageInfo': <String, Object?>{
                      'page': 1,
                      'pages': 1,
                      'results': 2,
                    },
                    'results': <Object?>[
                      <String, Object?>{
                        'id': 703,
                        'status': 2,
                        'type': 'movie',
                        'media': <String, Object?>{
                          'tmdbId': 888888,
                          'mediaType': 'movie',
                          'status': 3,
                        },
                      },
                      <String, Object?>{
                        'id': 704,
                        'status': 2,
                        'type': 'movie',
                        'media': <String, Object?>{
                          'tmdbId': 603,
                          'mediaType': 'movie',
                          'status': 5,
                        },
                      },
                    ],
                  },
                );
              }
              if (options.uri.path == '/api/v1/movie/888888') {
                return StubSeerrHttpClientAdapter.jsonResponse(
                  statusCode: 200,
                  body: <String, Object?>{
                    'id': 'invalid-non-numeric-id',
                    'title': <String>['not-a-string'],
                  },
                );
              }
              if (options.uri.path == '/api/v1/movie/603') {
                return StubSeerrHttpClientAdapter.jsonResponse(
                  statusCode: 200,
                  body: <String, Object?>{
                    'id': 603,
                    'title': 'The Matrix',
                    'posterPath': '/matrix.jpg',
                    'mediaInfo': <String, Object?>{'status': 5},
                  },
                );
              }
              fail('Unexpected path: ${options.uri.path}');
            });

        final DioSeerrCatalogueService malformedService =
            DioSeerrCatalogueService(httpClientAdapter: malformedAdapter);
        final CollectionResult<SeerrCatalogueItem> malformedResult =
            await malformedService.getUserRequests(
              const GetSeerrUserRequestsRequest(
                serverUrl: serverUrl,
                sessionCredential: sessionCookie,
                userId: 4,
                languageCode: 'en',
              ),
            );

        expect(malformedResult.isSuccess, isTrue);
        expect(malformedResult.items, hasLength(1));
        expect(malformedResult.items.single.tmdbId, 603);
        expect(malformedResult.items.single.title, 'The Matrix');
      },
    );

    // Context: addToWatchlist sends a valid movie payload to POST /api/v1/watchlist.
    // Expected result: Sends JSON {tmdbId, mediaType, title} with Cookie header and returns ActionResult.success.
    test('addToWatchlist_validRequest_postsPayloadAndSucceeds', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        return StubSeerrHttpClientAdapter.jsonResponse(
          statusCode: 201,
          body: <String, Object?>{'id': 1},
        );
      });

      final DioSeerrCatalogueService service = DioSeerrCatalogueService(
        httpClientAdapter: adapter,
      );

      final ActionResult result = await service.addToWatchlist(
        const AddSeerrWatchlistItemRequest(
          serverUrl: serverUrl,
          sessionCredential: sessionCookie,
          tmdbId: 693134,
          mediaType: SeerrMediaType.movie,
          title: 'Dune: Part Two',
        ),
      );

      expect(result.isSuccess, isTrue);
      expect(result.actionType, ResultActionType.create);
      expect(adapter.recordedRequests.single.method, 'POST');
      expect(adapter.recordedRequests.single.uri.path, '/api/v1/watchlist');
      expect(adapter.recordedJsonBodies.single, <String, Object?>{
        'tmdbId': 693134,
        'mediaType': 'movie',
        'title': 'Dune: Part Two',
      });
    });

    // Context: removeFromWatchlist sends DELETE /api/v1/watchlist/693134 and Seerr returns 204 No Content.
    // Expected result: Issues DELETE to the exact watchlist path and returns ActionResult.success.
    test('removeFromWatchlist_validRequest_deletesItemAndSucceeds', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        return ResponseBody.fromString('', 204);
      });

      final DioSeerrCatalogueService service = DioSeerrCatalogueService(
        httpClientAdapter: adapter,
      );

      final ActionResult result = await service.removeFromWatchlist(
        const RemoveSeerrWatchlistItemRequest(
          serverUrl: serverUrl,
          sessionCredential: sessionCookie,
          tmdbId: 693134,
          mediaType: SeerrMediaType.movie,
        ),
      );

      expect(result.isSuccess, isTrue);
      expect(result.actionType, ResultActionType.delete);
      expect(adapter.recordedRequests.single.method, 'DELETE');
      expect(
        adapter.recordedRequests.single.uri.path,
        '/api/v1/watchlist/693134',
      );
    });
  });
}
