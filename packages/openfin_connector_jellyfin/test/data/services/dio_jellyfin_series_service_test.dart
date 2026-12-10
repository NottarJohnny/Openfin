import 'package:dio/dio.dart';
import 'package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../support/stub_jellyfin_http_client_adapter.dart';

void main() {
  group('DioJellyfinSeriesServiceTest', () {
    const String sampleServerUrl = 'https://media.example.com:8920/jellyfin';
    const String sampleUserId = 'user-42';
    const String sampleDeviceId = 'device-uuid-001';
    const String sampleAccessToken = 'jf-access-token-xyz';

    // Context: Jellyfin GET Users/{userId}/Views returns mixed collection types (movies, tvshows, music, boxsets).
    // Expected result: Filters strictly to CollectionType == 'tvshows' (case-insensitive) and preserves reverse-proxy subpath and auth header.
    test('getSeriesLibraries_filtersOnlyTvShowsCollectionViews', () async {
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
                    'Id': 'lib-tv-2',
                    'Name': 'Anime Series',
                    'CollectionType': 'TvShows',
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
      final DioJellyfinSeriesService service = DioJellyfinSeriesService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<JellyfinSeriesLibrary> result = await service
          .getSeriesLibraries(
            const GetJellyfinSeriesLibrariesRequest(
              serverUrl: sampleServerUrl,
              userId: sampleUserId,
              deviceId: sampleDeviceId,
              accessToken: sampleAccessToken,
            ),
          );

      expect(result.isSuccess, isTrue);
      expect(result.items.length, 2);
      expect(result.items[0].id, 'lib-tv-1');
      expect(result.items[0].name, 'TV Shows');
      expect(result.items[1].id, 'lib-tv-2');
      expect(result.items[1].name, 'Anime Series');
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

    // Context: Fetching TV series genres scoped to a specific Jellyfin TV libraryId.
    // Expected result: Sends GET Genres with UserId, IncludeItemTypes=Series, Recursive=true, and ParentId, then maps genres cleanly.
    test(
      'getSeriesGenres_scopedToLibrary_passesIncludeItemTypesSeriesAndParentId',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  'TotalRecordCount': 2,
                  'Items': <Map<String, Object?>>[
                    <String, Object?>{'Id': 'g-1', 'Name': 'Drama'},
                    <String, Object?>{'Id': 'g-2', 'Name': 'Sci-Fi'},
                  ],
                },
              );
            });
        final DioJellyfinSeriesService service = DioJellyfinSeriesService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<JellyfinSeriesGenre> result = await service
            .getSeriesGenres(
              const GetJellyfinSeriesGenresRequest(
                serverUrl: sampleServerUrl,
                userId: sampleUserId,
                deviceId: sampleDeviceId,
                accessToken: sampleAccessToken,
                libraryId: 'lib-tv-1',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(result.items.length, 2);
        expect(result.items[0].id, 'g-1');
        expect(result.items[0].name, 'Drama');
        expect(result.items[1].id, 'g-2');
        expect(result.items[1].name, 'Sci-Fi');

        final Uri requestedUri = adapter.recordedRequests.single.uri;
        expect(requestedUri.path, '/jellyfin/Genres');
        expect(requestedUri.queryParameters['UserId'], sampleUserId);
        expect(requestedUri.queryParameters['IncludeItemTypes'], 'Series');
        expect(requestedUri.queryParameters['Recursive'], 'true');
        expect(requestedUri.queryParameters['ParentId'], 'lib-tv-1');
      },
    );

    // Context: Request combines libraryId, searchQuery, sort order, genreId, premiere year range, min community rating, watched filter, favoritesOnly, and page 2 pagination.
    // Expected result: Sends all combined Jellyfin query parameters natively (IncludeItemTypes=Series, MinPremiereDate, MaxPremiereDate, MinCommunityRating) and computes StartIndex, totalCount, and hasMore accurately.
    test(
      'getSeries_combinedSearchAndFilters_sendsExpectedQueryAndMapsPagination',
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
                      'Id': 's-11',
                      'Name': 'Severance',
                      'ProductionYear': 2022,
                      'Status': 'Continuing',
                      'CommunityRating': 8.7,
                      'Overview': 'Mark leads a team of office workers.',
                      'Genres': <String>['Sci-Fi', 'Thriller'],
                      'ImageTags': <String, Object?>{'Primary': 'img-tag-11'},
                      'UserData': <String, Object?>{
                        'Played': false,
                        'IsFavorite': true,
                        'UnplayedItemCount': 9,
                      },
                    },
                  ],
                },
              );
            });
        final DioJellyfinSeriesService service = DioJellyfinSeriesService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<JellyfinSeriesItem> result = await service
            .getSeries(
              const GetJellyfinSeriesRequest(
                serverUrl: sampleServerUrl,
                userId: sampleUserId,
                deviceId: sampleDeviceId,
                accessToken: sampleAccessToken,
                libraryId: 'lib-tv-1',
                searchQuery: 'Severance',
                filters: JellyfinSeriesFilterCriteria(
                  sortField: JellyfinSeriesSortField.communityRating,
                  sortOrder: SortOrder.descending,
                  genreId: 'genre-scifi',
                  premiereYearFrom: 2015,
                  premiereYearTo: 2025,
                  minCommunityRating: 8.0,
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

        final JellyfinSeriesItem series = result.items.single;
        expect(series.id, 's-11');
        expect(series.title, 'Severance');
        expect(series.premiereYear, 2022);
        expect(series.endYear, isNull);
        expect(series.status, JellyfinSeriesStatus.continuing);
        expect(series.communityRating, 8.7);
        expect(series.genres, <String>['Sci-Fi', 'Thriller']);
        expect(series.isFavorite, isTrue);
        expect(series.isPlayed, isFalse);
        expect(series.unplayedEpisodeCount, 9);
        expect(series.hasUnplayedEpisodes, isTrue);
        expect(
          series.posterUrl,
          '$sampleServerUrl/Items/s-11/Images/Primary'
          '?maxWidth=400&quality=90&tag=img-tag-11',
        );

        final Uri requestedUri = adapter.recordedRequests.single.uri;
        expect(requestedUri.path, '/jellyfin/Users/$sampleUserId/Items');
        expect(requestedUri.queryParameters['IncludeItemTypes'], 'Series');
        expect(requestedUri.queryParameters['Recursive'], 'true');
        expect(requestedUri.queryParameters['ParentId'], 'lib-tv-1');
        expect(requestedUri.queryParameters['SearchTerm'], 'Severance');
        expect(
          requestedUri.queryParameters['SortBy'],
          'CommunityRating,SortName',
        );
        expect(requestedUri.queryParameters['SortOrder'], 'Descending');
        expect(requestedUri.queryParameters['GenreIds'], 'genre-scifi');
        expect(requestedUri.queryParameters['MinPremiereDate'], '2015-01-01');
        expect(requestedUri.queryParameters['MaxPremiereDate'], '2025-12-31');
        expect(requestedUri.queryParameters['MinCommunityRating'], '8.0');
        expect(
          requestedUri.queryParameters['Filters'],
          'IsUnplayed,IsFavorite',
        );
        expect(requestedUri.queryParameters['StartIndex'], '10');
        expect(requestedUri.queryParameters['Limit'], '10');
      },
    );

    // Context: Jellyfin returns played, unplayed, continuing, ended, and unknown-status series items (including a played series with a stale UnplayedItemCount).
    // Expected result: Maps EndDate year, normalizes Status case-insensitively, exposes unplayedEpisodeCount for unplayed items, and suppresses unplayedEpisodeCount to 0 when Played is true.
    test(
      'getSeries_playedUnplayedContinuingAndEndedItems_mapsSeriesMetadataAccurately',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  'TotalRecordCount': 3,
                  'Items': <Map<String, Object?>>[
                    <String, Object?>{
                      'Id': 's-continuing',
                      'Name': 'Andor',
                      'ProductionYear': 2022,
                      'Status': 'continuing',
                      'UserData': <String, Object?>{
                        'Played': false,
                        'IsFavorite': false,
                        'UnplayedItemCount': 12,
                      },
                    },
                    <String, Object?>{
                      'Id': 's-ended-played',
                      'Name': 'Better Call Saul',
                      'ProductionYear': 2015,
                      'EndDate': '2022-08-15T00:00:00.0000000Z',
                      'Status': 'Ended',
                      'UserData': <String, Object?>{
                        'Played': true,
                        'IsFavorite': true,
                        'UnplayedItemCount': 5,
                      },
                    },
                    <String, Object?>{
                      'Id': 's-unknown',
                      'Name': 'Mystery Miniseries',
                      'ProductionYear': 2024,
                      'EndDate': 'not-a-date',
                      'Status': 'Upcoming',
                      'UserData': <String, Object?>{
                        'Played': false,
                        'IsFavorite': false,
                        'UnplayedItemCount': 0,
                      },
                    },
                  ],
                },
              );
            });
        final DioJellyfinSeriesService service = DioJellyfinSeriesService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<JellyfinSeriesItem> result = await service
            .getSeries(
              const GetJellyfinSeriesRequest(
                serverUrl: sampleServerUrl,
                userId: sampleUserId,
                deviceId: sampleDeviceId,
                accessToken: sampleAccessToken,
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(result.items.length, 3);

        final JellyfinSeriesItem continuing = result.items[0];
        expect(continuing.status, JellyfinSeriesStatus.continuing);
        expect(continuing.endYear, isNull);
        expect(continuing.isPlayed, isFalse);
        expect(continuing.unplayedEpisodeCount, 12);
        expect(continuing.hasUnplayedEpisodes, isTrue);

        final JellyfinSeriesItem endedPlayed = result.items[1];
        expect(endedPlayed.status, JellyfinSeriesStatus.ended);
        expect(endedPlayed.premiereYear, 2015);
        expect(endedPlayed.endYear, 2022);
        expect(endedPlayed.isPlayed, isTrue);
        expect(endedPlayed.unplayedEpisodeCount, 0);
        expect(endedPlayed.hasUnplayedEpisodes, isFalse);

        final JellyfinSeriesItem unknownStatus = result.items[2];
        expect(unknownStatus.status, JellyfinSeriesStatus.unknown);
        expect(unknownStatus.endYear, isNull);
        expect(unknownStatus.isPlayed, isFalse);
        expect(unknownStatus.unplayedEpisodeCount, 0);
        expect(unknownStatus.hasUnplayedEpisodes, isFalse);
      },
    );

    // Context: Jellyfin responds with HTTP 401 Unauthorized for an expired session token.
    // Expected result: Returns ResultStatus.unauthorized with OpenfinErrorCodes.jellyfinSessionExpired.
    test('getSeries_unauthorized401_returnsSessionExpiredResult', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
            return StubJellyfinHttpClientAdapter.emptyResponse(statusCode: 401);
          });
      final DioJellyfinSeriesService service = DioJellyfinSeriesService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<JellyfinSeriesItem> result = await service
          .getSeries(
            const GetJellyfinSeriesRequest(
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
      'getSeries_forbidden403_returnsInsufficientPermissionsResult',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              return StubJellyfinHttpClientAdapter.emptyResponse(
                statusCode: 403,
              );
            });
        final DioJellyfinSeriesService service = DioJellyfinSeriesService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<JellyfinSeriesItem> result = await service
            .getSeries(
              const GetJellyfinSeriesRequest(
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
    test('getSeries_timeoutOrConnectionError_returnsOfflineResult', () async {
      final StubJellyfinHttpClientAdapter timeoutAdapter =
          StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.receiveTimeout,
            );
          });
      final DioJellyfinSeriesService timeoutService = DioJellyfinSeriesService(
        httpClientAdapter: timeoutAdapter,
      );

      final CollectionResult<JellyfinSeriesItem> timeoutResult =
          await timeoutService.getSeries(
            const GetJellyfinSeriesRequest(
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
      final DioJellyfinSeriesService offlineService = DioJellyfinSeriesService(
        httpClientAdapter: offlineAdapter,
      );

      final CollectionResult<JellyfinSeriesItem> offlineResult =
          await offlineService.getSeries(
            const GetJellyfinSeriesRequest(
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
      'getSeries_invalidPaginationOrHttpUrl_returnsValidationError',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              throw StateError('Network must not be called for invalid inputs');
            });
        final DioJellyfinSeriesService service = DioJellyfinSeriesService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<JellyfinSeriesItem> invalidPageResult =
            await service.getSeries(
              const GetJellyfinSeriesRequest(
                serverUrl: sampleServerUrl,
                userId: sampleUserId,
                deviceId: sampleDeviceId,
                accessToken: sampleAccessToken,
                page: 0,
              ),
            );
        final CollectionResult<JellyfinSeriesItem> httpUrlResult = await service
            .getSeries(
              const GetJellyfinSeriesRequest(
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
