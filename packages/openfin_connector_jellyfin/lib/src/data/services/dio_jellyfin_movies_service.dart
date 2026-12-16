import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/jellyfin_http_client_config.dart';
import '../client/jellyfin_api_paths.dart';
import '../client/jellyfin_authorization_header_builder.dart';
import '../client/jellyfin_dio_client_factory.dart';
import '../client/jellyfin_dio_error_mapper.dart';
import '../dtos/jellyfin_items_envelope_dto.dart';
import '../mappers/jellyfin_movie_genre_mapper.dart';
import '../mappers/jellyfin_movie_item_mapper.dart';
import '../mappers/jellyfin_movie_library_mapper.dart';
import '../mappers/jellyfin_movie_query_parameters_builder.dart';

/// `dio`-backed implementation of [JellyfinMoviesService] querying Jellyfin
/// movie libraries, genres, and paginated movie items over mandatory HTTPS.
///
/// ### Key Invariants
/// - **HTTPS-only**: Validates canonical `https://` URLs via
///   [OpenfinServerUrlValidator] before any HTTP client creation.
/// - **Reverse-Proxy Subpath Safe**: Uses strictly relative [JellyfinApiPaths]
///   and [JellyfinImageUrlBuilder] so subpaths (for example `/jellyfin`) are
///   always preserved.
/// - **Typed Failure Mapping**: Never throws raw `DioException` or
///   `FormatException` across package boundaries; every failure returns a
///   [CollectionResult.failure] with structured `ResultStatus` & `OpenfinError`.
final class DioJellyfinMoviesService implements JellyfinMoviesService {
  /// Creates a [DioJellyfinMoviesService] with optional [clientConfig] and
  /// injectable [httpClientAdapter] for deterministic unit testing.
  DioJellyfinMoviesService({
    JellyfinHttpClientConfig clientConfig = const JellyfinHttpClientConfig(),
    HttpClientAdapter? httpClientAdapter,
  }) : _clientConfig = clientConfig,
       _clientFactory = JellyfinDioClientFactory(
         clientConfig: clientConfig,
         httpClientAdapter: httpClientAdapter,
       );

  static const String _authorizationHeaderName = 'Authorization';

  final JellyfinHttpClientConfig _clientConfig;
  final JellyfinDioClientFactory _clientFactory;

  @override
  Future<CollectionResult<JellyfinMovieLibrary>> getMovieLibraries(
    GetJellyfinMovieLibrariesRequest request,
  ) async {
    final ({
      String? canonicalServerUrl,
      String? userId,
      String? deviceId,
      String? accessToken,
      OpenfinError? validationError,
    })
    validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
    );
    if (validated.validationError != null) {
      return CollectionResult<JellyfinMovieLibrary>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        JellyfinApiPaths.userViews(validated.userId!),
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );
      final JellyfinItemsEnvelopeDto envelope =
          JellyfinItemsEnvelopeDto.fromJson(response.data);
      final List<JellyfinMovieLibrary> libraries =
          JellyfinMovieLibraryMapper.toDomainList(envelope.items);

      return CollectionResult<JellyfinMovieLibrary>.success(
        actionType: request.actionType,
        items: libraries,
        totalCount: libraries.length,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return CollectionResult<JellyfinMovieLibrary>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<JellyfinMovieLibrary>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<CollectionResult<JellyfinMovieGenre>> getMovieGenres(
    GetJellyfinMovieGenresRequest request,
  ) async {
    final ({
      String? canonicalServerUrl,
      String? userId,
      String? deviceId,
      String? accessToken,
      OpenfinError? validationError,
    })
    validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
    );
    if (validated.validationError != null) {
      return CollectionResult<JellyfinMovieGenre>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        JellyfinApiPaths.genres,
        queryParameters:
            JellyfinMovieQueryParametersBuilder.buildGenresQueryParameters(
              userId: validated.userId!,
              libraryId: request.libraryId,
            ),
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );
      final JellyfinItemsEnvelopeDto envelope =
          JellyfinItemsEnvelopeDto.fromJson(response.data);
      final List<JellyfinMovieGenre> genres =
          JellyfinMovieGenreMapper.toDomainList(envelope.items);

      return CollectionResult<JellyfinMovieGenre>.success(
        actionType: request.actionType,
        items: genres,
        totalCount: genres.length,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return CollectionResult<JellyfinMovieGenre>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<JellyfinMovieGenre>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<CollectionResult<JellyfinMovieItem>> getMovies(
    GetJellyfinMoviesRequest request,
  ) async {
    if (!request.hasValidPagination) {
      return CollectionResult<JellyfinMovieItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.jellyfinUnexpectedResponse,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
          technicalMessage:
              'GetJellyfinMoviesRequest requires strictly positive page and '
              'pageSize values (>= 1).',
        ),
      );
    }

    final ({
      String? canonicalServerUrl,
      String? userId,
      String? deviceId,
      String? accessToken,
      OpenfinError? validationError,
    })
    validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
    );
    if (validated.validationError != null) {
      return CollectionResult<JellyfinMovieItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final String canonicalServerUrl = validated.canonicalServerUrl!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        JellyfinApiPaths.userItems(validated.userId!),
        queryParameters:
            JellyfinMovieQueryParametersBuilder.buildMoviesQueryParameters(
              request,
            ),
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );
      final JellyfinItemsEnvelopeDto envelope =
          JellyfinItemsEnvelopeDto.fromJson(response.data);
      final List<JellyfinMovieItem> movies =
          JellyfinMovieItemMapper.toDomainList(
            rawItems: envelope.items,
            canonicalServerUrl: canonicalServerUrl,
          );

      // WHY: Compare `startIndex + returnedCount < totalRecordCount` and also
      // require `movies.isNotEmpty` so malformed servers reporting an inflated
      // `TotalRecordCount` with an empty page cannot trigger an infinite loop.
      final int requestedStartIndex = (request.page - 1) * request.pageSize;
      final int nextStartIndex = requestedStartIndex + envelope.items.length;
      final bool hasMore =
          movies.isNotEmpty && nextStartIndex < envelope.totalRecordCount;

      return CollectionResult<JellyfinMovieItem>.success(
        actionType: request.actionType,
        items: movies,
        totalCount: envelope.totalRecordCount,
        page: request.page,
        pageSize: request.pageSize,
        hasMore: hasMore,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return CollectionResult<JellyfinMovieItem>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<JellyfinMovieItem>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  Options _buildAuthOptions({
    required String deviceId,
    required String accessToken,
  }) {
    final String authorizationHeader =
        JellyfinAuthorizationHeaderBuilder.buildHeader(
          clientName: _clientConfig.clientName,
          deviceName: _clientConfig.deviceName,
          deviceId: deviceId,
          clientVersion: _clientConfig.clientVersion,
          accessToken: accessToken,
        );
    return Options(
      headers: <String, Object?>{_authorizationHeaderName: authorizationHeader},
    );
  }

  ({
    String? canonicalServerUrl,
    String? userId,
    String? deviceId,
    String? accessToken,
    OpenfinError? validationError,
  })
  _validateSessionInputs({
    required String serverUrl,
    required String userId,
    required String deviceId,
    required String accessToken,
  }) {
    final String? canonicalServerUrl =
        OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(serverUrl);
    if (canonicalServerUrl == null) {
      if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(serverUrl)) {
        return (
          canonicalServerUrl: null,
          userId: null,
          deviceId: null,
          accessToken: null,
          validationError: const OpenfinError(
            code: OpenfinErrorCodes.insecureHttpUrlRejected,
            localizationKey:
                OpenfinErrorLocalizationKeys.insecureHttpUrlRejected,
            technicalMessage:
                'Cleartext http:// Jellyfin server URLs are prohibited by '
                'ADR-0005.',
          ),
        );
      }
      return (
        canonicalServerUrl: null,
        userId: null,
        deviceId: null,
        accessToken: null,
        validationError: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
          technicalMessage:
              'Jellyfin server URL is not a valid canonical HTTPS or verified '
              'loopback wire URL.',
        ),
      );
    }

    final String trimmedUserId = userId.trim();
    final String trimmedDeviceId = deviceId.trim();
    final String trimmedAccessToken = accessToken.trim();
    if (trimmedUserId.isEmpty ||
        trimmedDeviceId.isEmpty ||
        trimmedAccessToken.isEmpty) {
      return (
        canonicalServerUrl: null,
        userId: null,
        deviceId: null,
        accessToken: null,
        validationError: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Jellyfin movies requests require non-empty userId, deviceId, '
              'and accessToken.',
        ),
      );
    }

    return (
      canonicalServerUrl: canonicalServerUrl,
      userId: trimmedUserId,
      deviceId: trimmedDeviceId,
      accessToken: trimmedAccessToken,
      validationError: null,
    );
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

  void _closeClientIfOwned(Dio dioClient) {
    if (_clientFactory.httpClientAdapter == null) {
      dioClient.close();
    }
  }
}
