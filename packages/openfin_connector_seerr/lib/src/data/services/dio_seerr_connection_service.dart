import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/seerr_http_client_config.dart';
import '../client/seerr_api_paths.dart';
import '../client/seerr_cookie_extractor.dart';
import '../client/seerr_dio_client_factory.dart';
import '../client/seerr_dio_error_mapper.dart';
import '../dtos/seerr_public_settings_dto.dart';
import '../dtos/seerr_status_dto.dart';
import '../dtos/seerr_user_dto.dart';
import '../mappers/seerr_public_settings_mapper.dart';
import '../mappers/seerr_status_mapper.dart';
import '../mappers/seerr_user_mapper.dart';

/// `dio`-backed implementation of [SeerrConnectionService] targeting Seerr,
/// Jellyseerr, and Overseerr v1 REST APIs over mandatory HTTPS.
///
/// ### Key Invariants
/// - **HTTPS-only**: Rejects explicit cleartext `http://` and malformed URLs
///   before creating any HTTP client or performing network I/O.
/// - **Reverse-Proxy Subpath Safe**: Normalizes user URLs and executes strictly
///   relative `api/v1/...` paths against a trailing-slash `BaseOptions.baseUrl`.
/// - **Passwordless Outputs**: Never stores, returns, or logs raw user
///   passwords; only the extracted `connect.sid` session cookie is returned in
///   [SeerrSessionCredentials].
final class DioSeerrConnectionService implements SeerrConnectionService {
  /// Creates a [DioSeerrConnectionService] with optional [clientConfig] and an
  /// injectable [httpClientAdapter] for deterministic unit testing.
  DioSeerrConnectionService({
    SeerrHttpClientConfig clientConfig = const SeerrHttpClientConfig(),
    HttpClientAdapter? httpClientAdapter,
  }) : _clientFactory = SeerrDioClientFactory(
         clientConfig: clientConfig,
         httpClientAdapter: httpClientAdapter,
       );

  static const String _cookieHeaderName = 'Cookie';
  static const String _setCookieHeaderName = 'set-cookie';

  final SeerrDioClientFactory _clientFactory;

  @override
  Future<ObjectResult<SeerrServerProbeResult>> probeServer(
    ProbeSeerrServerRequest request,
  ) async {
    final ({String? normalizedUrl, OpenfinError? validationError})
    urlValidation = _validateUserInputServerUrl(request.rawServerUrl);
    if (urlValidation.validationError != null ||
        urlValidation.normalizedUrl == null) {
      return ObjectResult<SeerrServerProbeResult>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: urlValidation.validationError!,
      );
    }

    final String canonicalServerUrl = urlValidation.normalizedUrl!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      final ({
        SeerrServerStatus serverStatus,
        SeerrPublicSettings publicSettings,
      })
      preflight = await _fetchStatusAndPublicSettingsInParallel(dioClient);
      return ObjectResult<SeerrServerProbeResult>.success(
        actionType: request.actionType,
        data: SeerrServerProbeResult(
          canonicalServerUrl: canonicalServerUrl,
          serverStatus: preflight.serverStatus,
          publicSettings: preflight.publicSettings,
        ),
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          SeerrDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return ObjectResult<SeerrServerProbeResult>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<SeerrServerProbeResult>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<ObjectResult<SeerrAuthenticationResult>> authenticate(
    AuthenticateSeerrRequest request,
  ) async {
    final ({String? normalizedUrl, OpenfinError? validationError})
    urlValidation = _validateUserInputServerUrl(request.rawServerUrl);
    if (urlValidation.validationError != null ||
        urlValidation.normalizedUrl == null) {
      return ObjectResult<SeerrAuthenticationResult>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: urlValidation.validationError!,
      );
    }

    final String trimmedIdentifier = request.accountIdentifier.trim();
    if (trimmedIdentifier.isEmpty || request.password.isEmpty) {
      return ObjectResult<SeerrAuthenticationResult>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Seerr authentication requires both a non-empty account '
              'identifier and password.',
        ),
      );
    }

    final String canonicalServerUrl = urlValidation.normalizedUrl!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      // Step 1: Pre-flight probe `/api/v1/status` and `/api/v1/settings/public`
      // in parallel before submitting credentials so uninitialized servers or
      // disabled auth modes fail fast with half the network roundtrip latency.
      final ({
        SeerrServerStatus serverStatus,
        SeerrPublicSettings publicSettings,
      })
      preflight = await _fetchStatusAndPublicSettingsInParallel(dioClient);
      final SeerrServerStatus serverStatus = preflight.serverStatus;
      final SeerrPublicSettings publicSettings = preflight.publicSettings;

      if (!publicSettings.isInitialized) {
        return ObjectResult<SeerrAuthenticationResult>.failure(
          actionType: request.actionType,
          error: const OpenfinError(
            code: OpenfinErrorCodes.seerrServerNotInitialized,
            localizationKey:
                OpenfinErrorLocalizationKeys.seerrServerNotInitialized,
            technicalMessage:
                'Target Seerr server reported initialized=false and has not '
                'completed initial server-side setup.',
          ),
        );
      }

      if (request.authMode == SeerrAuthMode.local &&
          !publicSettings.isLocalLoginEnabled) {
        return ObjectResult<SeerrAuthenticationResult>.failure(
          actionType: request.actionType,
          error: const OpenfinError(
            code: OpenfinErrorCodes.seerrLocalLoginDisabled,
            localizationKey:
                OpenfinErrorLocalizationKeys.seerrLocalLoginDisabled,
            technicalMessage: 'Target Seerr server reported localLogin=false.',
          ),
        );
      }

      if (request.authMode == SeerrAuthMode.jellyfin &&
          publicSettings.isExplicitlyNonJellyfinMediaServer) {
        return ObjectResult<SeerrAuthenticationResult>.failure(
          actionType: request.actionType,
          error: OpenfinError(
            code: OpenfinErrorCodes.seerrJellyfinLoginUnavailable,
            localizationKey:
                OpenfinErrorLocalizationKeys.seerrJellyfinLoginUnavailable,
            technicalMessage:
                'Target Seerr server reported non-Jellyfin mediaServerType='
                '${publicSettings.mediaServerType}.',
          ),
        );
      }

      // Step 2: Submit credentials to the selected Seerr v1 auth endpoint.
      final String authPath = request.authMode == SeerrAuthMode.jellyfin
          ? SeerrApiPaths.authJellyfin
          : SeerrApiPaths.authLocal;
      final Map<String, String> authPayload =
          request.authMode == SeerrAuthMode.jellyfin
          ? <String, String>{
              'username': trimmedIdentifier,
              'password': request.password,
            }
          : <String, String>{
              'email': trimmedIdentifier,
              'password': request.password,
            };

      final Response<Object?> authResponse = await dioClient.post<Object?>(
        authPath,
        data: authPayload,
      );

      // Step 3: Extract `connect.sid` session cookie; reject HTTP 200 responses
      // missing a usable cookie so we never persist an invalid session.
      final String? sessionCookie = SeerrCookieExtractor.extractSessionCookie(
        authResponse.headers[_setCookieHeaderName],
      );
      if (sessionCookie == null) {
        return ObjectResult<SeerrAuthenticationResult>.failure(
          actionType: request.actionType,
          error: const OpenfinError(
            code: OpenfinErrorCodes.seerrMissingSessionCookie,
            localizationKey:
                OpenfinErrorLocalizationKeys.seerrMissingSessionCookie,
            technicalMessage:
                'Seerr sign-in succeeded without a usable connect.sid '
                'Set-Cookie header.',
          ),
        );
      }

      // Step 4: Parse user profile and assemble passwordless vault credentials.
      final SeerrUserDto userDto = SeerrUserDto.fromJson(authResponse.data);
      final SeerrUserProfile userProfile = SeerrUserMapper.toDomain(
        userDto,
        fallbackUsername: trimmedIdentifier,
      );

      final SeerrSessionCredentials credentials = SeerrSessionCredentials(
        serverUrl: canonicalServerUrl,
        authMode: request.authMode,
        userId: userProfile.userId,
        username: userProfile.username,
        sessionCredential: sessionCookie,
      );

      return ObjectResult<SeerrAuthenticationResult>.success(
        actionType: request.actionType,
        data: SeerrAuthenticationResult(
          credentials: credentials,
          serverStatus: serverStatus,
          userProfile: userProfile,
        ),
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          SeerrDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: true,
            stackTrace: stackTrace,
          );
      return ObjectResult<SeerrAuthenticationResult>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<SeerrAuthenticationResult>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<ObjectResult<SeerrSessionValidationResult>> validateSession(
    ValidateSeerrSessionRequest request,
  ) async {
    final String? canonicalServerUrl =
        OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(request.serverUrl);
    if (canonicalServerUrl == null) {
      return ObjectResult<SeerrSessionValidationResult>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
          technicalMessage:
              'Persisted Seerr server URL is not a valid canonical HTTPS or '
              'verified loopback wire URL.',
        ),
      );
    }

    final String trimmedSessionCookie = request.sessionCredential.trim();
    if (trimmedSessionCookie.isEmpty) {
      return ObjectResult<SeerrSessionValidationResult>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Seerr session validation requires a non-empty session cookie.',
        ),
      );
    }

    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      // WHY: Dispatch `/api/v1/auth/me` and `/api/v1/status` in parallel to cut
      // session validation latency in half, while capturing both futures so
      // neither leaks an unhandled async error and checking `/api/v1/auth/me`
      // first so `401`/`403` auth errors strictly take precedence over status
      // errors or successes.
      final Future<
        ({SeerrUserProfile? value, Object? error, StackTrace? stackTrace})
      >
      userFuture = _captureFuture<SeerrUserProfile>(
        _fetchCurrentUserProfile(dioClient, trimmedSessionCookie),
      );
      final Future<
        ({SeerrServerStatus? value, Object? error, StackTrace? stackTrace})
      >
      statusFuture = _captureFuture<SeerrServerStatus>(
        _fetchServerStatus(dioClient),
      );

      final ({SeerrUserProfile? value, Object? error, StackTrace? stackTrace})
      userOutcome = await userFuture;
      final ({SeerrServerStatus? value, Object? error, StackTrace? stackTrace})
      statusOutcome = await statusFuture;

      if (userOutcome.error != null) {
        Error.throwWithStackTrace(
          userOutcome.error!,
          userOutcome.stackTrace ?? StackTrace.current,
        );
      }
      if (statusOutcome.error != null) {
        Error.throwWithStackTrace(
          statusOutcome.error!,
          statusOutcome.stackTrace ?? StackTrace.current,
        );
      }

      return ObjectResult<SeerrSessionValidationResult>.success(
        actionType: request.actionType,
        data: SeerrSessionValidationResult(
          serverStatus: statusOutcome.value!,
          userProfile: userOutcome.value!,
        ),
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          SeerrDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return ObjectResult<SeerrSessionValidationResult>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<SeerrSessionValidationResult>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<ActionResult> logout(LogoutSeerrRequest request) async {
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
              'Logout target Seerr server URL is not a valid HTTPS or verified '
              'loopback wire URL.',
        ),
      );
    }

    final String trimmedSessionCookie = request.sessionCredential.trim();
    if (trimmedSessionCookie.isEmpty) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage: 'Seerr logout requires a non-empty session cookie.',
        ),
      );
    }

    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      await dioClient.post<Object?>(
        SeerrApiPaths.authLogout,
        options: Options(
          headers: <String, Object?>{_cookieHeaderName: trimmedSessionCookie},
        ),
      );
      return ActionResult.success(actionType: request.actionType);
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          SeerrDioErrorMapper.mapDioException(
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

  Future<({SeerrServerStatus serverStatus, SeerrPublicSettings publicSettings})>
  _fetchStatusAndPublicSettingsInParallel(Dio dioClient) async {
    final Future<
      ({SeerrServerStatus? value, Object? error, StackTrace? stackTrace})
    >
    statusFuture = _captureFuture<SeerrServerStatus>(
      _fetchServerStatus(dioClient),
    );
    final Future<
      ({SeerrPublicSettings? value, Object? error, StackTrace? stackTrace})
    >
    settingsFuture = _captureFuture<SeerrPublicSettings>(
      _fetchPublicSettings(dioClient),
    );

    final ({SeerrServerStatus? value, Object? error, StackTrace? stackTrace})
    statusOutcome = await statusFuture;
    final ({SeerrPublicSettings? value, Object? error, StackTrace? stackTrace})
    settingsOutcome = await settingsFuture;

    if (statusOutcome.error != null) {
      Error.throwWithStackTrace(
        statusOutcome.error!,
        statusOutcome.stackTrace ?? StackTrace.current,
      );
    }
    if (settingsOutcome.error != null) {
      Error.throwWithStackTrace(
        settingsOutcome.error!,
        settingsOutcome.stackTrace ?? StackTrace.current,
      );
    }

    return (
      serverStatus: statusOutcome.value!,
      publicSettings: settingsOutcome.value!,
    );
  }

  Future<SeerrUserProfile> _fetchCurrentUserProfile(
    Dio dioClient,
    String sessionCookie,
  ) async {
    final Response<Object?> userResponse = await dioClient.get<Object?>(
      SeerrApiPaths.authMe,
      options: Options(
        headers: <String, Object?>{_cookieHeaderName: sessionCookie},
      ),
    );
    final SeerrUserDto userDto = SeerrUserDto.fromJson(userResponse.data);
    return SeerrUserMapper.toDomain(userDto);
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

  Future<SeerrServerStatus> _fetchServerStatus(Dio dioClient) async {
    final Response<Object?> response = await dioClient.get<Object?>(
      SeerrApiPaths.status,
    );
    final SeerrStatusDto dto = SeerrStatusDto.fromJson(response.data);
    return SeerrStatusMapper.toDomain(dto);
  }

  Future<SeerrPublicSettings> _fetchPublicSettings(Dio dioClient) async {
    final Response<Object?> response = await dioClient.get<Object?>(
      SeerrApiPaths.publicSettings,
    );
    final SeerrPublicSettingsDto dto = SeerrPublicSettingsDto.fromJson(
      response.data,
    );
    return SeerrPublicSettingsMapper.toDomain(dto);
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
              'Cleartext http:// Seerr server URLs are prohibited by ADR-0005.',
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
              'Supplied Seerr server URL failed HTTPS normalization and '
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
      code: OpenfinErrorCodes.seerrUnexpectedResponse,
      localizationKey: OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
      technicalMessage: formatException.message,
      cause: formatException,
      stackTrace: stackTrace,
    );
  }
}
