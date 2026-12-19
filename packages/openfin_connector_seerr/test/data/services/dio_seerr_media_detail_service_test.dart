import 'dart:async';

import 'package:dio/dio.dart';
import 'package:openfin_connector_seerr/openfin_connector_seerr.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../support/stub_seerr_http_client_adapter.dart';

void main() {
  group('DioSeerrMediaDetailServiceTest', () {
    const String serverUrl = 'https://requests.example.com/seerr';
    const String sessionCookie = 'connect.sid=test-cookie';

    // Context: Seerr returns a valid /api/v1/movie/{tmdbId} payload with mediaInfo, genres, and requests.
    // Expected result: getMovieDetail maps title, runtime, genres, availability status, and requests into SeerrMediaDetail.
    test('getMovieDetail_validResponse_returnsMappedDetail', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? body,
      ) async {
        return StubSeerrHttpClientAdapter.jsonResponse(
          statusCode: 200,
          body: <String, Object?>{
            'id': 693134,
            'title': 'Dune: Part Two',
            'overview': 'Paul Atreides unites with Chani and the Fremen.',
            'releaseDate': '2024-02-27',
            'runtime': 166,
            'voteAverage': 8.3,
            'status': 'Released',
            'posterPath': '/poster.jpg',
            'backdropPath': '/backdrop.jpg',
            'externalIds': <String, Object?>{'imdbId': 'tt15239678'},
            'genres': <Map<String, Object?>>[
              <String, Object?>{'id': 878, 'name': 'Science Fiction'},
              <String, Object?>{'id': 12, 'name': 'Adventure'},
            ],
            'mediaInfo': <String, Object?>{
              'id': 77,
              'status': 5,
              'jellyfinMediaId': 'jf-dune-2',
              'requests': <Map<String, Object?>>[
                <String, Object?>{'id': 501, 'status': 2, 'is4k': false},
              ],
            },
          },
        );
      });

      final DioSeerrMediaDetailService service = DioSeerrMediaDetailService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<SeerrMediaDetail> result = await service
          .getMovieDetail(
            const GetSeerrMovieDetailRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              tmdbId: 693134,
              languageCode: 'en',
            ),
          );

      expect(result.isSuccess, isTrue);
      final SeerrMediaDetail detail = result.data!;
      expect(detail.tmdbId, 693134);
      expect(detail.title, 'Dune: Part Two');
      expect(detail.releaseYear, 2024);
      expect(detail.runtimeMinutes, 166);
      expect(detail.genres, <String>['Science Fiction', 'Adventure']);
      expect(detail.mediaInfoId, 77);
      expect(detail.availabilityStatus, SeerrMediaAvailabilityStatus.available);
      expect(detail.requests, hasLength(1));
      expect(detail.requests.first.requestId, 501);
    });

    // Context: Seerr responds with HTTP 403 Forbidden on /api/v1/service/radarr for a non-advanced user.
    // Expected result: getArrServers returns ResultStatus.unauthorized with seerrInsufficientPermissions.
    test('getArrServers_forbidden403_returnsUnauthorizedResult', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? body,
      ) async {
        return StubSeerrHttpClientAdapter.jsonResponse(
          statusCode: 403,
          body: <String, Object?>{'message': 'Forbidden'},
        );
      });

      final DioSeerrMediaDetailService service = DioSeerrMediaDetailService(
        httpClientAdapter: adapter,
      );

      final CollectionResult<SeerrArrServerConfig> result = await service
          .getArrServers(
            const GetSeerrArrServersRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              serverType: SeerrArrServerType.radarr,
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.unauthorized);
      expect(
        result.error?.code,
        OpenfinErrorCodes.seerrInsufficientPermissions,
      );
    });

    // Context: Submitting a valid movie request payload to POST api/v1/request.
    // Expected result: Sends expected JSON fields and returns the created SeerrMediaRequestSummary.
    test('createMediaRequest_validPayload_returnsCreatedRequest', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? body,
      ) async {
        return StubSeerrHttpClientAdapter.jsonResponse(
          statusCode: 201,
          body: <String, Object?>{'id': 912, 'status': 1, 'is4k': true},
        );
      });

      final DioSeerrMediaDetailService service = DioSeerrMediaDetailService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<SeerrMediaRequestSummary> result = await service
          .createMediaRequest(
            CreateSeerrMediaRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              tmdbId: 693134,
              mediaType: SeerrMediaType.movie,
              is4k: true,
              arrServerId: 2,
              profileId: 4,
              rootFolder: '/movies-4k',
            ),
          );

      expect(result.isSuccess, isTrue);
      expect(result.data?.requestId, 912);
      expect(result.data?.is4k, isTrue);
      expect(adapter.recordedJsonBodies.single, <String, Object?>{
        'mediaType': 'movie',
        'mediaId': 693134,
        'is4k': true,
        'serverId': 2,
        'profileId': 4,
        'rootFolder': '/movies-4k',
      });
    });

    // Context: Admin deletes a Seerr media record with deleteFiles: true.
    // Expected result: Calls DELETE api/v1/media/{mediaId}/file BEFORE DELETE api/v1/media/{mediaId} and returns ActionResult.success.
    test(
      'deleteMedia_withDeleteFilesTrue_deletesFilesThenMediaRecord',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? body,
        ) async {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 204,
            body: <String, Object?>{},
          );
        });

        final DioSeerrMediaDetailService service = DioSeerrMediaDetailService(
          httpClientAdapter: adapter,
        );

        final ActionResult result = await service.deleteMedia(
          const DeleteSeerrMediaRequest(
            serverUrl: serverUrl,
            sessionCredential: sessionCookie,
            mediaId: 77,
            deleteFiles: true,
          ),
        );

        expect(result.isSuccess, isTrue);
        expect(adapter.recordedRequests, hasLength(2));
        expect(adapter.recordedRequests[0].method, 'DELETE');
        expect(
          adapter.recordedRequests[0].path,
          endsWith('api/v1/media/77/file'),
        );
        expect(adapter.recordedRequests[1].method, 'DELETE');
        expect(adapter.recordedRequests[1].path, endsWith('api/v1/media/77'));
      },
    );

    // Context: Standard user submits a removal-request issue via POST api/v1/issue.
    // Expected result: Sends issueType, message, and mediaId and returns ActionResult.success.
    test('createIssue_removalRequest_returnsSuccessActionResult', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? body,
      ) async {
        return StubSeerrHttpClientAdapter.jsonResponse(
          statusCode: 201,
          body: <String, Object?>{'id': 42},
        );
      });

      final DioSeerrMediaDetailService service = DioSeerrMediaDetailService(
        httpClientAdapter: adapter,
      );

      final ActionResult result = await service.createIssue(
        const CreateSeerrIssueRequest(
          serverUrl: serverUrl,
          sessionCredential: sessionCookie,
          mediaId: 77,
          message: '[Removal Request] Please free disk space.',
        ),
      );

      expect(result.isSuccess, isTrue);
      expect(adapter.recordedRequests.single.method, 'POST');
      expect(adapter.recordedRequests.single.path, endsWith('api/v1/issue'));
      expect(adapter.recordedJsonBodies.single, <String, Object?>{
        'issueType': 4,
        'message': '[Removal Request] Please free disk space.',
        'mediaId': 77,
      });
    });

    // Context: Seerr exposes two Radarr servers and getArrServers fetches per-server details via Future.wait.
    // Expected result: Both server detail requests execute concurrently (peak concurrency 2) and preserve server list order.
    test(
      'getArrServers_multipleServers_fetchesServerDetailsInParallelPreservingOrder',
      () async {
        final Completer<void> bothDetailsDispatched = Completer<void>();
        int activeDetailRequests = 0;
        int peakDetailConcurrency = 0;

        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? body,
        ) async {
          if (options.uri.path.endsWith('/api/v1/service/radarr')) {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: <Map<String, Object?>>[
                <String, Object?>{
                  'id': 1,
                  'name': 'Radarr HD',
                  'is4k': false,
                  'isDefault': true,
                },
                <String, Object?>{
                  'id': 2,
                  'name': 'Radarr 4K',
                  'is4k': true,
                  'isDefault': false,
                },
              ],
            );
          }

          activeDetailRequests += 1;
          if (activeDetailRequests > peakDetailConcurrency) {
            peakDetailConcurrency = activeDetailRequests;
          }
          if (activeDetailRequests == 2 && !bothDetailsDispatched.isCompleted) {
            bothDetailsDispatched.complete();
          }
          await bothDetailsDispatched.future;

          if (options.uri.path.endsWith('/api/v1/service/radarr/1')) {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: <String, Object?>{
                'server': <String, Object?>{
                  'id': 1,
                  'name': 'Radarr HD',
                  'is4k': false,
                  'isDefault': true,
                },
                'profiles': <Map<String, Object?>>[
                  <String, Object?>{'id': 10, 'name': 'HD-1080p'},
                ],
                'rootFolders': <Map<String, Object?>>[
                  <String, Object?>{'id': 100, 'path': '/movies'},
                ],
              },
            );
          }

          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: <String, Object?>{
              'server': <String, Object?>{
                'id': 2,
                'name': 'Radarr 4K',
                'is4k': true,
                'isDefault': false,
              },
              'profiles': <Map<String, Object?>>[
                <String, Object?>{'id': 20, 'name': 'Ultra-HD'},
              ],
              'rootFolders': <Map<String, Object?>>[
                <String, Object?>{'id': 200, 'path': '/movies-4k'},
              ],
            },
          );
        });

        final DioSeerrMediaDetailService service = DioSeerrMediaDetailService(
          httpClientAdapter: adapter,
        );

        final CollectionResult<SeerrArrServerConfig> result = await service
            .getArrServers(
              const GetSeerrArrServersRequest(
                serverUrl: serverUrl,
                sessionCredential: sessionCookie,
                serverType: SeerrArrServerType.radarr,
              ),
            );

        expect(peakDetailConcurrency, 2);
        expect(result.isSuccess, isTrue);
        expect(result.items, hasLength(2));
        expect(result.items[0].id, 1);
        expect(result.items[0].profiles.single.name, 'HD-1080p');
        expect(result.items[1].id, 2);
        expect(result.items[1].rootFolders.single.path, '/movies-4k');
      },
    );
  });
}
