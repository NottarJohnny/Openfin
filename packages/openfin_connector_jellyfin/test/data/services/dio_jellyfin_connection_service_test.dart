import 'dart:async';

import 'package:dio/dio.dart';
import 'package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../support/stub_jellyfin_http_client_adapter.dart';

void main() {
  group('DioJellyfinConnectionServiceTest', () {
    const Map<String, Object?> samplePublicSystemInfoJson = <String, Object?>{
      'Id': 'server-id-001',
      'ServerName': 'Living Room Jellyfin',
      'Version': '10.10.3',
      'ProductName': 'Jellyfin Server',
      'StartupWizardCompleted': true,
    };

    const Map<String, Object?> sampleUserJson = <String, Object?>{
      'Id': 'user-id-42',
      'Name': 'alice',
      'HasPassword': true,
      'Policy': <String, Object?>{'IsAdministrator': false},
    };

    // Context: User enters a Jellyfin server address without https://, with a custom port, subpath, and trailing slash.
    // Expected result: Normalizes to https:// and preserves the custom port and reverse-proxy subpath on GET System/Info/Public.
    test(
      'probeServer_omittedSchemeAndSubpath_prependsHttpsAndPreservesSubpath',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: samplePublicSystemInfoJson,
              );
            });
        final DioJellyfinConnectionService service =
            DioJellyfinConnectionService(httpClientAdapter: adapter);

        final ObjectResult<JellyfinPublicSystemInfo> result = await service
            .probeServer(
              const ProbeJellyfinServerRequest(
                rawServerUrl: '  media.example.com:8920/jellyfin/  ',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(adapter.recordedRequests.length, 1);
        expect(
          adapter.recordedRequests.single.uri.toString(),
          'https://media.example.com:8920/jellyfin/System/Info/Public',
        );
      },
    );

    // Context: User explicitly enters a cleartext http:// Jellyfin URL.
    // Expected result: Returns validationError with insecureHttpUrlRejected and performs zero HTTP requests.
    test(
      'probeServer_explicitHttpUrl_returnsInsecureHttpValidationError',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              throw StateError('Network must not be called for http:// URLs');
            });
        final DioJellyfinConnectionService service =
            DioJellyfinConnectionService(httpClientAdapter: adapter);

        final ObjectResult<JellyfinPublicSystemInfo> result = await service
            .probeServer(
              const ProbeJellyfinServerRequest(
                rawServerUrl: 'http://jellyfin.example.com',
              ),
            );

        expect(result.isFailure, isTrue);
        expect(result.status, ResultStatus.validationError);
        expect(result.error?.code, OpenfinErrorCodes.insecureHttpUrlRejected);
        expect(adapter.recordedRequests, isEmpty);
      },
    );

    // Context: Reachable Jellyfin server returns a valid System/Info/Public JSON payload.
    // Expected result: Maps and returns JellyfinPublicSystemInfo with serverId, serverName, version, and startup flag.
    test('probeServer_validResponse_returnsPublicSystemInfo', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
            return StubJellyfinHttpClientAdapter.jsonResponse(
              statusCode: 200,
              body: samplePublicSystemInfoJson,
            );
          });
      final DioJellyfinConnectionService service = DioJellyfinConnectionService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<JellyfinPublicSystemInfo> result = await service
          .probeServer(
            const ProbeJellyfinServerRequest(
              rawServerUrl: 'https://jellyfin.example.com',
            ),
          );

      expect(result.isSuccess, isTrue);
      expect(result.data?.serverId, 'server-id-001');
      expect(result.data?.serverName, 'Living Room Jellyfin');
      expect(result.data?.version, '10.10.3');
      expect(result.data?.productName, 'Jellyfin Server');
      expect(result.data?.isStartupWizardCompleted, isTrue);
    });

    // Context: Pre-flight GET System/Info/Public reports StartupWizardCompleted: false during sign-in.
    // Expected result: Fails fast with jellyfinServerNotInitialized and never transmits credentials to Users/AuthenticateByName.
    test(
      'authenticate_startupWizardIncomplete_failsFastWithoutSendingCredentials',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  ...samplePublicSystemInfoJson,
                  'StartupWizardCompleted': false,
                },
              );
            });
        final DioJellyfinConnectionService service =
            DioJellyfinConnectionService(httpClientAdapter: adapter);

        final ObjectResult<JellyfinAuthenticationResult> result = await service
            .authenticate(
              const AuthenticateJellyfinRequest(
                rawServerUrl: 'https://jellyfin.example.com',
                username: 'alice',
                password: 'secret-password',
                deviceId: 'device-uuid-001',
              ),
            );

        expect(result.isFailure, isTrue);
        expect(
          result.error?.code,
          OpenfinErrorCodes.jellyfinServerNotInitialized,
        );
        expect(adapter.recordedRequests.length, 1);
        expect(adapter.recordedRequests.single.uri.path, '/System/Info/Public');
      },
    );

    // Context: AuthenticateJellyfinRequest contains a blank username or empty password.
    // Expected result: Returns validationError with invalidServerCredentials and performs zero HTTP requests.
    test(
      'authenticate_blankPasswordOrUsername_returnsValidationError',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              throw StateError('Network must not be called for blank inputs');
            });
        final DioJellyfinConnectionService service =
            DioJellyfinConnectionService(httpClientAdapter: adapter);

        final ObjectResult<JellyfinAuthenticationResult> blankPasswordResult =
            await service.authenticate(
              const AuthenticateJellyfinRequest(
                rawServerUrl: 'https://jellyfin.example.com',
                username: 'alice',
                password: '',
                deviceId: 'device-uuid-001',
              ),
            );
        final ObjectResult<JellyfinAuthenticationResult> blankUsernameResult =
            await service.authenticate(
              const AuthenticateJellyfinRequest(
                rawServerUrl: 'https://jellyfin.example.com',
                username: '   ',
                password: 'secret-password',
                deviceId: 'device-uuid-001',
              ),
            );

        expect(blankPasswordResult.isFailure, isTrue);
        expect(blankPasswordResult.status, ResultStatus.validationError);
        expect(
          blankPasswordResult.error?.code,
          OpenfinErrorCodes.invalidServerCredentials,
        );

        expect(blankUsernameResult.isFailure, isTrue);
        expect(blankUsernameResult.status, ResultStatus.validationError);
        expect(
          blankUsernameResult.error?.code,
          OpenfinErrorCodes.invalidServerCredentials,
        );
        expect(adapter.recordedRequests, isEmpty);
      },
    );

    // Context: Server is initialized and POST Users/AuthenticateByName succeeds with AccessToken and User metadata.
    // Expected result: Sends sanitized MediaBrowser header (without Token) and returns passwordless JellyfinSessionCredentials.
    test(
      'authenticate_validCredentials_sendsMediaBrowserHeaderAndReturnsPasswordlessCredentials',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              if (options.uri.path.endsWith('/System/Info/Public')) {
                return StubJellyfinHttpClientAdapter.jsonResponse(
                  statusCode: 200,
                  body: samplePublicSystemInfoJson,
                );
              }
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  'AccessToken': 'jf-issued-token-999',
                  'ServerId': 'server-id-001',
                  'User': sampleUserJson,
                },
              );
            });
        final DioJellyfinConnectionService service =
            DioJellyfinConnectionService(httpClientAdapter: adapter);

        final ObjectResult<JellyfinAuthenticationResult> result = await service
            .authenticate(
              const AuthenticateJellyfinRequest(
                rawServerUrl: 'jellyfin.example.com/media/',
                username: 'alice',
                password: 'secret-password',
                deviceId: 'device-uuid-001',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(adapter.recordedRequests.length, 2);
        final RequestOptions authRequest = adapter.recordedRequests[1];
        expect(
          authRequest.uri.toString(),
          'https://jellyfin.example.com/media/Users/AuthenticateByName',
        );
        final String? authHeader =
            authRequest.headers['Authorization'] as String?;
        expect(authHeader, isNotNull);
        expect(authHeader, startsWith('MediaBrowser '));
        expect(authHeader, contains('Client="Openfin"'));
        expect(authHeader, contains('DeviceId="device-uuid-001"'));
        expect(authHeader, isNot(contains('Token=')));

        expect(adapter.recordedJsonBodies[1], <String, Object?>{
          'Username': 'alice',
          'Pw': 'secret-password',
        });

        final JellyfinSessionCredentials credentials = result.data!.credentials;
        expect(credentials.serverUrl, 'https://jellyfin.example.com/media');
        expect(credentials.serverId, 'server-id-001');
        expect(credentials.userId, 'user-id-42');
        expect(credentials.deviceId, 'device-uuid-001');
        expect(credentials.username, 'alice');
        expect(credentials.accessToken, 'jf-issued-token-999');
        expect(credentials.toString(), isNot(contains('secret-password')));
      },
    );

    // Context: POST Users/AuthenticateByName returns HTTP 200 but omits AccessToken.
    // Expected result: Returns failure with jellyfinMissingAccessToken.
    test(
      'authenticate_missingAccessToken_returnsMissingTokenFailure',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              if (options.uri.path.endsWith('/System/Info/Public')) {
                return StubJellyfinHttpClientAdapter.jsonResponse(
                  statusCode: 200,
                  body: samplePublicSystemInfoJson,
                );
              }
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: <String, Object?>{
                  'AccessToken': '',
                  'ServerId': 'server-id-001',
                  'User': sampleUserJson,
                },
              );
            });
        final DioJellyfinConnectionService service =
            DioJellyfinConnectionService(httpClientAdapter: adapter);

        final ObjectResult<JellyfinAuthenticationResult> result = await service
            .authenticate(
              const AuthenticateJellyfinRequest(
                rawServerUrl: 'https://jellyfin.example.com',
                username: 'alice',
                password: 'secret-password',
                deviceId: 'device-uuid-001',
              ),
            );

        expect(result.isFailure, isTrue);
        expect(
          result.error?.code,
          OpenfinErrorCodes.jellyfinMissingAccessToken,
        );
      },
    );

    // Context: POST Users/AuthenticateByName returns HTTP 401 Unauthorized.
    // Expected result: Returns unauthorized failure with jellyfinInvalidCredentials.
    test('authenticate_http401_returnsInvalidCredentials', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
            if (options.uri.path.endsWith('/System/Info/Public')) {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: samplePublicSystemInfoJson,
              );
            }
            return StubJellyfinHttpClientAdapter.emptyResponse(statusCode: 401);
          });
      final DioJellyfinConnectionService service = DioJellyfinConnectionService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<JellyfinAuthenticationResult> result = await service
          .authenticate(
            const AuthenticateJellyfinRequest(
              rawServerUrl: 'https://jellyfin.example.com',
              username: 'alice',
              password: 'wrong-password',
              deviceId: 'device-uuid-001',
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.unauthorized);
      expect(result.error?.code, OpenfinErrorCodes.jellyfinInvalidCredentials);
    });

    // Context: Validating a persisted Jellyfin session with a valid access token.
    // Expected result: Calls GET Users/Me first with MediaBrowser Token header, then GET System/Info/Public, and returns both profiles.
    test(
      'validateSession_validToken_callsUsersMeThenPublicInfoWithTokenHeader',
      () async {
        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              if (options.uri.path.endsWith('/Users/Me')) {
                return StubJellyfinHttpClientAdapter.jsonResponse(
                  statusCode: 200,
                  body: sampleUserJson,
                );
              }
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: samplePublicSystemInfoJson,
              );
            });
        final DioJellyfinConnectionService service =
            DioJellyfinConnectionService(httpClientAdapter: adapter);

        final ObjectResult<JellyfinSessionValidationResult> result =
            await service.validateSession(
              const ValidateJellyfinSessionRequest(
                serverUrl: 'https://jellyfin.example.com/media',
                accessToken: 'jf-token-valid',
                deviceId: 'device-uuid-001',
              ),
            );

        expect(result.isSuccess, isTrue);
        expect(adapter.recordedRequests.length, 2);
        expect(
          adapter.recordedRequests[0].uri.toString(),
          'https://jellyfin.example.com/media/Users/Me',
        );
        expect(
          adapter.recordedRequests[0].headers['Authorization'],
          contains('Token="jf-token-valid"'),
        );
        expect(
          adapter.recordedRequests[1].uri.toString(),
          'https://jellyfin.example.com/media/System/Info/Public',
        );
        expect(result.data?.userProfile.username, 'alice');
        expect(result.data?.serverInfo.serverName, 'Living Room Jellyfin');
      },
    );

    // Context: GET Users/Me returns HTTP 401 Unauthorized for an expired or revoked token while GET System/Info/Public runs in parallel.
    // Expected result: Auth failure takes strict precedence and returns jellyfinSessionExpired.
    test('validateSession_http401_returnsSessionExpired', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
            if (options.uri.path.endsWith('/System/Info/Public')) {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: samplePublicSystemInfoJson,
              );
            }
            return StubJellyfinHttpClientAdapter.emptyResponse(statusCode: 401);
          });
      final DioJellyfinConnectionService service = DioJellyfinConnectionService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<JellyfinSessionValidationResult> result = await service
          .validateSession(
            const ValidateJellyfinSessionRequest(
              serverUrl: 'https://jellyfin.example.com',
              accessToken: 'expired-token',
              deviceId: 'device-uuid-001',
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.unauthorized);
      expect(result.error?.code, OpenfinErrorCodes.jellyfinSessionExpired);
      expect(
        adapter.recordedRequests.map((RequestOptions r) => r.uri.path),
        containsAll(<String>['/Users/Me', '/System/Info/Public']),
      );
    });

    // Context: GET Users/Me returns HTTP 403 Forbidden for a disabled or restricted account while GET System/Info/Public runs in parallel.
    // Expected result: Auth failure takes strict precedence and returns jellyfinInsufficientPermissions.
    test('validateSession_http403_returnsInsufficientPermissions', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
            if (options.uri.path.endsWith('/System/Info/Public')) {
              return StubJellyfinHttpClientAdapter.jsonResponse(
                statusCode: 200,
                body: samplePublicSystemInfoJson,
              );
            }
            return StubJellyfinHttpClientAdapter.emptyResponse(statusCode: 403);
          });
      final DioJellyfinConnectionService service = DioJellyfinConnectionService(
        httpClientAdapter: adapter,
      );

      final ObjectResult<JellyfinSessionValidationResult> result = await service
          .validateSession(
            const ValidateJellyfinSessionRequest(
              serverUrl: 'https://jellyfin.example.com',
              accessToken: 'restricted-token',
              deviceId: 'device-uuid-001',
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.unauthorized);
      expect(
        result.error?.code,
        OpenfinErrorCodes.jellyfinInsufficientPermissions,
      );
      expect(
        adapter.recordedRequests.map((RequestOptions r) => r.uri.path),
        containsAll(<String>['/Users/Me', '/System/Info/Public']),
      );
    });

    // Context: Logging out an active Jellyfin session.
    // Expected result: Issues POST Sessions/Logout with MediaBrowser Token header and returns ActionResult.success.
    test('logout_validToken_postsSessionsLogoutWithTokenHeader', () async {
      final StubJellyfinHttpClientAdapter adapter =
          StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
            return StubJellyfinHttpClientAdapter.emptyResponse(statusCode: 204);
          });
      final DioJellyfinConnectionService service = DioJellyfinConnectionService(
        httpClientAdapter: adapter,
      );

      final ActionResult result = await service.logout(
        const LogoutJellyfinRequest(
          serverUrl: 'https://jellyfin.example.com/media',
          accessToken: 'jf-logout-token',
          deviceId: 'device-uuid-001',
        ),
      );

      expect(result.isSuccess, isTrue);
      expect(adapter.recordedRequests.length, 1);
      final RequestOptions logoutRequest = adapter.recordedRequests.single;
      expect(logoutRequest.method, 'POST');
      expect(
        logoutRequest.uri.toString(),
        'https://jellyfin.example.com/media/Sessions/Logout',
      );
      expect(
        logoutRequest.headers['Authorization'],
        contains('Token="jf-logout-token"'),
      );
    });

    // Context: validateSession runs while Users/Me fails with HTTP 401 and System/Info/Public fails concurrently with HTTP 500.
    // Expected result: Both requests start in parallel before either completes, and Users/Me 401 takes strict precedence over the 500 error.
    test(
      'validateSession_parallelDispatchWith401And500_runsInParallelAndPrioritizes401',
      () async {
        final Completer<void> bothDispatched = Completer<void>();
        int activeRequests = 0;
        int peakConcurrency = 0;

        final StubJellyfinHttpClientAdapter adapter =
            StubJellyfinHttpClientAdapter((RequestOptions options, _) async {
              activeRequests += 1;
              if (activeRequests > peakConcurrency) {
                peakConcurrency = activeRequests;
              }
              if (activeRequests == 2 && !bothDispatched.isCompleted) {
                bothDispatched.complete();
              }
              await bothDispatched.future;
              if (options.uri.path.endsWith('/Users/Me')) {
                return StubJellyfinHttpClientAdapter.emptyResponse(
                  statusCode: 401,
                );
              }
              return StubJellyfinHttpClientAdapter.emptyResponse(
                statusCode: 500,
              );
            });
        final DioJellyfinConnectionService service =
            DioJellyfinConnectionService(httpClientAdapter: adapter);

        final ObjectResult<JellyfinSessionValidationResult> result =
            await service.validateSession(
              const ValidateJellyfinSessionRequest(
                serverUrl: 'https://jellyfin.example.com',
                accessToken: 'expired-token',
                deviceId: 'device-uuid-001',
              ),
            );

        expect(peakConcurrency, 2);
        expect(result.isFailure, isTrue);
        expect(result.status, ResultStatus.unauthorized);
        expect(result.error?.code, OpenfinErrorCodes.jellyfinSessionExpired);
      },
    );
  });
}
