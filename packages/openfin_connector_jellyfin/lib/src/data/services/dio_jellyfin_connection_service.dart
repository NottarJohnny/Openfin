import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/jellyfin_http_client_config.dart';
import '../client/jellyfin_api_paths.dart';
import '../client/jellyfin_authorization_header_builder.dart';
import '../client/jellyfin_dio_client_factory.dart';
import '../client/jellyfin_dio_error_mapper.dart';
import '../dtos/jellyfin_authenticate_response_dto.dart';
import '../dtos/jellyfin_public_system_info_dto.dart';
import '../dtos/jellyfin_quick_connect_result_dto.dart';
import '../dtos/jellyfin_user_dto.dart';
import '../mappers/jellyfin_public_system_info_mapper.dart';
import '../mappers/jellyfin_quick_connect_mapper.dart';
import '../mappers/jellyfin_user_mapper.dart';

/// `dio`-backed implementation of [JellyfinConnectionService] targeting
/// Jellyfin REST APIs over mandatory HTTPS.
///
/// ### Key Invariants
/// - **HTTPS-only**: Rejects explicit cleartext `http://` and malformed URLs
///   before creating any HTTP client or performing network I/O.
/// - **Reverse-Proxy Subpath Safe**: Normalizes user URLs and executes strictly
///   relative paths (`System/Info/Public`, `Users/AuthenticateByName`,
///   `Users/Me`, `Sessions/Logout`) against a trailing-slash
///   `BaseOptions.baseUrl`.
/// - **Passwordless Outputs**: Never stores, returns, or logs raw user
///   passwords; only the server-issued `AccessToken` and account/device
///   identifiers are returned in [JellyfinSessionCredentials].
final class DioJellyfinConnectionService implements JellyfinConnectionService {
  /// Creates a [DioJellyfinConnectionService] with optional [clientConfig] and
  /// an injectable [httpClientAdapter] for deterministic unit testing.
  DioJellyfinConnectionService({
    JellyfinHttpClientConfig clientConfig = const JellyfinHttpClientConfig(),
    HttpClientAdapter? httpClientAdapter,
  }) : _clientConfig = clientConfig,
       _clientFactory = JellyfinDioClientFactory(
         clientConfig: clientConfig,
         httpClientAdapter: httpClientAdapter,
       );

  static const String _authorizationHeaderName = 'Authorization';
  static const int _httpUnauthorized = 401;
  static const int _httpForbidden = 403;
  static const int _httpNotFound = 404;

  final JellyfinHttpClientConfig _clientConfig;
  final JellyfinDioClientFactory _clientFactory;

  @override
  Future<ObjectResult<JellyfinPublicSystemInfo>> probeServer(
    ProbeJellyfinServerRequest request,
  ) async {
    final ({String? normalizedUrl, OpenfinError? validationError})
    urlValidation = _validateUserInputServerUrl(request.rawServerUrl);
    if (urlValidation.validationError != null ||
        urlValidation.normalizedUrl == null) {
      return ObjectResult<JellyfinPublicSystemInfo>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: urlValidation.validationError!,
      );
    }

    final String canonicalServerUrl = urlValidation.normalizedUrl!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      final JellyfinPublicSystemInfo publicInfo = await _fetchPublicSystemInfo(
        dioClient,
      );
      return ObjectResult<JellyfinPublicSystemInfo>.success(
        actionType: request.actionType,
        data: publicInfo,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return ObjectResult<JellyfinPublicSystemInfo>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinPublicSystemInfo>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<ObjectResult<JellyfinAuthenticationResult>> authenticate(
    AuthenticateJellyfinRequest request,
  ) async {
    final ({String? normalizedUrl, OpenfinError? validationError})
    urlValidation = _validateUserInputServerUrl(request.rawServerUrl);
    if (urlValidation.validationError != null ||
        urlValidation.normalizedUrl == null) {
      return ObjectResult<JellyfinAuthenticationResult>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: urlValidation.validationError!,
      );
    }

    final String trimmedUsername = request.username.trim();
    final String trimmedDeviceId = request.deviceId.trim();
    if (trimmedUsername.isEmpty ||
        request.password.isEmpty ||
        trimmedDeviceId.isEmpty) {
      return ObjectResult<JellyfinAuthenticationResult>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Jellyfin authentication requires non-empty username, password, '
              'and deviceId.',
        ),
      );
    }

    final String canonicalServerUrl = urlValidation.normalizedUrl!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      // Step 1: Pre-flight probe `GET System/Info/Public` before transmitting
      // credentials so unreachable hosts, non-Jellyfin endpoints, or
      // uninitialized servers (`StartupWizardCompleted: false`) fail fast
      // without exposing the user's password over the wire.
      final JellyfinPublicSystemInfo serverInfo = await _fetchPublicSystemInfo(
        dioClient,
      );

      if (!serverInfo.isStartupWizardCompleted) {
        return ObjectResult<JellyfinAuthenticationResult>.failure(
          actionType: request.actionType,
          error: const OpenfinError(
            code: OpenfinErrorCodes.jellyfinServerNotInitialized,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinServerNotInitialized,
            technicalMessage:
                'Target Jellyfin server reported StartupWizardCompleted=false '
                'and has not completed initial setup.',
          ),
        );
      }

      // Step 2: Submit credentials to `POST Users/AuthenticateByName` with a
      // sanitized `MediaBrowser` authorization header (omitting `Token`).
      final String authorizationHeader =
          JellyfinAuthorizationHeaderBuilder.buildHeader(
            clientName: _clientConfig.clientName,
            deviceName: _clientConfig.deviceName,
            deviceId: trimmedDeviceId,
            clientVersion: _clientConfig.clientVersion,
          );

      final Response<Object?> authResponse = await dioClient.post<Object?>(
        JellyfinApiPaths.authenticateByName,
        data: <String, String>{
          'Username': trimmedUsername,
          'Pw': request.password,
        },
        options: Options(
          headers: <String, Object?>{
            _authorizationHeaderName: authorizationHeader,
          },
        ),
      );

      // Step 3: Validate the response DTO and enforce a non-empty `AccessToken`
      // so we never persist an unusable session in the encrypted vault.
      final JellyfinAuthenticateResponseDto authDto =
          JellyfinAuthenticateResponseDto.fromJson(authResponse.data);
      final String? accessToken = authDto.accessToken;
      if (accessToken == null || accessToken.isEmpty) {
        return ObjectResult<JellyfinAuthenticationResult>.failure(
          actionType: request.actionType,
          error: const OpenfinError(
            code: OpenfinErrorCodes.jellyfinMissingAccessToken,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinMissingAccessToken,
            technicalMessage:
                'Jellyfin sign-in succeeded without returning a non-empty '
                'AccessToken.',
          ),
        );
      }

      // Step 4: Map user profile and assemble passwordless vault credentials.
      final JellyfinUserProfile userProfile = JellyfinUserMapper.toDomain(
        authDto.user,
        fallbackUsername: trimmedUsername,
      );
      final String resolvedServerId = authDto.serverId ?? serverInfo.serverId;

      final JellyfinSessionCredentials credentials = JellyfinSessionCredentials(
        serverUrl: canonicalServerUrl,
        serverId: resolvedServerId,
        userId: userProfile.userId,
        deviceId: trimmedDeviceId,
        username: userProfile.username,
        accessToken: accessToken,
      );

      return ObjectResult<JellyfinAuthenticationResult>.success(
        actionType: request.actionType,
        data: JellyfinAuthenticationResult(
          credentials: credentials,
          serverInfo: serverInfo,
          userProfile: userProfile,
        ),
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: true,
            stackTrace: stackTrace,
          );
      return ObjectResult<JellyfinAuthenticationResult>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinAuthenticationResult>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<ObjectResult<JellyfinQuickConnectInitiation>> initiateQuickConnect(
    InitiateJellyfinQuickConnectRequest request,
  ) async {
    final ({String? normalizedUrl, OpenfinError? validationError})
    urlValidation = _validateUserInputServerUrl(request.rawServerUrl);
    if (urlValidation.validationError != null ||
        urlValidation.normalizedUrl == null) {
      return ObjectResult<JellyfinQuickConnectInitiation>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: urlValidation.validationError!,
      );
    }

    final String trimmedDeviceId = request.deviceId.trim();
    if (trimmedDeviceId.isEmpty) {
      return ObjectResult<JellyfinQuickConnectInitiation>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Jellyfin Quick Connect initiation requires a non-empty '
              'deviceId.',
        ),
      );
    }

    final String canonicalServerUrl = urlValidation.normalizedUrl!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    final String authorizationHeader =
        JellyfinAuthorizationHeaderBuilder.buildHeader(
          clientName: _clientConfig.clientName,
          deviceName: _clientConfig.deviceName,
          deviceId: trimmedDeviceId,
          clientVersion: _clientConfig.clientVersion,
        );

    // Step 1: Isolate `GET System/Info/Public` so mistyped reverse-proxy
    // subpaths (`404`) or proxy auth errors (`401`/`403`) surface standard
    // server reachability/response errors instead of falsely reporting Quick
    // Connect as disabled.
    final JellyfinPublicSystemInfo serverInfo;
    try {
      serverInfo = await _fetchPublicSystemInfo(dioClient);
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return ObjectResult<JellyfinQuickConnectInitiation>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinQuickConnectInitiation>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }

    if (!serverInfo.isStartupWizardCompleted) {
      return ObjectResult<JellyfinQuickConnectInitiation>.failure(
        actionType: request.actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.jellyfinServerNotInitialized,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinServerNotInitialized,
          technicalMessage:
              'Target Jellyfin server reported StartupWizardCompleted=false '
              'and has not completed initial setup.',
        ),
      );
    }

    try {
      // Step 2: Explicitly probe `GET QuickConnect/Enabled` so servers with
      // Quick Connect turned off surface a clear localized fallback notice.
      final bool isQuickConnectEnabled = await _probeQuickConnectEnabled(
        dioClient,
        authorizationHeader,
      );
      if (!isQuickConnectEnabled) {
        return ObjectResult<JellyfinQuickConnectInitiation>.failure(
          actionType: request.actionType,
          error: _buildQuickConnectDisabledError(),
        );
      }

      // Step 3: Initiate the pairing session using a relative path so any
      // reverse-proxy subpath (e.g. `/jellyfin/`) is preserved intact.
      final Response<Object?> initiateResponse = await dioClient.post<Object?>(
        JellyfinApiPaths.quickConnectInitiate,
        options: Options(
          headers: <String, Object?>{
            _authorizationHeaderName: authorizationHeader,
          },
        ),
      );
      final JellyfinQuickConnectResultDto resultDto =
          JellyfinQuickConnectResultDto.fromJson(initiateResponse.data);

      return ObjectResult<JellyfinQuickConnectInitiation>.success(
        actionType: request.actionType,
        data: JellyfinQuickConnectMapper.toInitiation(
          resultDto,
          serverInfo: serverInfo,
        ),
      );
    } on DioException catch (dioException, stackTrace) {
      final int? statusCode = dioException.response?.statusCode;
      if (statusCode == _httpUnauthorized ||
          statusCode == _httpForbidden ||
          statusCode == _httpNotFound) {
        return ObjectResult<JellyfinQuickConnectInitiation>.failure(
          actionType: request.actionType,
          error: _buildQuickConnectDisabledError(
            cause: dioException,
            stackTrace: stackTrace,
          ),
        );
      }
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return ObjectResult<JellyfinQuickConnectInitiation>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinQuickConnectInitiation>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<ObjectResult<JellyfinQuickConnectPollState>> pollQuickConnect(
    PollJellyfinQuickConnectRequest request,
  ) async {
    final ({String? normalizedUrl, OpenfinError? validationError})
    urlValidation = _validateUserInputServerUrl(request.rawServerUrl);
    if (urlValidation.validationError != null ||
        urlValidation.normalizedUrl == null) {
      return ObjectResult<JellyfinQuickConnectPollState>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: urlValidation.validationError!,
      );
    }

    final String trimmedSecret = request.secret.trim();
    final String trimmedDeviceId = request.deviceId.trim();
    if (trimmedSecret.isEmpty || trimmedDeviceId.isEmpty) {
      return ObjectResult<JellyfinQuickConnectPollState>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Jellyfin Quick Connect polling requires non-empty secret and '
              'deviceId.',
        ),
      );
    }

    final String canonicalServerUrl = urlValidation.normalizedUrl!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    final String authorizationHeader =
        JellyfinAuthorizationHeaderBuilder.buildHeader(
          clientName: _clientConfig.clientName,
          deviceName: _clientConfig.deviceName,
          deviceId: trimmedDeviceId,
          clientVersion: _clientConfig.clientVersion,
        );

    try {
      final Response<Object?> pollResponse = await dioClient.get<Object?>(
        JellyfinApiPaths.quickConnectConnect,
        queryParameters: <String, Object?>{'secret': trimmedSecret},
        options: Options(
          headers: <String, Object?>{
            _authorizationHeaderName: authorizationHeader,
          },
        ),
      );
      final JellyfinQuickConnectResultDto resultDto =
          JellyfinQuickConnectResultDto.fromJson(pollResponse.data);
      return ObjectResult<JellyfinQuickConnectPollState>.success(
        actionType: request.actionType,
        data: JellyfinQuickConnectMapper.toPollState(resultDto),
      );
    } on DioException catch (dioException, stackTrace) {
      final int? statusCode = dioException.response?.statusCode;
      if (statusCode == _httpNotFound) {
        return ObjectResult<JellyfinQuickConnectPollState>.failure(
          actionType: request.actionType,
          status: ResultStatus.notFound,
          error: OpenfinError(
            code: OpenfinErrorCodes.jellyfinQuickConnectExpired,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinQuickConnectExpired,
            technicalMessage:
                'Jellyfin Quick Connect code expired on the server (HTTP 404).',
            cause: dioException,
            stackTrace: stackTrace,
          ),
        );
      }
      if (statusCode == _httpUnauthorized || statusCode == _httpForbidden) {
        return ObjectResult<JellyfinQuickConnectPollState>.failure(
          actionType: request.actionType,
          error: _buildQuickConnectDisabledError(
            cause: dioException,
            stackTrace: stackTrace,
          ),
        );
      }
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return ObjectResult<JellyfinQuickConnectPollState>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinQuickConnectPollState>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<ObjectResult<JellyfinAuthenticationResult>>
  authenticateWithQuickConnect(
    AuthenticateJellyfinQuickConnectRequest request,
  ) async {
    final ({String? normalizedUrl, OpenfinError? validationError})
    urlValidation = _validateUserInputServerUrl(request.rawServerUrl);
    if (urlValidation.validationError != null ||
        urlValidation.normalizedUrl == null) {
      return ObjectResult<JellyfinAuthenticationResult>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: urlValidation.validationError!,
      );
    }

    final String trimmedSecret = request.secret.trim();
    final String trimmedDeviceId = request.deviceId.trim();
    if (trimmedSecret.isEmpty || trimmedDeviceId.isEmpty) {
      return ObjectResult<JellyfinAuthenticationResult>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Jellyfin Quick Connect authentication requires non-empty secret '
              'and deviceId.',
        ),
      );
    }

    final String canonicalServerUrl = urlValidation.normalizedUrl!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    final String authorizationHeader =
        JellyfinAuthorizationHeaderBuilder.buildHeader(
          clientName: _clientConfig.clientName,
          deviceName: _clientConfig.deviceName,
          deviceId: trimmedDeviceId,
          clientVersion: _clientConfig.clientVersion,
        );

    // Step 1: Isolate `GET System/Info/Public` so server reachability or proxy
    // errors are not misclassified as Quick Connect secret expiry/rejection.
    final JellyfinPublicSystemInfo serverInfo;
    try {
      serverInfo = await _fetchPublicSystemInfo(dioClient);
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return ObjectResult<JellyfinAuthenticationResult>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinAuthenticationResult>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }

    if (!serverInfo.isStartupWizardCompleted) {
      return ObjectResult<JellyfinAuthenticationResult>.failure(
        actionType: request.actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.jellyfinServerNotInitialized,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinServerNotInitialized,
          technicalMessage:
              'Target Jellyfin server reported StartupWizardCompleted=false '
              'and has not completed initial setup.',
        ),
      );
    }

    try {
      final Response<Object?> authResponse = await dioClient.post<Object?>(
        JellyfinApiPaths.authenticateWithQuickConnect,
        data: <String, String>{'Secret': trimmedSecret},
        options: Options(
          headers: <String, Object?>{
            _authorizationHeaderName: authorizationHeader,
          },
        ),
      );

      final JellyfinAuthenticateResponseDto authDto =
          JellyfinAuthenticateResponseDto.fromJson(authResponse.data);
      final String? accessToken = authDto.accessToken;
      if (accessToken == null || accessToken.isEmpty) {
        return ObjectResult<JellyfinAuthenticationResult>.failure(
          actionType: request.actionType,
          error: const OpenfinError(
            code: OpenfinErrorCodes.jellyfinMissingAccessToken,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinMissingAccessToken,
            technicalMessage:
                'Jellyfin Quick Connect sign-in succeeded without returning a '
                'non-empty AccessToken.',
          ),
        );
      }

      final JellyfinUserProfile userProfile = JellyfinUserMapper.toDomain(
        authDto.user,
      );
      final String resolvedServerId = authDto.serverId ?? serverInfo.serverId;
      final JellyfinSessionCredentials credentials = JellyfinSessionCredentials(
        serverUrl: canonicalServerUrl,
        serverId: resolvedServerId,
        userId: userProfile.userId,
        deviceId: trimmedDeviceId,
        username: userProfile.username,
        accessToken: accessToken,
      );

      return ObjectResult<JellyfinAuthenticationResult>.success(
        actionType: request.actionType,
        data: JellyfinAuthenticationResult(
          credentials: credentials,
          serverInfo: serverInfo,
          userProfile: userProfile,
        ),
      );
    } on DioException catch (dioException, stackTrace) {
      final int? statusCode = dioException.response?.statusCode;
      if (statusCode == _httpNotFound) {
        return ObjectResult<JellyfinAuthenticationResult>.failure(
          actionType: request.actionType,
          status: ResultStatus.notFound,
          error: OpenfinError(
            code: OpenfinErrorCodes.jellyfinQuickConnectExpired,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinQuickConnectExpired,
            technicalMessage:
                'Jellyfin Quick Connect secret expired prior to token '
                'exchange (HTTP 404).',
            cause: dioException,
            stackTrace: stackTrace,
          ),
        );
      }
      if (statusCode == _httpUnauthorized) {
        return ObjectResult<JellyfinAuthenticationResult>.failure(
          actionType: request.actionType,
          status: ResultStatus.unauthorized,
          error: OpenfinError(
            code: OpenfinErrorCodes.jellyfinQuickConnectFailed,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinQuickConnectFailed,
            technicalMessage:
                'Jellyfin rejected the Quick Connect secret during token '
                'exchange (HTTP 401).',
            cause: dioException,
            stackTrace: stackTrace,
          ),
        );
      }
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return ObjectResult<JellyfinAuthenticationResult>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinAuthenticationResult>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<ObjectResult<JellyfinSessionValidationResult>> validateSession(
    ValidateJellyfinSessionRequest request,
  ) async {
    final String? canonicalServerUrl =
        OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(request.serverUrl);
    if (canonicalServerUrl == null) {
      return ObjectResult<JellyfinSessionValidationResult>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
          technicalMessage:
              'Persisted Jellyfin server URL is not a valid canonical HTTPS '
              'or verified loopback wire URL.',
        ),
      );
    }

    final String trimmedAccessToken = request.accessToken.trim();
    final String trimmedDeviceId = request.deviceId.trim();
    if (trimmedAccessToken.isEmpty || trimmedDeviceId.isEmpty) {
      return ObjectResult<JellyfinSessionValidationResult>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Jellyfin session validation requires non-empty accessToken and '
              'deviceId.',
        ),
      );
    }

    final String authorizationHeader =
        JellyfinAuthorizationHeaderBuilder.buildHeader(
          clientName: _clientConfig.clientName,
          deviceName: _clientConfig.deviceName,
          deviceId: trimmedDeviceId,
          clientVersion: _clientConfig.clientVersion,
          accessToken: trimmedAccessToken,
        );

    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      // WHY: Dispatch `GET Users/Me` and `GET System/Info/Public` in parallel
      // to cut startup/reconnection validation latency in half over mobile/VPN
      // links, while capturing both futures so neither can leak an unhandled
      // async error and inspecting `Users/Me` first so `401`/`403` auth errors
      // strictly take precedence over secondary public-info failures.
      final Future<
        ({JellyfinUserProfile? value, Object? error, StackTrace? stackTrace})
      >
      userFuture = _captureFuture<JellyfinUserProfile>(
        _fetchCurrentUserProfile(dioClient, authorizationHeader),
      );
      final Future<
        ({
          JellyfinPublicSystemInfo? value,
          Object? error,
          StackTrace? stackTrace,
        })
      >
      serverInfoFuture = _captureFuture<JellyfinPublicSystemInfo>(
        _fetchPublicSystemInfo(dioClient),
      );

      final ({
        JellyfinUserProfile? value,
        Object? error,
        StackTrace? stackTrace,
      })
      userOutcome = await userFuture;
      final ({
        JellyfinPublicSystemInfo? value,
        Object? error,
        StackTrace? stackTrace,
      })
      serverInfoOutcome = await serverInfoFuture;

      if (userOutcome.error != null) {
        Error.throwWithStackTrace(
          userOutcome.error!,
          userOutcome.stackTrace ?? StackTrace.current,
        );
      }
      if (serverInfoOutcome.error != null) {
        Error.throwWithStackTrace(
          serverInfoOutcome.error!,
          serverInfoOutcome.stackTrace ?? StackTrace.current,
        );
      }

      return ObjectResult<JellyfinSessionValidationResult>.success(
        actionType: request.actionType,
        data: JellyfinSessionValidationResult(
          serverInfo: serverInfoOutcome.value!,
          userProfile: userOutcome.value!,
        ),
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return ObjectResult<JellyfinSessionValidationResult>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinSessionValidationResult>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<ActionResult> logout(LogoutJellyfinRequest request) async {
    final String? canonicalServerUrl =
        OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(request.serverUrl);
    if (canonicalServerUrl == null) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
          technicalMessage:
              'Logout target Jellyfin server URL is not a valid HTTPS or '
              'verified loopback wire URL.',
        ),
      );
    }

    final String trimmedAccessToken = request.accessToken.trim();
    final String trimmedDeviceId = request.deviceId.trim();
    if (trimmedAccessToken.isEmpty || trimmedDeviceId.isEmpty) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Jellyfin logout requires non-empty accessToken and deviceId.',
        ),
      );
    }

    final String authorizationHeader =
        JellyfinAuthorizationHeaderBuilder.buildHeader(
          clientName: _clientConfig.clientName,
          deviceName: _clientConfig.deviceName,
          deviceId: trimmedDeviceId,
          clientVersion: _clientConfig.clientVersion,
          accessToken: trimmedAccessToken,
        );

    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      await dioClient.post<Object?>(
        JellyfinApiPaths.logout,
        options: Options(
          headers: <String, Object?>{
            _authorizationHeaderName: authorizationHeader,
          },
        ),
      );
      return ActionResult.success(actionType: request.actionType);
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return ActionResult.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    }
  }

  /// Releases any owned pooled HTTP adapter without touching an externally
  /// injected shared adapter.
  void close({bool force = false}) {
    _clientFactory.close(force: force);
  }

  Future<JellyfinUserProfile> _fetchCurrentUserProfile(
    Dio dioClient,
    String authorizationHeader,
  ) async {
    final Response<Object?> userResponse = await dioClient.get<Object?>(
      JellyfinApiPaths.currentUser,
      options: Options(
        headers: <String, Object?>{
          _authorizationHeaderName: authorizationHeader,
        },
      ),
    );
    final JellyfinUserDto userDto = JellyfinUserDto.fromJson(userResponse.data);
    return JellyfinUserMapper.toDomain(userDto);
  }

  Future<({T? value, Object? error, StackTrace? stackTrace})> _captureFuture<T>(
    Future<T> future,
  ) async {
    try {
      return (value: await future, error: null, stackTrace: null);
    } on Object catch (caughtError, stackTrace) {
      return (value: null, error: caughtError, stackTrace: stackTrace);
    }
  }

  Future<bool> _probeQuickConnectEnabled(
    Dio dioClient,
    String authorizationHeader,
  ) async {
    final Response<Object?> response = await dioClient.get<Object?>(
      JellyfinApiPaths.quickConnectEnabled,
      options: Options(
        headers: <String, Object?>{
          _authorizationHeaderName: authorizationHeader,
        },
      ),
    );
    final Object? payload = response.data;
    if (payload is bool) {
      return payload;
    }
    if (payload is String) {
      final String normalized = payload.trim().toLowerCase();
      if (normalized == 'true') {
        return true;
      }
      if (normalized == 'false') {
        return false;
      }
    }
    throw const FormatException(
      'Jellyfin QuickConnect/Enabled response was not a boolean.',
    );
  }

  OpenfinError _buildQuickConnectDisabledError({
    Object? cause,
    StackTrace? stackTrace,
  }) {
    return OpenfinError(
      code: OpenfinErrorCodes.jellyfinQuickConnectDisabled,
      localizationKey:
          OpenfinErrorLocalizationKeys.jellyfinQuickConnectDisabled,
      technicalMessage:
          'Quick Connect is disabled on the target Jellyfin server.',
      cause: cause,
      stackTrace: stackTrace,
    );
  }

  Future<JellyfinPublicSystemInfo> _fetchPublicSystemInfo(Dio dioClient) async {
    final Response<Object?> response = await dioClient.get<Object?>(
      JellyfinApiPaths.publicSystemInfo,
    );
    final JellyfinPublicSystemInfoDto dto =
        JellyfinPublicSystemInfoDto.fromJson(response.data);
    return JellyfinPublicSystemInfoMapper.toDomain(dto);
  }

  ({String? normalizedUrl, OpenfinError? validationError})
  _validateUserInputServerUrl(String rawServerUrl) {
    final String? verifiedWireUrl =
        OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(rawServerUrl);
    if (verifiedWireUrl != null) {
      return (normalizedUrl: verifiedWireUrl, validationError: null);
    }

    if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(rawServerUrl)) {
      return (
        normalizedUrl: null,
        validationError: const OpenfinError(
          code: OpenfinErrorCodes.insecureHttpUrlRejected,
          localizationKey: OpenfinErrorLocalizationKeys.insecureHttpUrlRejected,
          technicalMessage:
              'Cleartext http:// Jellyfin server URLs are prohibited by '
              'ADR-0005.',
        ),
      );
    }

    final String? normalizedUrl =
        OpenfinServerUrlValidator.tryNormalizeUserInputUrl(rawServerUrl);
    if (normalizedUrl == null) {
      return (
        normalizedUrl: null,
        validationError: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
          technicalMessage:
              'Supplied Jellyfin server URL failed HTTPS normalization and '
              'validation.',
        ),
      );
    }

    return (normalizedUrl: normalizedUrl, validationError: null);
  }

  OpenfinError _buildMalformedPayloadError(
    FormatException formatException,
    StackTrace stackTrace,
  ) {
    return OpenfinError(
      code: OpenfinErrorCodes.jellyfinUnexpectedResponse,
      localizationKey: OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
      technicalMessage: formatException.message,
      cause: formatException,
      stackTrace: stackTrace,
    );
  }
}
