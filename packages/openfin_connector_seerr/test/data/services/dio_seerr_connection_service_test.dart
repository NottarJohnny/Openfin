import 'dart:async';

import 'package:dio/dio.dart';
import 'package:openfin_connector_seerr/openfin_connector_seerr.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../support/stub_seerr_http_client_adapter.dart';

void main() {
  group('DioSeerrConnectionServiceTest', () {
    Map<String, Object?> buildStatusPayload({String version = '2.3.0'}) {
      return <String, Object?>{
        'version': version,
        'commitTag': 'v$version',
        'updateAvailable': false,
      };
    }

    Map<String, Object?> buildPublicSettingsPayload({
      bool initialized = true,
      bool localLogin = true,
      int mediaServerType = 2,
    }) {
      return <String, Object?>{
        'initialized': initialized,
        'localLogin': localLogin,
        'applicationTitle': 'Home Seerr',
        'mediaServerType': mediaServerType,
      };
    }

    Map<String, Object?> buildUserPayload({
      int id = 42,
      String displayName = 'Alice',
      String username = 'alice',
      String? email = 'alice@example.com',
      int permissions = 32,
    }) {
      return <String, Object?>{
        'id': id,
        'displayName': displayName,
        'username': username,
        'jellyfinUsername': username,
        'email': email,
        'permissions': permissions,
      };
    }

    // Context: User signs in with Jellyfin credentials against a schemeless server URL containing a custom port and reverse-proxy subpath.
    // Expected result: Prepends https://, preserves /seerr subpath across status, public settings, and auth/jellyfin calls, and returns passwordless credentials with extracted connect.sid cookie.
    test(
      'authenticate_schemelessSubpathJellyfinLogin_resolvesSubpathAndExtractsCookie',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          final String requestUri = options.uri.toString();
          if (requestUri ==
              'https://media.example.com:5055/seerr/api/v1/status') {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: buildStatusPayload(version: '2.5.1'),
            );
          }
          if (requestUri ==
              'https://media.example.com:5055/seerr/api/v1/settings/public') {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: buildPublicSettingsPayload(),
            );
          }
          if (requestUri ==
              'https://media.example.com:5055/seerr/api/v1/auth/jellyfin') {
            expect(jsonBody, <String, Object?>{
              'username': 'alice',
              'password': 'secret-password',
            });
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: buildUserPayload(),
              headers: const <String, List<String>>{
                'set-cookie': <String>[
                  'connect.sid=s%3Ajellyfin-cookie-123; Path=/; HttpOnly; Secure',
                ],
              },
            );
          }
          fail('Unexpected request URI: $requestUri');
        });

        final DioSeerrConnectionService service = DioSeerrConnectionService(
          httpClientAdapter: adapter,
        );

        final ObjectResult<SeerrAuthenticationResult> result = await service
            .authenticate(
              const AuthenticateSeerrRequest(
                rawServerUrl: 'media.example.com:5055/seerr/',
                authMode: SeerrAuthMode.jellyfin,
                accountIdentifier: 'alice',
                password: 'secret-password',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(
          result.data!.credentials.serverUrl,
          'https://media.example.com:5055/seerr',
        );
        expect(result.data!.credentials.authMode, SeerrAuthMode.jellyfin);
        expect(result.data!.credentials.userId, '42');
        expect(result.data!.credentials.username, 'Alice');
        expect(
          result.data!.credentials.sessionCredential,
          'connect.sid=s%3Ajellyfin-cookie-123',
        );
        expect(result.data!.serverStatus.version, '2.5.1');
        expect(adapter.recordedRequests.length, 3);
      },
    );

    // Context: User supplies an explicit cleartext http:// URL when authenticating.
    // Expected result: Rejects immediately with ResultStatus.validationError and insecureHttpUrlRejected while issuing zero HTTP requests.
    test('authenticate_explicitHttpUrl_rejectsBeforeNetworkCall', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        fail('No HTTP call should be issued for cleartext http:// URLs.');
      });

      final DioSeerrConnectionService service = DioSeerrConnectionService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<SeerrAuthenticationResult> result = await service
          .authenticate(
            const AuthenticateSeerrRequest(
              rawServerUrl: 'http://seerr.example.com:5055',
              authMode: SeerrAuthMode.jellyfin,
              accountIdentifier: 'alice',
              password: 'secret-password',
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.validationError);
      expect(result.error?.code, OpenfinErrorCodes.insecureHttpUrlRejected);
      expect(adapter.recordedRequests, isEmpty);
    });

    // Context: User authenticates using local Seerr account mode against an initialized server with localLogin=true.
    // Expected result: Sends an email/password payload to api/v1/auth/local and returns credentials with authMode=local.
    test(
      'authenticate_localLoginSuccess_sendsEmailPayloadAndReturnsCredentials',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          if (options.uri.path.endsWith('/api/v1/status')) {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: buildStatusPayload(),
            );
          }
          if (options.uri.path.endsWith('/api/v1/settings/public')) {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: buildPublicSettingsPayload(),
            );
          }
          if (options.uri.path.endsWith('/api/v1/auth/local')) {
            expect(jsonBody, <String, Object?>{
              'email': 'alice@example.com',
              'password': 'local-password',
            });
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: buildUserPayload(id: 7, displayName: 'Alice Local'),
              headers: const <String, List<String>>{
                'set-cookie': <String>[
                  'connect.sid=s%3Alocal-cookie-777; Path=/; HttpOnly',
                ],
              },
            );
          }
          fail('Unexpected URI: ${options.uri}');
        });

        final DioSeerrConnectionService service = DioSeerrConnectionService(
          httpClientAdapter: adapter,
        );

        final ObjectResult<SeerrAuthenticationResult> result = await service
            .authenticate(
              const AuthenticateSeerrRequest(
                rawServerUrl: 'https://seerr.example.com',
                authMode: SeerrAuthMode.local,
                accountIdentifier: 'alice@example.com',
                password: 'local-password',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(result.data!.credentials.authMode, SeerrAuthMode.local);
        expect(result.data!.credentials.userId, '7');
        expect(
          result.data!.credentials.sessionCredential,
          'connect.sid=s%3Alocal-cookie-777',
        );
      },
    );

    // Context: Target Seerr server reports initialized=false from /api/v1/settings/public.
    // Expected result: Aborts before posting credentials and returns seerrServerNotInitialized failure.
    test('authenticate_uninitializedServer_returnsValidationError', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        if (options.uri.path.endsWith('/api/v1/status')) {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: buildStatusPayload(),
          );
        }
        if (options.uri.path.endsWith('/api/v1/settings/public')) {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: buildPublicSettingsPayload(initialized: false),
          );
        }
        fail('Credentials must not be posted when initialized=false.');
      });

      final DioSeerrConnectionService service = DioSeerrConnectionService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<SeerrAuthenticationResult> result = await service
          .authenticate(
            const AuthenticateSeerrRequest(
              rawServerUrl: 'https://seerr.example.com',
              authMode: SeerrAuthMode.jellyfin,
              accountIdentifier: 'alice',
              password: 'secret',
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.error?.code, OpenfinErrorCodes.seerrServerNotInitialized);
      expect(
        result.error?.localizationKey,
        OpenfinErrorLocalizationKeys.seerrServerNotInitialized,
      );
      expect(adapter.recordedRequests.length, 2);
    });

    // Context: User attempts local Seerr login when /api/v1/settings/public reports localLogin=false.
    // Expected result: Aborts before posting credentials and returns seerrLocalLoginDisabled failure.
    test('authenticate_localLoginDisabled_returnsValidationError', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        if (options.uri.path.endsWith('/api/v1/status')) {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: buildStatusPayload(),
          );
        }
        if (options.uri.path.endsWith('/api/v1/settings/public')) {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: buildPublicSettingsPayload(localLogin: false),
          );
        }
        fail('Credentials must not be posted when localLogin=false.');
      });

      final DioSeerrConnectionService service = DioSeerrConnectionService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<SeerrAuthenticationResult> result = await service
          .authenticate(
            const AuthenticateSeerrRequest(
              rawServerUrl: 'https://seerr.example.com',
              authMode: SeerrAuthMode.local,
              accountIdentifier: 'alice@example.com',
              password: 'secret',
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.error?.code, OpenfinErrorCodes.seerrLocalLoginDisabled);
      expect(
        result.error?.localizationKey,
        OpenfinErrorLocalizationKeys.seerrLocalLoginDisabled,
      );
      expect(adapter.recordedRequests.length, 2);
    });

    // Context: User attempts Jellyfin login on a Seerr instance explicitly configured for Plex (mediaServerType=1).
    // Expected result: Aborts before posting credentials and returns seerrJellyfinLoginUnavailable failure.
    test(
      'authenticate_nonJellyfinMediaServerType_returnsValidationError',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          if (options.uri.path.endsWith('/api/v1/status')) {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: buildStatusPayload(),
            );
          }
          if (options.uri.path.endsWith('/api/v1/settings/public')) {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: buildPublicSettingsPayload(mediaServerType: 1),
            );
          }
          fail(
            'Credentials must not be posted for non-Jellyfin media servers.',
          );
        });

        final DioSeerrConnectionService service = DioSeerrConnectionService(
          httpClientAdapter: adapter,
        );

        final ObjectResult<SeerrAuthenticationResult> result = await service
            .authenticate(
              const AuthenticateSeerrRequest(
                rawServerUrl: 'https://seerr.example.com',
                authMode: SeerrAuthMode.jellyfin,
                accountIdentifier: 'alice',
                password: 'secret',
              ),
            );

        expect(result.isFailure, isTrue);
        expect(
          result.error?.code,
          OpenfinErrorCodes.seerrJellyfinLoginUnavailable,
        );
        expect(
          result.error?.localizationKey,
          OpenfinErrorLocalizationKeys.seerrJellyfinLoginUnavailable,
        );
        expect(adapter.recordedRequests.length, 2);
      },
    );

    // Context: Seerr auth endpoint returns HTTP 200 without a usable connect.sid Set-Cookie header.
    // Expected result: Returns a failure with seerrMissingSessionCookie and does not produce credentials.
    test('authenticate_missingConnectSidOn200_returnsFailure', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        if (options.uri.path.endsWith('/api/v1/status')) {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: buildStatusPayload(),
          );
        }
        if (options.uri.path.endsWith('/api/v1/settings/public')) {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: buildPublicSettingsPayload(),
          );
        }
        if (options.uri.path.endsWith('/api/v1/auth/jellyfin')) {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: buildUserPayload(),
          );
        }
        fail('Unexpected URI: ${options.uri}');
      });

      final DioSeerrConnectionService service = DioSeerrConnectionService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<SeerrAuthenticationResult> result = await service
          .authenticate(
            const AuthenticateSeerrRequest(
              rawServerUrl: 'https://seerr.example.com',
              authMode: SeerrAuthMode.jellyfin,
              accountIdentifier: 'alice',
              password: 'secret',
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.error?.code, OpenfinErrorCodes.seerrMissingSessionCookie);
      expect(result.data, isNull);
    });

    // Context: validateSession is called with a valid persisted connect.sid cookie.
    // Expected result: Sends Cookie header to /api/v1/auth/me, fetches /api/v1/status, and returns userProfile and serverStatus.
    test('validateSession_validCookie_returnsUserProfileAndStatus', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        if (options.uri.path.endsWith('/api/v1/auth/me')) {
          expect(
            options.headers['Cookie'],
            'connect.sid=s%3Avalid-session-cookie',
          );
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: buildUserPayload(id: 99, displayName: 'Bob'),
          );
        }
        if (options.uri.path.endsWith('/api/v1/status')) {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: buildStatusPayload(version: '2.6.0'),
          );
        }
        fail('Unexpected URI: ${options.uri}');
      });

      final DioSeerrConnectionService service = DioSeerrConnectionService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<SeerrSessionValidationResult> result = await service
          .validateSession(
            const ValidateSeerrSessionRequest(
              serverUrl: 'https://seerr.example.com',
              sessionCredential: 'connect.sid=s%3Avalid-session-cookie',
            ),
          );

      expect(result.isSuccess, isTrue);
      expect(result.data!.userProfile.userId, '99');
      expect(result.data!.userProfile.username, 'Bob');
      expect(result.data!.serverStatus.version, '2.6.0');
    });

    // Context: /api/v1/auth/me rejects an expired connect.sid cookie with HTTP 401 while /api/v1/status runs in parallel.
    // Expected result: Auth failure takes strict precedence and returns ResultStatus.unauthorized with seerrSessionExpired.
    test('validateSession_expiredCookie401_returnsSessionExpired', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        if (options.uri.path.endsWith('/api/v1/auth/me')) {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 401,
            body: const <String, Object?>{'message': 'Unauthorized'},
          );
        }
        if (options.uri.path.endsWith('/api/v1/status')) {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: buildStatusPayload(version: '2.6.0'),
          );
        }
        fail('Unexpected URI: ${options.uri}');
      });

      final DioSeerrConnectionService service = DioSeerrConnectionService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<SeerrSessionValidationResult> result = await service
          .validateSession(
            const ValidateSeerrSessionRequest(
              serverUrl: 'https://seerr.example.com',
              sessionCredential: 'connect.sid=s%3Aexpired-cookie',
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.unauthorized);
      expect(result.error?.code, OpenfinErrorCodes.seerrSessionExpired);
      expect(
        adapter.recordedRequests.map((RequestOptions r) => r.uri.path),
        containsAll(<String>['/api/v1/auth/me', '/api/v1/status']),
      );
    });

    // Context: /api/v1/auth/me rejects an authenticated user with HTTP 403 Forbidden.
    // Expected result: Returns ResultStatus.unauthorized with seerrInsufficientPermissions instead of session expiry.
    test(
      'validateSession_forbidden403_returnsInsufficientPermissions',
      () async {
        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 403,
            body: const <String, Object?>{'message': 'Forbidden'},
          );
        });

        final DioSeerrConnectionService service = DioSeerrConnectionService(
          httpClientAdapter: adapter,
        );

        final ObjectResult<SeerrSessionValidationResult> result = await service
            .validateSession(
              const ValidateSeerrSessionRequest(
                serverUrl: 'https://seerr.example.com',
                sessionCredential: 'connect.sid=s%3Aforbidden-cookie',
              ),
            );

        expect(result.isFailure, isTrue);
        expect(result.status, ResultStatus.unauthorized);
        expect(
          result.error?.code,
          OpenfinErrorCodes.seerrInsufficientPermissions,
        );
      },
    );

    // Context: logout is invoked with a canonical server URL and active session cookie.
    // Expected result: Sends POST /api/v1/auth/logout with Cookie header and returns ActionResult.success.
    test('logout_sendsCookieHeaderAndReturnsSuccess', () async {
      final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
        RequestOptions options,
        Map<String, Object?>? jsonBody,
      ) async {
        expect(options.method, 'POST');
        expect(
          options.uri.toString(),
          'https://seerr.example.com/api/v1/auth/logout',
        );
        expect(options.headers['Cookie'], 'connect.sid=s%3Aactive-cookie');
        return StubSeerrHttpClientAdapter.jsonResponse(
          statusCode: 200,
          body: const <String, Object?>{'status': 'ok'},
        );
      });

      final DioSeerrConnectionService service = DioSeerrConnectionService(
        httpClientAdapter: adapter,
      );

      final ActionResult result = await service.logout(
        const LogoutSeerrRequest(
          serverUrl: 'https://seerr.example.com',
          sessionCredential: 'connect.sid=s%3Aactive-cookie',
        ),
      );

      expect(result.isSuccess, isTrue);
      expect(adapter.recordedRequests.length, 1);
    });

    // Context: probeServer dispatches /api/v1/status and /api/v1/settings/public simultaneously.
    // Expected result: Both preflight requests reach peak concurrency of 2 before completing and return combined probe metadata.
    test(
      'probeServer_parallelPreflight_dispatchesStatusAndPublicSettingsConcurrently',
      () async {
        final Completer<void> bothDispatched = Completer<void>();
        int activeRequests = 0;
        int peakConcurrency = 0;

        final StubSeerrHttpClientAdapter adapter = StubSeerrHttpClientAdapter((
          RequestOptions options,
          Map<String, Object?>? jsonBody,
        ) async {
          activeRequests += 1;
          if (activeRequests > peakConcurrency) {
            peakConcurrency = activeRequests;
          }
          if (activeRequests == 2 && !bothDispatched.isCompleted) {
            bothDispatched.complete();
          }
          await bothDispatched.future;
          if (options.uri.path.endsWith('/api/v1/status')) {
            return StubSeerrHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: buildStatusPayload(version: '2.7.0'),
            );
          }
          return StubSeerrHttpClientAdapter.jsonResponse(
            statusCode: 200,
            body: buildPublicSettingsPayload(),
          );
        });

        final DioSeerrConnectionService service = DioSeerrConnectionService(
          httpClientAdapter: adapter,
        );

        final ObjectResult<SeerrServerProbeResult> probeResult = await service
            .probeServer(
              const ProbeSeerrServerRequest(
                rawServerUrl: 'https://seerr.example.com',
              ),
            );

        expect(peakConcurrency, 2);
        expect(probeResult.isSuccess, isTrue);
        expect(probeResult.data?.serverStatus.version, '2.7.0');
        expect(probeResult.data?.publicSettings.isInitialized, isTrue);
      },
    );
  });
}
