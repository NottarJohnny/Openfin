import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/seerr_http_client_config.dart';
import '../client/seerr_api_paths.dart';
import '../client/seerr_dio_client_factory.dart';
import '../client/seerr_dio_error_mapper.dart';
import '../dtos/seerr_arr_server_dto.dart';
import '../dtos/seerr_media_detail_dto.dart';
import '../dtos/seerr_media_request_dto.dart';
import '../mappers/seerr_arr_server_mapper.dart';
import '../mappers/seerr_episode_item_mapper.dart';
import '../mappers/seerr_media_detail_mapper.dart';

/// `dio`-backed implementation of [SeerrMediaDetailService] targeting Seerr,
/// Jellyseerr, and Overseerr v1 Movie/TV detail, season episode, Radarr/Sonarr
/// server & quality profile, media request, adaptive removal, and issue
/// endpoints over mandatory HTTPS.
///
/// ### Key Invariants
/// - **HTTPS-only**: Rejects cleartext `http://` and invalid URLs via
///   [OpenfinServerUrlValidator] before any network I/O.
/// - **Reverse-Proxy Subpath Safe**: Uses strictly relative [SeerrApiPaths]
///   (`api/v1/...`) so subpaths such as `/seerr` are preserved.
/// - **Graceful `403` Permission Mapping**: `403 Forbidden` responses on
///   Radarr/Sonarr endpoints map cleanly to `ResultStatus.unauthorized` with
///   [OpenfinErrorCodes.seerrInsufficientPermissions] so the Request modal can
///   seamlessly fall back to Seerr's default profile flow.
/// - **Typed Failure Mapping**: Never throws raw `DioException` or
///   `FormatException` across package boundaries.
final class DioSeerrMediaDetailService implements SeerrMediaDetailService {
  /// Creates a [DioSeerrMediaDetailService] with optional [clientConfig] and
  /// injectable [httpClientAdapter] for deterministic unit testing.
  DioSeerrMediaDetailService({
    SeerrHttpClientConfig clientConfig = const SeerrHttpClientConfig(),
    HttpClientAdapter? httpClientAdapter,
  }) : _clientFactory = SeerrDioClientFactory(
         clientConfig: clientConfig,
         httpClientAdapter: httpClientAdapter,
       );

  static const String _cookieHeaderName = 'Cookie';
  static const int _httpNotFound = 404;

  final SeerrDioClientFactory _clientFactory;

  @override
  Future<ObjectResult<SeerrMediaDetail>> getMovieDetail(
    GetSeerrMovieDetailRequest request,
  ) {
    return _fetchMediaDetail(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
      tmdbId: request.tmdbId,
      languageCode: request.languageCode,
      mediaType: SeerrMediaType.movie,
      actionType: request.actionType,
    );
  }

  @override
  Future<ObjectResult<SeerrMediaDetail>> getTvDetail(
    GetSeerrTvDetailRequest request,
  ) {
    return _fetchMediaDetail(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
      tmdbId: request.tmdbId,
      languageCode: request.languageCode,
      mediaType: SeerrMediaType.tv,
      actionType: request.actionType,
    );
  }

  @override
  Future<CollectionResult<SeerrEpisodeItem>> getTvSeasonEpisodes(
    GetSeerrTvSeasonEpisodesRequest request,
  ) async {
    final _ValidatedSeerrSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
    );
    if (validated.validationError != null) {
      return CollectionResult<SeerrEpisodeItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    if (request.tmdbId <= 0 || request.seasonNumber < 0) {
      return CollectionResult<SeerrEpisodeItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.seerrUnexpectedResponse,
          localizationKey: OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
          technicalMessage:
              'GetSeerrTvSeasonEpisodesRequest requires positive tmdbId and '
              'non-negative seasonNumber.',
        ),
      );
    }

    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        SeerrApiPaths.tvSeasonDetail(request.tmdbId, request.seasonNumber),
        queryParameters: _buildLanguageQuery(request.languageCode),
        options: _buildCookieOptions(validated.sessionCookie!),
      );
      final List<SeerrEpisodeItem> episodes =
          SeerrEpisodeItemMapper.fromSeasonJson(
            response.data,
            fallbackSeasonNumber: request.seasonNumber,
            canonicalServerUrl: validated.canonicalServerUrl,
          );
      return CollectionResult<SeerrEpisodeItem>.success(
        actionType: request.actionType,
        items: episodes,
        totalCount: episodes.length,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return CollectionResult<SeerrEpisodeItem>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<SeerrEpisodeItem>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<CollectionResult<SeerrArrServerConfig>> getArrServers(
    GetSeerrArrServersRequest request,
  ) async {
    final _ValidatedSeerrSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
    );
    if (validated.validationError != null) {
      return CollectionResult<SeerrArrServerConfig>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final bool isRadarr = request.serverType == SeerrArrServerType.radarr;
    final String listEndpointPath = isRadarr
        ? SeerrApiPaths.radarrServers
        : SeerrApiPaths.sonarrServers;
    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    final Options cookieOptions = _buildCookieOptions(validated.sessionCookie!);

    try {
      // WHY: Seerr's `GET /api/v1/service/{radarr|sonarr}` returns only server
      // summaries without quality profiles or root folders. Each server's
      // detail endpoint (`GET /api/v1/service/{radarr|sonarr}/{id}`) supplies
      // `profiles` and `rootFolders`. If the user lacks advanced request
      // permissions, Seerr responds with HTTP 403 which `_mapDioException`
      // translates to `ResultStatus.unauthorized` +
      // `OpenfinErrorCodes.seerrInsufficientPermissions` so the UI degrades
      // seamlessly to Seerr's default profile flow.
      final Response<Object?> listResponse = await dioClient.get<Object?>(
        listEndpointPath,
        options: cookieOptions,
      );
      final Object? rawList = listResponse.data;
      if (rawList is! List<Object?>) {
        throw const FormatException(
          'Seerr *arr server list response is not a JSON array.',
        );
      }

      final List<SeerrArrServerDto> summaryDtos = <SeerrArrServerDto>[
        for (final Object? entry in rawList)
          if (SeerrArrServerDto.tryFromSummaryJson(entry)
              case final SeerrArrServerDto parsedSummary)
            parsedSummary,
      ];

      // WHY: Fetch per-server quality profiles and root folders concurrently
      // via `Future.wait` (keeping list order intact) so multi-Radarr/Sonarr
      // setups avoid N sequential roundtrips when opening the Request modal.
      final List<SeerrArrServerConfig> resolvedServers =
          await Future.wait<SeerrArrServerConfig>(
            summaryDtos.map((SeerrArrServerDto summaryDto) async {
              final String detailEndpointPath = isRadarr
                  ? SeerrApiPaths.radarrServerDetail(summaryDto.id)
                  : SeerrApiPaths.sonarrServerDetail(summaryDto.id);
              final Response<Object?> detailResponse = await dioClient
                  .get<Object?>(detailEndpointPath, options: cookieOptions);
              final SeerrArrServerDto mergedDto =
                  SeerrArrServerDto.tryFromDetailJson(
                    detailResponse.data,
                    fallbackSummary: summaryDto,
                  ) ??
                  summaryDto;
              return SeerrArrServerMapper.toDomain(mergedDto);
            }),
          );

      return CollectionResult<SeerrArrServerConfig>.success(
        actionType: request.actionType,
        items: resolvedServers,
        totalCount: resolvedServers.length,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return CollectionResult<SeerrArrServerConfig>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<SeerrArrServerConfig>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<ObjectResult<SeerrMediaRequestSummary>> createMediaRequest(
    CreateSeerrMediaRequest request,
  ) async {
    final _ValidatedSeerrSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
    );
    if (validated.validationError != null) {
      return ObjectResult<SeerrMediaRequestSummary>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    if (request.tmdbId <= 0) {
      return ObjectResult<SeerrMediaRequestSummary>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.seerrUnexpectedResponse,
          localizationKey: OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
          technicalMessage:
              'CreateSeerrMediaRequest requires a positive tmdbId.',
        ),
      );
    }

    final Map<String, Object?> requestPayload = <String, Object?>{
      'mediaType': request.mediaType == SeerrMediaType.movie ? 'movie' : 'tv',
      'mediaId': request.tmdbId,
      'is4k': request.is4k,
      if (request.arrServerId != null) 'serverId': request.arrServerId,
      if (request.profileId != null) 'profileId': request.profileId,
      if (request.rootFolder != null && request.rootFolder!.trim().isNotEmpty)
        'rootFolder': request.rootFolder!.trim(),
      if (request.mediaType == SeerrMediaType.tv && request.seasons != null)
        'seasons': request.seasons,
    };

    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    try {
      final Response<Object?> response = await dioClient.post<Object?>(
        SeerrApiPaths.request,
        data: requestPayload,
        options: _buildCookieOptions(validated.sessionCookie!),
      );
      final SeerrMediaRequestDto requestDto = SeerrMediaRequestDto.fromJson(
        response.data,
      );
      return ObjectResult<SeerrMediaRequestSummary>.success(
        actionType: request.actionType,
        data: SeerrMediaDetailMapper.mapRequestDto(requestDto),
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return ObjectResult<SeerrMediaRequestSummary>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<SeerrMediaRequestSummary>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  @override
  Future<ActionResult> cancelMediaRequest(
    CancelSeerrMediaRequest request,
  ) async {
    final _ValidatedSeerrSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
    );
    if (validated.validationError != null) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    if (request.requestId <= 0) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.seerrUnexpectedResponse,
          localizationKey: OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
          technicalMessage:
              'CancelSeerrMediaRequest requires a positive requestId.',
        ),
      );
    }

    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    try {
      await dioClient.delete<Object?>(
        SeerrApiPaths.requestById(request.requestId),
        options: _buildCookieOptions(validated.sessionCookie!),
      );
      return ActionResult.success(actionType: request.actionType);
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return ActionResult.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    }
  }

  @override
  Future<ActionResult> deleteMedia(DeleteSeerrMediaRequest request) async {
    final _ValidatedSeerrSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
    );
    if (validated.validationError != null) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    if (request.mediaId <= 0) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.seerrUnexpectedResponse,
          localizationKey: OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
          technicalMessage:
              'DeleteSeerrMediaRequest requires a positive mediaId.',
        ),
      );
    }

    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    final Options cookieOptions = _buildCookieOptions(validated.sessionCookie!);
    try {
      // WHY: When the admin opts to remove underlying Radarr/Sonarr files as
      // well (`deleteFiles: true`), we MUST call
      // `DELETE api/v1/media/{mediaId}/file` BEFORE
      // `DELETE api/v1/media/{mediaId}`. Seerr resolves the target Radarr or
      // Sonarr external service ID from its local media row; deleting the
      // Seerr media record first would cause the subsequent `/file` call to
      // fail with HTTP 404 and leave orphaned media files on disk.
      if (request.deleteFiles) {
        await dioClient.delete<Object?>(
          SeerrApiPaths.mediaFilesById(request.mediaId),
          options: cookieOptions,
        );
      }

      await dioClient.delete<Object?>(
        SeerrApiPaths.mediaById(request.mediaId),
        options: cookieOptions,
      );
      return ActionResult.success(actionType: request.actionType);
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return ActionResult.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    }
  }

  @override
  Future<ActionResult> createIssue(CreateSeerrIssueRequest request) async {
    final _ValidatedSeerrSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
    );
    if (validated.validationError != null) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final String trimmedMessage = request.message.trim();
    if (request.mediaId <= 0 || trimmedMessage.isEmpty) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.seerrUnexpectedResponse,
          localizationKey: OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
          technicalMessage:
              'CreateSeerrIssueRequest requires a positive mediaId and '
              'non-empty message.',
        ),
      );
    }

    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    try {
      await dioClient.post<Object?>(
        SeerrApiPaths.issue,
        data: <String, Object?>{
          'issueType': request.issueType,
          'message': trimmedMessage,
          'mediaId': request.mediaId,
        },
        options: _buildCookieOptions(validated.sessionCookie!),
      );
      return ActionResult.success(actionType: request.actionType);
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return ActionResult.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    }
  }

  Future<ObjectResult<SeerrMediaDetail>> _fetchMediaDetail({
    required String serverUrl,
    required String sessionCredential,
    required int tmdbId,
    required String languageCode,
    required SeerrMediaType mediaType,
    required ResultActionType actionType,
  }) async {
    final _ValidatedSeerrSession validated = _validateSessionInputs(
      serverUrl: serverUrl,
      sessionCredential: sessionCredential,
    );
    if (validated.validationError != null) {
      return ObjectResult<SeerrMediaDetail>.failure(
        actionType: actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    if (tmdbId <= 0) {
      return ObjectResult<SeerrMediaDetail>.failure(
        actionType: actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.seerrUnexpectedResponse,
          localizationKey: OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
          technicalMessage:
              'Seerr media detail request requires a positive tmdbId.',
        ),
      );
    }

    final String endpointPath = mediaType == SeerrMediaType.movie
        ? SeerrApiPaths.movieDetail(tmdbId)
        : SeerrApiPaths.tvDetail(tmdbId);
    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        endpointPath,
        queryParameters: _buildLanguageQuery(languageCode),
        options: _buildCookieOptions(validated.sessionCookie!),
      );
      final SeerrMediaDetailDto detailDto = SeerrMediaDetailDto.fromJson(
        response.data,
      );
      final SeerrMediaDetail detail = SeerrMediaDetailMapper.toDomain(
        dto: detailDto,
        mediaType: mediaType,
        canonicalServerUrl: validated.canonicalServerUrl,
      );
      return ObjectResult<SeerrMediaDetail>.success(
        actionType: actionType,
        data: detail,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return ObjectResult<SeerrMediaDetail>.failure(
        actionType: actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<SeerrMediaDetail>.failure(
        actionType: actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    }
  }

  Map<String, Object?> _buildLanguageQuery(String languageCode) {
    final String trimmedLanguage = languageCode.trim();
    if (trimmedLanguage.isEmpty) {
      return const <String, Object?>{};
    }
    return <String, Object?>{'language': trimmedLanguage};
  }

  Options _buildCookieOptions(String sessionCookie) {
    return Options(
      headers: <String, Object?>{_cookieHeaderName: sessionCookie},
    );
  }

  ({ResultStatus status, OpenfinError error}) _mapDioException(
    DioException dioException,
    StackTrace stackTrace,
  ) {
    if (dioException.type == DioExceptionType.badResponse &&
        dioException.response?.statusCode == _httpNotFound) {
      return (
        status: ResultStatus.notFound,
        error: OpenfinError(
          code: OpenfinErrorCodes.seerrMediaNotFound,
          localizationKey: OpenfinErrorLocalizationKeys.seerrMediaNotFound,
          technicalMessage:
              'Requested Seerr resource was not found (HTTP 404).',
          cause: dioException,
          stackTrace: stackTrace,
        ),
      );
    }

    return SeerrDioErrorMapper.mapDioException(
      dioException,
      isAuthenticationAttempt: false,
      stackTrace: stackTrace,
    );
  }

  _ValidatedSeerrSession _validateSessionInputs({
    required String serverUrl,
    required String sessionCredential,
  }) {
    final String? canonicalServerUrl =
        OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(serverUrl);
    if (canonicalServerUrl == null) {
      if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(serverUrl)) {
        return (
          canonicalServerUrl: null,
          sessionCookie: null,
          validationError: const OpenfinError(
            code: OpenfinErrorCodes.insecureHttpUrlRejected,
            localizationKey:
                OpenfinErrorLocalizationKeys.insecureHttpUrlRejected,
            technicalMessage:
                'Cleartext http:// Seerr server URLs are prohibited by '
                'ADR-0005.',
          ),
        );
      }
      return (
        canonicalServerUrl: null,
        sessionCookie: null,
        validationError: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
          technicalMessage:
              'Seerr media detail request requires a valid canonical HTTPS or '
              'verified loopback wire URL.',
        ),
      );
    }

    final String trimmedCookie = sessionCredential.trim();
    if (trimmedCookie.isEmpty) {
      return (
        canonicalServerUrl: null,
        sessionCookie: null,
        validationError: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Seerr media detail request requires a non-empty session cookie.',
        ),
      );
    }

    return (
      canonicalServerUrl: canonicalServerUrl,
      sessionCookie: trimmedCookie,
      validationError: null,
    );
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

  /// Releases any owned pooled HTTP adapter without touching an externally
  /// injected shared adapter.
  void close({bool force = false}) {
    _clientFactory.close(force: force);
  }
}

typedef _ValidatedSeerrSession = ({
  String? canonicalServerUrl,
  String? sessionCookie,
  OpenfinError? validationError,
});
