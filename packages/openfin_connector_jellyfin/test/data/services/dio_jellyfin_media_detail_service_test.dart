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

    // Context: Jellyfin returns a movie detail response containing two physical MediaSources entries.
    // Expected result: getMediaDetail requests MediaSources in Fields and maps all JellyfinMediaSourceOption entries with video metadata.
    test('getMediaDetail_multiVersionMovie_mapsAllMediaSources', () async {
      RequestOptions? capturedOptions;
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((
            RequestOptions options,
            Map<String, Object?>? body,
          ) async {
            capturedOptions = options;
            return StubJellyfinHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: const <String, Object?>{
                'Id': 'movie-multi',
                'Name': 'Blade Runner 2049',
                'Type': 'Movie',
                'MediaSources': <Object?>[
                  <String, Object?>{
                    'Id': 'src-uhd',
                    'Name': '2160p Remux',
                    'Container': 'mkv',
                    'Bitrate': 62000000,
                    'Size': 65000000000,
                    'MediaStreams': <Object?>[
                      <String, Object?>{
                        'Type': 'Video',
                        'Codec': 'hevc',
                        'Width': 3840,
                        'Height': 2160,
                        'VideoRange': 'HDR',
                        'VideoRangeType': 'HDR10',
                        'IsDefault': true,
                      },
                    ],
                  },
                  <String, Object?>{
                    'Id': 'src-hd',
                    'Name': '1080p Encode',
                    'Container': 'mp4',
                    'Bitrate': 9500000,
                    'Size': 8500000000,
                    'MediaStreams': <Object?>[
                      <String, Object?>{
                        'Type': 'Video',
                        'Codec': 'h264',
                        'Width': 1920,
                        'Height': 1080,
                        'IsDefault': true,
                      },
                    ],
                  },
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
              itemId: 'movie-multi',
            ),
          );

      expect(result.isSuccess, isTrue);
      expect(
        capturedOptions?.queryParameters['Fields']?.toString(),
        contains('MediaSources'),
      );
      final List<JellyfinMediaSourceOption> sources = result.data!.mediaSources;
      expect(sources, hasLength(2));
      expect(sources[0].id, 'src-uhd');
      expect(sources[0].resolutionLabel, '4K');
      expect(sources[0].dynamicRangeLabel, 'HDR10');
      expect(sources[0].videoCodecLabel, 'HEVC');
      expect(sources[1].id, 'src-hd');
      expect(sources[1].resolutionLabel, '1080p');
      expect(sources[1].videoCodecLabel, 'H.264');
    });

    // Context: Jellyfin returns season episodes where an episode has multiple MediaSources versions.
    // Expected result: getSeasonEpisodes includes MediaSources in the fields query parameter and maps episode mediaSources.
    test(
      'getSeasonEpisodes_requestsMediaSourcesFieldAndMapsEpisodeSources',
      () async {
        RequestOptions? capturedOptions;
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              capturedOptions = options;
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: const <String, Object?>{
                  'Items': <Object?>[
                    <String, Object?>{
                      'Id': 'ep-1',
                      'Name': 'Pilot',
                      'SeriesId': 'series-1',
                      'SeasonId': 'season-1',
                      'ParentIndexNumber': 1,
                      'IndexNumber': 1,
                      'MediaSources': <Object?>[
                        <String, Object?>{
                          'Id': 'ep-src-4k',
                          'Name': '4K HDR',
                          'Container': 'mkv',
                          'Bitrate': 25000000,
                          'MediaStreams': <Object?>[
                            <String, Object?>{
                              'Type': 'Video',
                              'Codec': 'hevc',
                              'Width': 3840,
                              'Height': 2160,
                              'VideoRange': 'HDR',
                              'VideoRangeType': 'HDR10',
                              'IsDefault': true,
                            },
                          ],
                        },
                        <String, Object?>{
                          'Id': 'ep-src-1080p',
                          'Name': '1080p Web-DL',
                          'Container': 'mp4',
                          'Bitrate': 6000000,
                          'MediaStreams': <Object?>[
                            <String, Object?>{
                              'Type': 'Video',
                              'Codec': 'h264',
                              'Width': 1920,
                              'Height': 1080,
                              'IsDefault': true,
                            },
                          ],
                        },
                      ],
                    },
                  ],
                  'TotalRecordCount': 1,
                },
              );
            });

        final DioJellyfinMediaDetailService service =
            DioJellyfinMediaDetailService(httpClientAdapter: adapter);

        final CollectionResult<JellyfinEpisodeItem> result = await service
            .getSeasonEpisodes(
              const GetJellyfinSeasonEpisodesRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                seriesId: 'series-1',
                seasonId: 'season-1',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(
          capturedOptions?.queryParameters['fields']?.toString(),
          contains('MediaSources'),
        );
        expect(result.items, hasLength(1));
        final List<JellyfinMediaSourceOption> episodeSources =
            result.items.first.mediaSources;
        expect(episodeSources, hasLength(2));
        expect(episodeSources[0].id, 'ep-src-4k');
        expect(episodeSources[0].resolutionLabel, '4K');
        expect(episodeSources[1].id, 'ep-src-1080p');
        expect(episodeSources[1].resolutionLabel, '1080p');
      },
    );

    // Context: Jellyfin returns LocalTrailerCount and RemoteTrailers on a media detail item.
    // Expected result: getMediaDetail requests RemoteTrailers in Fields and maps localTrailerCount and YouTube remoteTrailers.
    test(
      'getMediaDetail_withTrailerMetadata_mapsLocalCountAndRemoteTrailers',
      () async {
        RequestOptions? capturedOptions;
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              capturedOptions = options;
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: const <String, Object?>{
                  'Id': 'movie-trailer-1',
                  'Name': 'Arrival',
                  'Type': 'Movie',
                  'LocalTrailerCount': 2,
                  'RemoteTrailers': <Object?>[
                    <String, Object?>{
                      'Url': 'https://www.youtube.com/watch?v=tFMo3UJ4B4g',
                      'Name': 'Official Trailer',
                    },
                    <String, Object?>{
                      'Url': 'https://vimeo.com/12345',
                      'Name': 'Unsupported Host',
                    },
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
                itemId: 'movie-trailer-1',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(
          capturedOptions?.queryParameters['Fields']?.toString(),
          contains('RemoteTrailers'),
        );
        expect(result.data!.localTrailerCount, equals(2));
        expect(result.data!.remoteTrailers, hasLength(1));
        expect(
          result.data!.remoteTrailers.single.youtubeVideoKey,
          equals('tFMo3UJ4B4g'),
        );
        expect(
          result.data!.remoteTrailers.single.origin,
          equals(MediaTrailerOrigin.youtube),
        );
      },
    );

    // Context: Jellyfin returns server-hosted local trailer items for a movie under a /jellyfin subpath.
    // Expected result: getLocalTrailers issues only a read-only GET on LocalTrailers (zero PlaybackInfo or Sessions/Playing calls) and returns subpath-safe Direct Play stream URLs with Authorization headers.
    test(
      'getLocalTrailers_validResponse_returnsDirectStreamsWithoutPlaybackReporting',
      () async {
        final List<RequestOptions> capturedRequests = <RequestOptions>[];
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              capturedRequests.add(options);
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: const <Object?>[
                  <String, Object?>{
                    'Id': 'trailer-item-99',
                    'Name': 'Dune Local Trailer',
                    'MediaSources': <Object?>[
                      <String, Object?>{'Id': 'trailer-source-1'},
                    ],
                  },
                ],
              );
            });

        final DioJellyfinMediaDetailService service =
            DioJellyfinMediaDetailService(httpClientAdapter: adapter);

        final CollectionResult<MediaTrailerSource> result = await service
            .getLocalTrailers(
              const GetJellyfinLocalTrailersRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                itemId: 'movie-101',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(capturedRequests, hasLength(1));
        expect(capturedRequests.single.method, equals('GET'));
        expect(
          capturedRequests.single.uri.path,
          equals('/jellyfin/Users/$userId/Items/movie-101/LocalTrailers'),
        );
        // Verify watch-status invariance: zero Sessions/Playing* or PlaybackInfo calls.
        for (final RequestOptions request in capturedRequests) {
          expect(request.uri.path, isNot(contains('Sessions/Playing')));
          expect(request.uri.path, isNot(contains('PlaybackInfo')));
        }
        expect(result.items, hasLength(1));
        final MediaTrailerSource localTrailer = result.items.single;
        expect(localTrailer.isJellyfinLocal, isTrue);
        expect(
          localTrailer.directStreamUrl,
          startsWith(
            'https://media.example.com/jellyfin/Videos/trailer-item-99/stream',
          ),
        );
        expect(localTrailer.directStreamUrl, contains('Static=true'));
        expect(
          localTrailer.directStreamUrl,
          contains('MediaSourceId=trailer-source-1'),
        );
        expect(localTrailer.httpHeaders['Authorization'], isNotEmpty);
        expect(localTrailer.externalLaunchUrl, isNull);
      },
    );

    // Context: Jellyfin returns People and Studios fields in a movie detail response under a /jellyfin subpath.
    // Expected result: getMediaDetail requests People and Studios in Fields and hydrates JellyfinMediaDetail.credits with subpath-safe person portrait URLs.
    test(
      'getMediaDetail_requestsPeopleAndStudiosFields_andHydratesCredits',
      () async {
        RequestOptions? capturedOptions;
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              capturedOptions = options;
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: const <String, Object?>{
                  'Id': 'movie-credits-1',
                  'Name': 'Dune: Part Two',
                  'Type': 'Movie',
                  'Studios': <Object?>[
                    <String, Object?>{'Name': 'Legendary Pictures'},
                    <String, Object?>{'Name': 'Warner Bros.'},
                  ],
                  'People': <Object?>[
                    <String, Object?>{
                      'Id': 'dir-1',
                      'Name': 'Denis Villeneuve',
                      'Type': 'Director',
                    },
                    <String, Object?>{
                      'Id': 'wri-1',
                      'Name': 'Jon Spaihts',
                      'Type': 'Writer',
                    },
                    <String, Object?>{
                      'Id': 'act-1',
                      'Name': 'Timothée Chalamet',
                      'Role': 'Paul Atreides',
                      'Type': 'Actor',
                      'PrimaryImageTag': 'portrait-1',
                    },
                    <String, Object?>{
                      'Id': 'act-2',
                      'Name': 'Zendaya',
                      'Role': 'Chani',
                      'Type': 'Actor',
                    },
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
                itemId: 'movie-credits-1',
              ),
            );

        expect(result.isSuccess, isTrue);
        final String requestedFields =
            capturedOptions?.queryParameters['Fields']?.toString() ?? '';
        expect(requestedFields, contains('People'));
        expect(requestedFields, contains('Studios'));

        final MediaCredits credits = result.data!.credits;
        expect(credits.primaryCrewRole, MediaPrimaryCrewRole.director);
        expect(credits.primaryCrewNames, <String>['Denis Villeneuve']);
        expect(credits.writers, <String>['Jon Spaihts']);
        expect(credits.studios, <String>['Legendary Pictures', 'Warner Bros.']);
        expect(credits.cast, hasLength(2));
        expect(credits.cast[0].name, 'Timothée Chalamet');
        expect(credits.cast[0].role, 'Paul Atreides');
        expect(
          credits.cast[0].profileImageUrl,
          'https://media.example.com/jellyfin/Items/act-1/Images/Primary'
          '?maxWidth=300&quality=85&tag=portrait-1',
        );
        expect(credits.cast[1].name, 'Zendaya');
        expect(credits.cast[1].profileImageUrl, isNull);
      },
    );
  });
}
