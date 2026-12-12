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
