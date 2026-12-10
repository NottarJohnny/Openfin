import 'package:dio/dio.dart';
import 'package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../support/stub_jellyfin_http_client_adapter.dart';

void main() {
  group('DioJellyfinMediaDetailServiceTest', () {
    const String serverUrl = 'https://media.example.com/jellyfin';
    const String userId = 'user-42';
    const String deviceId = 'device-abc';
    const String accessToken = 'token-xyz';

    // Context: Jellyfin returns a complete movie detail JSON payload with MediaStreams, Genres, and UserData.
    // Expected result: getMediaDetail returns a mapped JellyfinMediaDetail with subpath-safe image URLs and parsed stream quality/languages.
    test('getMediaDetail_validResponse_returnsMappedDetail', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((
            RequestOptions options,
            Map<String, Object?>? body,
          ) async {
            return StubJellyfinHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: <String, Object?>{
                'Id': 'movie-101',
                'Name': 'Dune: Part Two',
                'Type': 'Movie',
                'Overview': 'Paul Atreides unites with Chani and the Fremen.',
                'ProductionYear': 2024,
                'RunTimeTicks': 99600000000,
                'CommunityRating': 8.4,
                'OfficialRating': 'PG-13',
                'Genres': <String>['Science Fiction', 'Adventure'],
                'ProviderIds': <String, String>{
                  'Tmdb': '693134',
                  'Imdb': 'tt15239678',
                },
                'ImageTags': <String, String>{'Primary': 'poster-tag-1'},
                'BackdropImageTags': <String>['backdrop-tag-1'],
                'UserData': <String, Object?>{
                  'IsFavorite': true,
                  'Played': false,
                  'PlaybackPositionTicks': 18000000000,
                },
                'MediaStreams': <Map<String, Object?>>[
                  <String, Object?>{
                    'Type': 'Video',
                    'Codec': 'hevc',
                    'Width': 3840,
                    'Height': 2160,
                    'VideoRange': 'HDR',
                    'VideoRangeType': 'HDR10',
                    'IsDefault': true,
                  },
                  <String, Object?>{
                    'Type': 'Audio',
                    'Codec': 'eac3',
                    'Channels': 6,
                    'Language': 'eng',
                    'IsDefault': true,
                  },
                  <String, Object?>{'Type': 'Subtitle', 'Language': 'fre'},
                ],
              },
            );
          });

      final DioJellyfinMediaDetailService service =
          DioJellyfinMediaDetailService(httpClientAdapter: adapter);

      final ObjectResult<JellyfinMediaDetail> result = await service
          .getMediaDetail(
            const GetJellyfinMediaDetailRequest(
              serverUrl: serverUrl,
              userId: userId,
              deviceId: deviceId,
              accessToken: accessToken,
              itemId: 'movie-101',
            ),
          );

      expect(result.isSuccess, isTrue);
      final JellyfinMediaDetail detail = result.data!;
      expect(detail.id, 'movie-101');
      expect(detail.title, 'Dune: Part Two');
      expect(detail.isSeries, isFalse);
      expect(detail.releaseYear, 2024);
      expect(detail.officialRating, 'PG-13');
      expect(detail.genres, <String>['Science Fiction', 'Adventure']);
      expect(detail.isFavorite, isTrue);
      expect(detail.isPlayed, isFalse);
      expect(detail.externalIds.tmdbId, 693134);
      expect(detail.mediaStreams.videoQuality?.resolutionLabel, '4K');
      expect(detail.mediaStreams.videoQuality?.dynamicRangeLabel, 'HDR10');
      expect(detail.mediaStreams.audioLanguages.first.languageCode, 'eng');
      expect(detail.mediaStreams.subtitleLanguages.first.languageCode, 'fre');
      expect(
        detail.posterUrl,
        contains(
          'https://media.example.com/jellyfin/Items/movie-101/Images/Primary',
        ),
      );
    });

    // Context: Jellyfin returns seasons including Specials (IndexNumber == 0) before Season 2 and Season 1.
    // Expected result: getSeriesSeasons sorts regular seasons ascending and places Specials (season 0) last.
    test('getSeriesSeasons_withSpecials_sortsSeasonZeroLast', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((
            RequestOptions options,
            Map<String, Object?>? body,
          ) async {
            return StubJellyfinHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: <String, Object?>{
                'Items': <Map<String, Object?>>[
                  <String, Object?>{
                    'Id': 'season-0',
                    'Name': 'Specials',
                    'IndexNumber': 0,
                    'ChildCount': 2,
                  },
                  <String, Object?>{
                    'Id': 'season-2',
                    'Name': 'Season 2',
                    'IndexNumber': 2,
                    'ChildCount': 10,
                  },
                  <String, Object?>{
                    'Id': 'season-1',
                    'Name': 'Season 1',
                    'IndexNumber': 1,
                    'ChildCount': 8,
                  },
                ],
                'TotalRecordCount': 3,
              },
            );
          });

      final DioJellyfinMediaDetailService service =
          DioJellyfinMediaDetailService(httpClientAdapter: adapter);

      final CollectionResult<JellyfinSeasonItem> result = await service
          .getSeriesSeasons(
            const GetJellyfinSeriesSeasonsRequest(
              serverUrl: serverUrl,
              userId: userId,
              deviceId: deviceId,
              accessToken: accessToken,
              seriesId: 'series-1',
            ),
          );

      expect(result.isSuccess, isTrue);
      expect(result.items.map((JellyfinSeasonItem s) => s.seasonNumber), <int>[
        1,
        2,
        0,
      ]);
      expect(result.items.last.isSpecials, isTrue);
    });

    // Context: The Jellyfin server is unreachable (connectionError) when toggling favorite.
    // Expected result: toggleFavorite returns an ActionResult failure with ResultStatus.offline.
    test('toggleFavorite_offlineServer_returnsOfflineActionResult', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((
            RequestOptions options,
            Map<String, Object?>? body,
          ) async {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
              message: 'SocketException: host unreachable',
            );
          });

      final DioJellyfinMediaDetailService service =
          DioJellyfinMediaDetailService(httpClientAdapter: adapter);

      final ActionResult result = await service.toggleFavorite(
        const ToggleJellyfinFavoriteRequest(
          serverUrl: serverUrl,
          userId: userId,
          deviceId: deviceId,
          accessToken: accessToken,
          itemId: 'movie-101',
          isFavorite: true,
        ),
      );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.offline);
    });

    // Context: Jellyfin responds with HTTP 401 Unauthorized when toggling played state.
    // Expected result: togglePlayed returns ResultStatus.unauthorized with jellyfinSessionExpired.
    test('togglePlayed_unauthorized_returnsSessionExpiredResult', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((
            RequestOptions options,
            Map<String, Object?>? body,
          ) async {
            return StubJellyfinHttpClientAdapter.emptyResponse(statusCode: 401);
          });

      final DioJellyfinMediaDetailService service =
          DioJellyfinMediaDetailService(httpClientAdapter: adapter);

      final ActionResult result = await service.togglePlayed(
        const ToggleJellyfinPlayedRequest(
          serverUrl: serverUrl,
          userId: userId,
          deviceId: deviceId,
          accessToken: accessToken,
          itemId: 'movie-101',
          isPlayed: true,
        ),
      );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.unauthorized);
      expect(result.error?.code, OpenfinErrorCodes.jellyfinSessionExpired);
    });

    // Context: Jellyfin returns multiple candidate items, one of which matches the requested TMDB ID.
    // Expected result: findItemByExternalIds validates ProviderIds client-side and returns the exact JellyfinCrossLinkMatch.
    test(
      'findItemByExternalIds_matchingTmdbId_returnsCrossLinkMatch',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  'Items': <Map<String, Object?>>[
                    <String, Object?>{
                      'Id': 'wrong-item',
                      'Name': 'Unrelated Movie',
                      'Type': 'Movie',
                      'ProviderIds': <String, String>{'Tmdb': '999999'},
                    },
                    <String, Object?>{
                      'Id': 'jf-dune-2',
                      'Name': 'Dune: Part Two',
                      'Type': 'Movie',
                      'ProviderIds': <String, String>{
                        'Tmdb': '693134',
                        'Imdb': 'tt15239678',
                      },
                    },
                  ],
                  'TotalRecordCount': 2,
                },
              );
            });

        final DioJellyfinMediaDetailService service =
            DioJellyfinMediaDetailService(httpClientAdapter: adapter);

        final ObjectResult<JellyfinCrossLinkMatch?> result = await service
            .findItemByExternalIds(
              const FindJellyfinItemByExternalIdsRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                tmdbId: 693134,
                imdbId: 'tt15239678',
                mediaType: SeerrMediaType.movie,
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(result.data, isNotNull);
        expect(result.data?.jellyfinItemId, 'jf-dune-2');
        expect(result.data?.isSeries, isFalse);
        expect(result.data?.title, 'Dune: Part Two');
      },
    );
  });
}
