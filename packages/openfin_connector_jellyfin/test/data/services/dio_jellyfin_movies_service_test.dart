import 'package:dio/dio.dart';
import 'package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../support/stub_jellyfin_http_client_adapter.dart';

void main() {
  group('DioJellyfinMoviesServiceTest', () {
    const String sampleServerUrl = 'https://media.example.com:8920/jellyfin';
    const String sampleUserId = 'user-42';
    const String sampleDeviceId = 'device-uuid-001';
    const String sampleAccessToken = 'jf-access-token-xyz';

    // Context: Jellyfin GET Users/{userId}/Views returns mixed collection types (movies, tvshows, music, boxsets).
    // Expected result: Filters strictly to CollectionType == 'movies' and preserves reverse-proxy subpath and auth header.
    test('getMovieLibraries_filtersOnlyMovieCollectionViews', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
            return StubJellyfinHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: <String, Object?>{
                'TotalRecordCount': 4,
                'Items': <Map<String, Object?>>[
                  <String, Object?>{
                    'Id': 'lib-movies-1',
                    'Name': '4K Movies',
                    'CollectionType': 'movies',
                  },
                  <String, Object?>{
                    'Id': 'lib-tv-1',
                    'Name': 'TV Shows',
                    'CollectionType': 'tvshows',
                  },
                  <String, Object?>{
                    'Id': 'lib-movies-2',
                    'Name': 'Anime Movies',
                    'CollectionType': 'Movies',
                  },
                  <String, Object?>{
                    'Id': 'lib-music-1',
                    'Name': 'Music',
                    'CollectionType': 'music',
                  },
                ],
              },
            );
          });
      final DioJellyfinMoviesService service = DioJellyfinMoviesService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<JellyfinMovieLibrary> result = await service
          .getMovieLibraries(
            const GetJellyfinMovieLibrariesRequest(
              serverUrl: sampleServerUrl,
              userId: sampleUserId,
              deviceId: sampleDeviceId,
              accessToken: sampleAccessToken,
            ),
          );

      expect(result.isSuccess, isTrue);
      expect(result.items.length, 2);
      expect(result.items[0].id, 'lib-movies-1');
      expect(result.items[0].name, '4K Movies');
      expect(result.items[1].id, 'lib-movies-2');
      expect(result.items[1].name, 'Anime Movies');
      expect(adapter.recordedRequests.length, 1);
      expect(
        adapter.recordedRequests.single.uri.toString(),
        '$sampleServerUrl/Users/$sampleUserId/Views',
      );
      expect(
        adapter.recordedRequests.single.headers['Authorization'],
        contains('Token="$sampleAccessToken"'),
      );
    });

    // Context: Fetching movie genres scoped to a specific Jellyfin movie libraryId.
    // Expected result: Sends GET Genres with UserId, IncludeItemTypes=Movie, Recursive=true, and ParentId, then maps genres cleanly.
    test(
      'getMovieGenres_scopedToLibrary_passesParentIdAndMapsGenres',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  'TotalRecordCount': 2,
                  'Items': <Map<String, Object?>>[
                    <String, Object?>{'Id': 'g-1', 'Name': 'Action'},
                    <String, Object?>{'Id': 'g-2', 'Name': 'Sci-Fi'},
                  ],
                },
              );
            });
        final DioJellyfinMoviesService service = DioJellyfinMoviesService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<JellyfinMovieGenre> result = await service
            .getMovieGenres(
              const GetJellyfinMovieGenresRequest(
                serverUrl: sampleServerUrl,
                userId: sampleUserId,
                deviceId: sampleDeviceId,
                accessToken: sampleAccessToken,
                libraryId: 'lib-movies-1',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(result.items.length, 2);
        expect(result.items[0].id, 'g-1');
        expect(result.items[0].name, 'Action');
        expect(result.items[1].id, 'g-2');
        expect(result.items[1].name, 'Sci-Fi');

        final Uri requestedUri = adapter.recordedRequests.single.uri;
        expect(requestedUri.path, '/jellyfin/Genres');
        expect(requestedUri.queryParameters['UserId'], sampleUserId);
        expect(requestedUri.queryParameters['IncludeItemTypes'], 'Movie');
        expect(requestedUri.queryParameters['Recursive'], 'true');
        expect(requestedUri.queryParameters['ParentId'], 'lib-movies-1');
      },
    );

    // Context: Request combines libraryId, searchQuery, sort order, genreId, release year range, min community rating, watched filter, favoritesOnly, and page 2 pagination.
    // Expected result: Sends all combined Jellyfin query parameters natively (including MinPremiereDate, MaxPremiereDate, and MinCommunityRating) and computes StartIndex, totalCount, and hasMore accurately.
    test(
      'getMovies_combinedSearchAndFilters_sendsExpectedQueryAndMapsPagination',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  'TotalRecordCount': 25,
                  'StartIndex': 10,
                  'Items': <Map<String, Object?>>[
                    <String, Object?>{
                      'Id': 'm-11',
                      'Name': 'Dune: Part Two',
                      'ProductionYear': 2024,
                      'RunTimeTicks': 99600000000,
                      'CommunityRating': 8.4,
                      'Overview': 'Paul Atreides unites with the Fremen.',
                      'Genres': <String>['Sci-Fi', 'Adventure'],
                      'ImageTags': <String, Object?>{'Primary': 'img-tag-11'},
                      'UserData': <String, Object?>{
                        'Played': false,
                        'IsFavorite': true,
                      },
                    },
                  ],
                },
              );
            });
        final DioJellyfinMoviesService service = DioJellyfinMoviesService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<JellyfinMovieItem> result = await service
            .getMovies(
              const GetJellyfinMoviesRequest(
                serverUrl: sampleServerUrl,
                userId: sampleUserId,
                deviceId: sampleDeviceId,
                accessToken: sampleAccessToken,
                libraryId: 'lib-movies-1',
                searchQuery: 'Dune',
                filters: JellyfinMovieFilterCriteria(
                  sortField: JellyfinMovieSortField.communityRating,
                  sortOrder: SortOrder.descending,
                  genreId: 'genre-scifi',
                  releaseYearFrom: 2010,
                  releaseYearTo: 2024,
                  minCommunityRating: 7.5,
                  watchedFilter: JellyfinWatchedFilter.unwatched,
                  favoritesOnly: true,
                ),
                page: 2,
                pageSize: 10,
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(result.page, 2);
        expect(result.pageSize, 10);
        expect(result.totalCount, 25);
        expect(result.hasMore, isTrue);
        expect(result.items.length, 1);

        final JellyfinMovieItem movie = result.items.single;
        expect(movie.id, 'm-11');
        expect(movie.title, 'Dune: Part Two');
        expect(movie.releaseYear, 2024);
        expect(movie.runtimeMinutes, 166);
        expect(movie.communityRating, 8.4);
        expect(movie.genres, <String>['Sci-Fi', 'Adventure']);
        expect(movie.isFavorite, isTrue);
        expect(
          movie.posterUrl,
          '$sampleServerUrl/Items/m-11/Images/Primary'
          '?maxWidth=400&quality=90&tag=img-tag-11',
        );

        final Uri requestedUri = adapter.recordedRequests.single.uri;
        expect(requestedUri.path, '/jellyfin/Users/$sampleUserId/Items');
        expect(requestedUri.queryParameters['IncludeItemTypes'], 'Movie');
        expect(requestedUri.queryParameters['Recursive'], 'true');
        expect(requestedUri.queryParameters['ParentId'], 'lib-movies-1');
        expect(requestedUri.queryParameters['SearchTerm'], 'Dune');
        expect(
          requestedUri.queryParameters['SortBy'],
          'CommunityRating,SortName',
        );
        expect(requestedUri.queryParameters['SortOrder'], 'Descending');
        expect(requestedUri.queryParameters['GenreIds'], 'genre-scifi');
        expect(requestedUri.queryParameters['MinPremiereDate'], '2010-01-01');
        expect(requestedUri.queryParameters['MaxPremiereDate'], '2024-12-31');
        expect(requestedUri.queryParameters['MinCommunityRating'], '7.5');
        expect(
          requestedUri.queryParameters['Filters'],
          'IsUnplayed,IsFavorite',
        );
        expect(requestedUri.queryParameters['StartIndex'], '10');
        expect(requestedUri.queryParameters['Limit'], '10');
      },
    );

    // Context: Jellyfin returns movies with partial PlayedPercentage, PlaybackPositionTicks fallback, and Played: true.
    // Expected result: Maps strict (0, 1) resume fractions for in-progress movies and suppresses playbackProgressFraction for played items.
    test(
      'getMovies_partialProgressAndPlayedItems_mapsWatchMetadataAccurately',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  'TotalRecordCount': 3,
                  'Items': <Map<String, Object?>>[
                    <String, Object?>{
                      'Id': 'm-partial-pct',
                      'Name': 'Arrival',
                      'RunTimeTicks': 69600000000,
                      'UserData': <String, Object?>{
                        'Played': false,
                        'IsFavorite': false,
                        'PlayedPercentage': 45.0,
                      },
                    },
                    <String, Object?>{
                      'Id': 'm-partial-ticks',
                      'Name': 'Interstellar',
                      'RunTimeTicks': 100000000000,
                      'UserData': <String, Object?>{
                        'Played': false,
                        'IsFavorite': false,
                        'PlaybackPositionTicks': 25000000000,
                      },
                    },
                    <String, Object?>{
                      'Id': 'm-played',
                      'Name': 'Inception',
                      'RunTimeTicks': 88800000000,
                      'UserData': <String, Object?>{
                        'Played': true,
                        'IsFavorite': true,
                        'PlayedPercentage': 95.0,
                      },
                    },
                  ],
                },
              );
            });
        final DioJellyfinMoviesService service = DioJellyfinMoviesService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<JellyfinMovieItem> result = await service
            .getMovies(
              const GetJellyfinMoviesRequest(
                serverUrl: sampleServerUrl,
                userId: sampleUserId,
                deviceId: sampleDeviceId,
                accessToken: sampleAccessToken,
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(result.items.length, 3);

        final JellyfinMovieItem partialPct = result.items[0];
        expect(partialPct.isPlayed, isFalse);
        expect(partialPct.hasResumeProgress, isTrue);
        expect(partialPct.playbackProgressFraction, closeTo(0.45, 0.0001));

        final JellyfinMovieItem partialTicks = result.items[1];
        expect(partialTicks.isPlayed, isFalse);
        expect(partialTicks.hasResumeProgress, isTrue);
        expect(partialTicks.playbackProgressFraction, closeTo(0.25, 0.0001));

        final JellyfinMovieItem played = result.items[2];
        expect(played.isPlayed, isTrue);
        expect(played.hasResumeProgress, isFalse);
        expect(played.playbackProgressFraction, isNull);
      },
    );

    // Context: Jellyfin responds with HTTP 401 Unauthorized for an expired session token.
    // Expected result: Returns ResultStatus.unauthorized with OpenfinErrorCodes.jellyfinSessionExpired.
    test('getMovies_unauthorized401_returnsSessionExpiredResult', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
            return StubJellyfinHttpClientAdapter.emptyResponse(statusCode: 401);
          });
      final DioJellyfinMoviesService service = DioJellyfinMoviesService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<JellyfinMovieItem> result = await service
          .getMovies(
            const GetJellyfinMoviesRequest(
              serverUrl: sampleServerUrl,
              userId: sampleUserId,
              deviceId: sampleDeviceId,
              accessToken: sampleAccessToken,
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.unauthorized);
      expect(result.error?.code, OpenfinErrorCodes.jellyfinSessionExpired);
    });

    // Context: Jellyfin responds with HTTP 403 Forbidden for a restricted or disabled user account.
    // Expected result: Returns ResultStatus.unauthorized with OpenfinErrorCodes.jellyfinInsufficientPermissions.
    test(
      'getMovies_forbidden403_returnsInsufficientPermissionsResult',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              return StubJellyfinHttpClientAdapter.emptyResponse(
                statusCode: 403,
              );
            });
        final DioJellyfinMoviesService service = DioJellyfinMoviesService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<JellyfinMovieItem> result = await service
            .getMovies(
              const GetJellyfinMoviesRequest(
                serverUrl: sampleServerUrl,
                userId: sampleUserId,
                deviceId: sampleDeviceId,
                accessToken: sampleAccessToken,
              ),
            );

        expect(result.isFailure, isTrue);
        expect(result.status, ResultStatus.unauthorized);
        expect(
          result.error?.code,
          OpenfinErrorCodes.jellyfinInsufficientPermissions,
        );
      },
    );

    // Context: Jellyfin request fails due to a connection timeout or unreachable server error.
    // Expected result: Maps transport failures to ResultStatus.offline with typed timeout/unreachable error codes.
    test('getMovies_timeoutOrConnectionError_returnsOfflineResult', () async {
      final StubJellyfinHttpClientAdapter timeoutAdapter =
          StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.receiveTimeout,
            );
          });
      final DioJellyfinMoviesService timeoutService = DioJellyfinMoviesService(
        httpClientAdapter: timeoutAdapter,
      );

      final CollectionResult<JellyfinMovieItem> timeoutResult =
          await timeoutService.getMovies(
            const GetJellyfinMoviesRequest(
              serverUrl: sampleServerUrl,
              userId: sampleUserId,
              deviceId: sampleDeviceId,
              accessToken: sampleAccessToken,
            ),
          );

      expect(timeoutResult.isFailure, isTrue);
      expect(timeoutResult.status, ResultStatus.offline);
      expect(
        timeoutResult.error?.code,
        OpenfinErrorCodes.jellyfinServerTimeout,
      );

      final StubJellyfinHttpClientAdapter offlineAdapter =
          StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            );
          });
      final DioJellyfinMoviesService offlineService = DioJellyfinMoviesService(
        httpClientAdapter: offlineAdapter,
      );

      final CollectionResult<JellyfinMovieItem> offlineResult =
          await offlineService.getMovies(
            const GetJellyfinMoviesRequest(
              serverUrl: sampleServerUrl,
              userId: sampleUserId,
              deviceId: sampleDeviceId,
              accessToken: sampleAccessToken,
            ),
          );

      expect(offlineResult.isFailure, isTrue);
      expect(offlineResult.status, ResultStatus.offline);
      expect(
        offlineResult.error?.code,
        OpenfinErrorCodes.jellyfinServerUnreachable,
      );
    });

    // Context: Caller passes non-positive pagination or a cleartext http:// server URL.
    // Expected result: Fails fast with ResultStatus.validationError and performs zero HTTP requests.
    test(
      'getMovies_invalidPaginationOrHttpUrl_returnsValidationError',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              throw StateError('Network must not be called for invalid inputs');
            });
        final DioJellyfinMoviesService service = DioJellyfinMoviesService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<JellyfinMovieItem> invalidPageResult =
            await service.getMovies(
              const GetJellyfinMoviesRequest(
                serverUrl: sampleServerUrl,
                userId: sampleUserId,
                deviceId: sampleDeviceId,
                accessToken: sampleAccessToken,
                page: 0,
              ),
            );
        final CollectionResult<JellyfinMovieItem> httpUrlResult = await service
            .getMovies(
              const GetJellyfinMoviesRequest(
                serverUrl: 'http://jellyfin.example.com',
                userId: sampleUserId,
                deviceId: sampleDeviceId,
                accessToken: sampleAccessToken,
              ),
            );

        expect(invalidPageResult.isFailure, isTrue);
        expect(invalidPageResult.status, ResultStatus.validationError);
        expect(httpUrlResult.isFailure, isTrue);
        expect(httpUrlResult.status, ResultStatus.validationError);
        expect(
          httpUrlResult.error?.code,
          OpenfinErrorCodes.insecureHttpUrlRejected,
        );
        expect(adapter.recordedRequests, isEmpty);
      },
    );
  });
}
