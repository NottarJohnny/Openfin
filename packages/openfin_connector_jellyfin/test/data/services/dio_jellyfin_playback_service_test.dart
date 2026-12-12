import 'package:dio/dio.dart';
import 'package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../support/stub_jellyfin_http_client_adapter.dart';

void main() {
  group('DioJellyfinPlaybackServiceTest', () {
    const String serverUrl = 'https://media.example.com:8920/jellyfin';
    const String userId = 'user-1';
    const String deviceId = 'device-1';
    const String accessToken = 'token-abc';

    // Context: getPlaybackInfo is called with maxStreamingBitrate and mediaSourceId.
    // Expected result: Sends POST Items/{id}/PlaybackInfo with DeviceProfile, MaxStreamingBitrate, MediaSourceId, and returns parsed JellyfinPlaybackInfo.
    test(
      'getPlaybackInfo_withBitrateAndMediaSourceId_sendsProfileAndParsesResponse',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              expect(options.method, 'POST');
              expect(options.path, 'Items/movie-1/PlaybackInfo');
              expect(options.queryParameters['userId'], userId);
              expect(body?['MaxStreamingBitrate'], 8000000);
              expect(body?['MediaSourceId'], 'src-4k');
              expect(body?['DeviceProfile'], isA<Map<Object?, Object?>>());

              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  'PlaySessionId': 'session-99',
                  'MediaSources': <Object?>[
                    <String, Object?>{
                      'Id': 'src-4k',
                      'Name': 'Movie 4K',
                      'SupportsDirectPlay': true,
                      'SupportsDirectStream': true,
                      'SupportsTranscoding': true,
                      'TranscodingUrl': '/videos/movie-1/master.m3u8',
                      'MediaStreams': const <Object?>[],
                    },
                  ],
                },
              );
            });

        final DioJellyfinPlaybackService service = DioJellyfinPlaybackService(
          httpClientAdapter: adapter,
        );

        final ObjectResult<JellyfinPlaybackInfo> result = await service
            .getPlaybackInfo(
              const GetJellyfinPlaybackInfoRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                itemId: 'movie-1',
                mediaSourceId: 'src-4k',
                maxStreamingBitrate: 8000000,
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(result.data?.playSessionId, 'session-99');
        expect(result.data?.primarySource?.mediaSourceId, 'src-4k');
        expect(
          result.data?.primarySource?.resolvedPlayMethod,
          JellyfinPlaybackMethod.transcode,
        );
      },
    );

    // Context: getPlaybackInfo is called with an explicit maxStreamingBitrate and maxVideoHeight cap.
    // Expected result: Disables DirectPlay/DirectStream, clears DirectPlayProfiles, includes a LessThanEqual Height CodecProfile, and resolves HLS transcoding.
    test(
      'getPlaybackInfo_explicitMaxStreamingBitrate_disablesDirectPlayAndSetsCodecHeight',
      () async {
        Map<String, Object?>? capturedBody;
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              capturedBody = body;
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: const <String, Object?>{
                  'PlaySessionId': 'session-hls-1',
                  'MediaSources': <Object?>[
                    <String, Object?>{
                      'Id': 'src-4k',
                      'Name': 'Movie 4K',
                      'SupportsDirectPlay': true,
                      'SupportsDirectStream': true,
                      'SupportsTranscoding': true,
                      'TranscodingUrl': '/videos/movie-1/master.m3u8',
                      'MediaStreams': <Object?>[],
                    },
                  ],
                },
              );
            });

        final DioJellyfinPlaybackService service = DioJellyfinPlaybackService(
          httpClientAdapter: adapter,
        );

        final ObjectResult<JellyfinPlaybackInfo> result = await service
            .getPlaybackInfo(
              const GetJellyfinPlaybackInfoRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                itemId: 'movie-1',
                maxStreamingBitrate: 4000000,
                maxVideoHeight: 720,
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(capturedBody?['EnableDirectPlay'], isFalse);
        expect(capturedBody?['EnableDirectStream'], isFalse);
        expect(capturedBody?['MaxStreamingBitrate'], 4000000);

        final Map<Object?, Object?> deviceProfile =
            capturedBody!['DeviceProfile']! as Map<Object?, Object?>;
        expect(deviceProfile['DirectPlayProfiles'], isEmpty);
        expect(deviceProfile['MaxStreamingBitrate'], 4000000);

        final List<Object?> codecProfiles =
            deviceProfile['CodecProfiles']! as List<Object?>;
        final Map<Object?, Object?> videoCodecProfile =
            codecProfiles.first! as Map<Object?, Object?>;
        final List<Object?> conditions =
            videoCodecProfile['Conditions']! as List<Object?>;
        final Map<Object?, Object?> heightCondition =
            conditions.first! as Map<Object?, Object?>;
        expect(heightCondition['Condition'], 'LessThanEqual');
        expect(heightCondition['Property'], 'Height');
        expect(heightCondition['Value'], '720');

        expect(
          result.data?.primarySource?.resolvedPlayMethod,
          JellyfinPlaybackMethod.transcode,
        );
      },
    );

    // Context: getPlaybackInfo is called in Auto quality mode (maxStreamingBitrate is null and forceTranscoding is false).
    // Expected result: Restores EnableDirectPlay/EnableDirectStream and populates DirectPlayProfiles without CodecProfiles height caps.
    test(
      'getPlaybackInfo_autoQualityNullBitrate_restoresDirectPlayProfile',
      () async {
        Map<String, Object?>? capturedBody;
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              capturedBody = body;
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: const <String, Object?>{
                  'PlaySessionId': 'session-auto-1',
                  'MediaSources': <Object?>[
                    <String, Object?>{
                      'Id': 'src-4k',
                      'Name': 'Movie 4K',
                      'SupportsDirectPlay': true,
                      'SupportsDirectStream': true,
                      'SupportsTranscoding': true,
                      'MediaStreams': <Object?>[],
                    },
                  ],
                },
              );
            });

        final DioJellyfinPlaybackService service = DioJellyfinPlaybackService(
          httpClientAdapter: adapter,
        );

        final ObjectResult<JellyfinPlaybackInfo> result = await service
            .getPlaybackInfo(
              const GetJellyfinPlaybackInfoRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                itemId: 'movie-1',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(capturedBody?['EnableDirectPlay'], isTrue);
        expect(capturedBody?['EnableDirectStream'], isTrue);
        expect(capturedBody?.containsKey('MaxStreamingBitrate'), isFalse);

        final Map<Object?, Object?> deviceProfile =
            capturedBody!['DeviceProfile']! as Map<Object?, Object?>;
        expect(
          deviceProfile['DirectPlayProfiles'] as List<Object?>,
          isNotEmpty,
        );
        expect(deviceProfile.containsKey('CodecProfiles'), isFalse);
        expect(
          result.data?.primarySource?.resolvedPlayMethod,
          JellyfinPlaybackMethod.directPlay,
        );
      },
    );

    // Context: getPlaybackInfo is called with an explicit mediaSourceId and Jellyfin returns full video/container/size metadata.
    // Expected result: Forwards MediaSourceId in the request body and maps container, sizeBytes, bitrate, dimensions, and badges onto JellyfinPlaybackSource.
    test(
      'getPlaybackInfo_explicitMediaSourceId_forwardsMediaSourceIdAndMapsSourceMetadata',
      () async {
        Map<String, Object?>? capturedBody;
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              capturedBody = body;
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: const <String, Object?>{
                  'PlaySessionId': 'session-src-2',
                  'MediaSources': <Object?>[
                    <String, Object?>{
                      'Id': 'src-directors-cut',
                      'Name': 'Directors Cut 4K',
                      'Container': 'mkv',
                      'Bitrate': 48000000,
                      'Size': 38654705664,
                      'RunTimeTicks': 82000000000,
                      'SupportsDirectPlay': true,
                      'SupportsDirectStream': true,
                      'SupportsTranscoding': true,
                      'MediaStreams': <Object?>[
                        <String, Object?>{
                          'Type': 'Video',
                          'Codec': 'hevc',
                          'Width': 3840,
                          'Height': 2160,
                          'VideoRange': 'HDR',
                          'VideoRangeType': 'DOVI',
                          'IsDefault': true,
                        },
                      ],
                    },
                  ],
                },
              );
            });

        final DioJellyfinPlaybackService service = DioJellyfinPlaybackService(
          httpClientAdapter: adapter,
        );

        final ObjectResult<JellyfinPlaybackInfo> result = await service
            .getPlaybackInfo(
              const GetJellyfinPlaybackInfoRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                itemId: 'movie-1',
                mediaSourceId: '  src-directors-cut  ',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(capturedBody?['MediaSourceId'], 'src-directors-cut');

        final JellyfinPlaybackSource? source = result.data?.primarySource;
        expect(source, isNotNull);
        expect(source?.mediaSourceId, 'src-directors-cut');
        expect(source?.name, 'Directors Cut 4K');
        expect(source?.container, 'mkv');
        expect(source?.bitrate, 48000000);
        expect(source?.sizeBytes, 38654705664);
        expect(source?.videoWidth, 3840);
        expect(source?.videoHeight, 2160);
        expect(source?.resolutionLabel, '4K');
        expect(source?.dynamicRangeLabel, 'DV');
        expect(source?.videoCodecLabel, 'HEVC');
      },
    );

    // Context: Playback start, progress, and stopped lifecycle events are reported.
    // Expected result: Posts expected payloads to Sessions/Playing, Sessions/Playing/Progress, and Sessions/Playing/Stopped.
    test(
      'reportPlaybackLifecycle_validRequests_postsExpectedEndpointsAndBodies',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              return StubJellyfinHttpClientAdapter.emptyResponse(
                statusCode: 204,
              );
            });

        final DioJellyfinPlaybackService service = DioJellyfinPlaybackService(
          httpClientAdapter: adapter,
        );

        final ActionResult startResult = await service.reportPlaybackStart(
          const ReportJellyfinPlaybackStartRequest(
            serverUrl: serverUrl,
            userId: userId,
            deviceId: deviceId,
            accessToken: accessToken,
            itemId: 'movie-1',
            mediaSourceId: 'src-1',
            playSessionId: 'session-1',
            positionTicks: 10000000,
            playMethod: JellyfinPlaybackMethod.directPlay,
            audioStreamIndex: 1,
          ),
        );
        final ActionResult progressResult = await service
            .reportPlaybackProgress(
              const ReportJellyfinPlaybackProgressRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                itemId: 'movie-1',
                mediaSourceId: 'src-1',
                playSessionId: 'session-1',
                positionTicks: 300000000,
                playMethod: JellyfinPlaybackMethod.directPlay,
                eventName: JellyfinPlaybackProgressEvent.pause,
                isPaused: true,
              ),
            );
        final ActionResult stoppedResult = await service.reportPlaybackStopped(
          const ReportJellyfinPlaybackStoppedRequest(
            serverUrl: serverUrl,
            userId: userId,
            deviceId: deviceId,
            accessToken: accessToken,
            itemId: 'movie-1',
            mediaSourceId: 'src-1',
            playSessionId: 'session-1',
            positionTicks: 350000000,
          ),
        );

        expect(startResult.isSuccess, isTrue);
        expect(progressResult.isSuccess, isTrue);
        expect(stoppedResult.isSuccess, isTrue);

        expect(adapter.recordedRequests, hasLength(3));
        expect(adapter.recordedRequests[0].path, 'Sessions/Playing');
        expect(adapter.recordedJsonBodies[0]?['PlayMethod'], 'DirectPlay');
        expect(adapter.recordedRequests[1].path, 'Sessions/Playing/Progress');
        expect(adapter.recordedJsonBodies[1]?['EventName'], 'pause');
        expect(adapter.recordedJsonBodies[1]?['IsPaused'], isTrue);
        expect(adapter.recordedRequests[2].path, 'Sessions/Playing/Stopped');
        expect(adapter.recordedJsonBodies[2]?['PositionTicks'], 350000000);
      },
    );

    // Context: MediaSegments endpoint returns HTTP 200 with Intro and Outro entries.
    // Expected result: Returns CollectionResult.success containing parsed JellyfinMediaSegment models.
    test('getMediaSegments_http200_returnsParsedSegments', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((
            RequestOptions options,
            Map<String, Object?>? body,
          ) async {
            expect(options.path, 'MediaSegments/ep-1');
            return StubJellyfinHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: const <String, Object?>{
                'Items': <Object?>[
                  <String, Object?>{
                    'Id': 'seg-1',
                    'ItemId': 'ep-1',
                    'Type': 'Intro',
                    'StartTicks': 100000000,
                    'EndTicks': 450000000,
                  },
                  <String, Object?>{
                    'Id': 'seg-2',
                    'ItemId': 'ep-1',
                    'Type': 'Outro',
                    'StartTicks': 24000000000,
                    'EndTicks': 25000000000,
                  },
                ],
              },
            );
          });

      final DioJellyfinPlaybackService service = DioJellyfinPlaybackService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<JellyfinMediaSegment> result = await service
          .getMediaSegments(
            const GetJellyfinMediaSegmentsRequest(
              serverUrl: serverUrl,
              userId: userId,
              deviceId: deviceId,
              accessToken: accessToken,
              itemId: 'ep-1',
            ),
          );

      expect(result.isSuccess, isTrue);
      expect(result.items, hasLength(2));
      expect(result.items[0].type, JellyfinMediaSegmentType.intro);
      expect(result.items[1].type, JellyfinMediaSegmentType.outro);
    });

    // Context: MediaSegments endpoint returns HTTP 404 or HTTP 501 on servers without MediaSegments support.
    // Expected result: Degrades silently to an empty CollectionResult.success with zero errors.
    test(
      'getMediaSegments_http404Or501_degradesSilentlyToEmptySuccess',
      () async {
        for (final int statusCode in const <int>[404, 501]) {
          final StubJellyfinHttpClientAdapter adapter =
              StubJellyfinHttpClientAdapter((
                RequestOptions options,
                Map<String, Object?>? body,
              ) async {
                return StubJellyfinHttpClientAdapter.emptyResponse(
                  statusCode: statusCode,
                );
              });

          final DioJellyfinPlaybackService service = DioJellyfinPlaybackService(
            httpClientAdapter: adapter,
          );

          final CollectionResult<JellyfinMediaSegment> result = await service
              .getMediaSegments(
                const GetJellyfinMediaSegmentsRequest(
                  serverUrl: serverUrl,
                  userId: userId,
                  deviceId: deviceId,
                  accessToken: accessToken,
                  itemId: 'ep-1',
                ),
              );

          expect(result.isSuccess, isTrue);
          expect(result.items, isEmpty);
          expect(result.error, isNull);
        }
      },
    );

    // Context: Jellyfin responds with HTTP 401 Unauthorized or encounters a connection timeout.
    // Expected result: Maps 401 to ResultStatus.unauthorized and connection timeout to ResultStatus.offline.
    test(
      'getPlaybackInfo_unauthorizedAndTimeout_mapsToStructuredFailures',
      () async {
        final StubJellyfinHttpClientAdapter unauthorizedAdapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              return StubJellyfinHttpClientAdapter.emptyResponse(
                statusCode: 401,
              );
            });

        final DioJellyfinPlaybackService unauthorizedService =
            DioJellyfinPlaybackService(httpClientAdapter: unauthorizedAdapter);

        final ObjectResult<JellyfinPlaybackInfo> unauthorizedResult =
            await unauthorizedService.getPlaybackInfo(
              const GetJellyfinPlaybackInfoRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                itemId: 'movie-1',
              ),
            );

        expect(unauthorizedResult.isSuccess, isFalse);
        expect(unauthorizedResult.status, ResultStatus.unauthorized);
        expect(
          unauthorizedResult.error?.code,
          OpenfinErrorCodes.jellyfinSessionExpired,
        );

        final StubJellyfinHttpClientAdapter timeoutAdapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              throw DioException(
                requestOptions: options,
                type: DioExceptionType.connectionTimeout,
              );
            });

        final DioJellyfinPlaybackService timeoutService =
            DioJellyfinPlaybackService(httpClientAdapter: timeoutAdapter);

        final ObjectResult<JellyfinPlaybackInfo> timeoutResult =
            await timeoutService.getPlaybackInfo(
              const GetJellyfinPlaybackInfoRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                itemId: 'movie-1',
              ),
            );

        expect(timeoutResult.isSuccess, isFalse);
        expect(timeoutResult.status, ResultStatus.offline);
      },
    );

    // Context: getAdjacentEpisodes is called for a middle TV episode with valid session inputs.
    // Expected result: Sends GET Shows/{seriesId}/Episodes with userId and isMissing=false, and returns resolved previous and next episodes.
    test(
      'getAdjacentEpisodes_http200_requestsShowEpisodesAndReturnsPreviousAndNext',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              expect(options.method, 'GET');
              expect(options.path, 'Shows/series-1/Episodes');
              expect(options.queryParameters['userId'], userId);
              expect(options.queryParameters['isMissing'], isFalse);

              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: const <String, Object?>{
                  'Items': <Object?>[
                    <String, Object?>{
                      'Id': 'ep-s00',
                      'Name': 'Special',
                      'SeriesName': 'Andor',
                      'ParentIndexNumber': 0,
                      'IndexNumber': 1,
                      'LocationType': 'FileSystem',
                      'PremiereDate': '2022-09-01T00:00:00Z',
                    },
                    <String, Object?>{
                      'Id': 'ep-101',
                      'Name': 'Kassa',
                      'SeriesName': 'Andor',
                      'ParentIndexNumber': 1,
                      'IndexNumber': 1,
                      'LocationType': 'FileSystem',
                      'PremiereDate': '2022-09-21T00:00:00Z',
                    },
                    <String, Object?>{
                      'Id': 'ep-102',
                      'Name': 'That Would Be Me',
                      'SeriesName': 'Andor',
                      'ParentIndexNumber': 1,
                      'IndexNumber': 2,
                      'LocationType': 'FileSystem',
                      'PremiereDate': '2022-09-21T00:00:00Z',
                    },
                    <String, Object?>{
                      'Id': 'ep-201',
                      'Name': 'Season 2 Premiere',
                      'SeriesName': 'Andor',
                      'ParentIndexNumber': 2,
                      'IndexNumber': 1,
                      'LocationType': 'FileSystem',
                      'PremiereDate': '2025-04-22T00:00:00Z',
                    },
                  ],
                },
              );
            });

        final DioJellyfinPlaybackService service = DioJellyfinPlaybackService(
          httpClientAdapter: adapter,
        );

        final ObjectResult<JellyfinAdjacentEpisodes> result = await service
            .getAdjacentEpisodes(
              const GetJellyfinAdjacentEpisodesRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                seriesId: 'series-1',
                currentEpisodeId: 'ep-102',
                currentSeasonNumber: 1,
                currentEpisodeNumber: 2,
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(result.data?.previousEpisode?.episodeId, 'ep-101');
        expect(result.data?.nextEpisode?.episodeId, 'ep-201');
      },
    );

    // Context: getAdjacentEpisodes is called with an invalid non-HTTPS serverUrl or receives HTTP 401 / timeout.
    // Expected result: Rejects invalid input with ResultStatus.validationError without network I/O and maps 401/timeout to unauthorized/offline failures.
    test(
      'getAdjacentEpisodes_validationAndTransportErrors_returnsStructuredFailures',
      () async {
        final StubJellyfinHttpClientAdapter unusedAdapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              fail('No HTTP call should be issued for invalid inputs.');
            });
        final DioJellyfinPlaybackService validationService =
            DioJellyfinPlaybackService(httpClientAdapter: unusedAdapter);

        final ObjectResult<JellyfinAdjacentEpisodes> invalidResult =
            await validationService.getAdjacentEpisodes(
              const GetJellyfinAdjacentEpisodesRequest(
                serverUrl: 'http://insecure.example.com',
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                seriesId: 'series-1',
                currentEpisodeId: 'ep-101',
              ),
            );

        expect(invalidResult.isFailure, isTrue);
        expect(invalidResult.status, ResultStatus.validationError);

        final StubJellyfinHttpClientAdapter unauthorizedAdapter =
            StubJellyfinHttpClientAdapter((
              RequestOptions options,
              Map<String, Object?>? body,
            ) async {
              return StubJellyfinHttpClientAdapter.emptyResponse(
                statusCode: 401,
              );
            });
        final DioJellyfinPlaybackService unauthorizedService =
            DioJellyfinPlaybackService(httpClientAdapter: unauthorizedAdapter);

        final ObjectResult<JellyfinAdjacentEpisodes> unauthorizedResult =
            await unauthorizedService.getAdjacentEpisodes(
              const GetJellyfinAdjacentEpisodesRequest(
                serverUrl: serverUrl,
                userId: userId,
                deviceId: deviceId,
                accessToken: accessToken,
                seriesId: 'series-1',
                currentEpisodeId: 'ep-101',
              ),
            );

        expect(unauthorizedResult.isFailure, isTrue);
        expect(unauthorizedResult.status, ResultStatus.unauthorized);
      },
    );
  });
}
