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
          JellyfinPlaybackMethod.directPlay,
        );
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
  });
}
