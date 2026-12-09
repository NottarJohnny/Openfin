import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/seerr_http_client_config.dart';
import '../client/seerr_api_paths.dart';
import '../client/seerr_dio_client_factory.dart';
import '../client/seerr_dio_error_mapper.dart';
import '../client/seerr_discover_query_builder.dart';
import '../dtos/seerr_paginated_media_response_dto.dart';
import '../mappers/seerr_catalogue_item_mapper.dart';
import '../mappers/seerr_genre_mapper.dart';

/// `dio`-backed implementation of [SeerrCatalogueService] targeting Seerr,
/// Jellyseerr, and Overseerr v1 discovery, trending, search, and genre
/// endpoints over mandatory HTTPS.
final class DioSeerrCatalogueService implements SeerrCatalogueService {
  /// Creates a [DioSeerrCatalogueService] with optional [clientConfig] and an
  /// injectable [httpClientAdapter] for deterministic unit testing.
  DioSeerrCatalogueService({
    SeerrHttpClientConfig clientConfig = const SeerrHttpClientConfig(),
    HttpClientAdapter? httpClientAdapter,
  }) : _clientFactory = SeerrDioClientFactory(
         clientConfig: clientConfig,
         httpClientAdapter: httpClientAdapter,
       );

  static const String _cookieHeaderName = 'Cookie';

  final SeerrDioClientFactory _clientFactory;

  @override
  Future<CollectionResult<SeerrCatalogueItem>> discoverMedia(
    DiscoverSeerrCatalogueRequest request,
  ) async {
    final ({
      String? canonicalUrl,
      String? sessionCookie,
      OpenfinError? validationError,
    })
    validation = _validateSessionInputs(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
    );
    if (validation.validationError != null ||
        validation.canonicalUrl == null ||
        validation.sessionCookie == null) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validation.validationError!,
      );
    }

    final String endpointPath = request.mediaType == SeerrMediaType.movie
        ? SeerrApiPaths.discoverMovies
        : SeerrApiPaths.discoverTv;
    final Map<String, Object?> queryParameters =
        SeerrDiscoverQueryBuilder.buildQueryParameters(request);

    return _executePaginatedMediaQuery(
      canonicalServerUrl: validation.canonicalUrl!,
      sessionCookie: validation.sessionCookie!,
      endpointPath: endpointPath,
      queryParameters: queryParameters,
      actionType: request.actionType,
      pageSize: request.pageSize,
      fallbackMediaType: request.mediaType,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getTrending(
    GetSeerrTrendingRequest request,
  ) async {
    final ({
      String? canonicalUrl,
      String? sessionCookie,
      OpenfinError? validationError,
    })
    validation = _validateSessionInputs(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
    );
    if (validation.validationError != null ||
        validation.canonicalUrl == null ||
        validation.sessionCookie == null) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validation.validationError!,
      );
    }

    final Map<String, Object?> queryParameters = <String, Object?>{
      'page': request.page,
      if (request.languageCode.trim().isNotEmpty)
        'language': request.languageCode.trim(),
    };

    return _executePaginatedMediaQuery(
      canonicalServerUrl: validation.canonicalUrl!,
      sessionCookie: validation.sessionCookie!,
      endpointPath: SeerrApiPaths.discoverTrending,
      queryParameters: queryParameters,
      actionType: request.actionType,
      pageSize: request.pageSize,
    );
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> searchMedia(
    SearchSeerrCatalogueRequest request,
  ) async {
    final ({
      String? canonicalUrl,
      String? sessionCookie,
      OpenfinError? validationError,
    })
    validation = _validateSessionInputs(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
    );
    if (validation.validationError != null ||
        validation.canonicalUrl == null ||
        validation.sessionCookie == null) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validation.validationError!,
      );
    }

    final String trimmedQuery = request.query.trim();
    if (trimmedQuery.isEmpty) {
      return CollectionResult<SeerrCatalogueItem>.success(
        actionType: request.actionType,
        items: const <SeerrCatalogueItem>[],
        totalCount: 0,
        page: request.page,
        pageSize: request.pageSize,
      );
    }

    final Map<String, Object?> queryParameters = <String, Object?>{
      'query': trimmedQuery,
      'page': request.page,
      if (request.languageCode.trim().isNotEmpty)
        'language': request.languageCode.trim(),
    };

    return _executePaginatedMediaQuery(
      canonicalServerUrl: validation.canonicalUrl!,
      sessionCookie: validation.sessionCookie!,
      endpointPath: SeerrApiPaths.search,
      queryParameters: queryParameters,
      actionType: request.actionType,
      pageSize: request.pageSize,
      requiredMediaType: request.mediaTypeFilter,
    );
  }

  @override
  Future<CollectionResult<SeerrGenre>> getGenres(
    GetSeerrGenresRequest request,
  ) async {
    final ({
      String? canonicalUrl,
      String? sessionCookie,
      OpenfinError? validationError,
    })
    validation = _validateSessionInputs(
      serverUrl: request.serverUrl,
      sessionCredential: request.sessionCredential,
    );
    if (validation.validationError != null ||
        validation.canonicalUrl == null ||
        validation.sessionCookie == null) {
      return CollectionResult<SeerrGenre>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validation.validationError!,
      );
    }

    final String endpointPath = request.mediaType == SeerrMediaType.movie
        ? SeerrApiPaths.genresMovie
        : SeerrApiPaths.genresTv;
    final Dio dioClient = _clientFactory.createClient(validation.canonicalUrl!);
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        endpointPath,
        queryParameters: <String, Object?>{
          if (request.languageCode.trim().isNotEmpty)
            'language': request.languageCode.trim(),
        },
        options: Options(
          headers: <String, Object?>{
            _cookieHeaderName: validation.sessionCookie!,
          },
        ),
      );
      final List<SeerrGenre> genres = SeerrGenreMapper.fromJsonList(
        response.data,
      );
      return CollectionResult<SeerrGenre>.success(
        actionType: request.actionType,
        items: genres,
        totalCount: genres.length,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          SeerrDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return CollectionResult<SeerrGenre>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<SeerrGenre>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  Future<CollectionResult<SeerrCatalogueItem>> _executePaginatedMediaQuery({
    required String canonicalServerUrl,
    required String sessionCookie,
    required String endpointPath,
    required Map<String, Object?> queryParameters,
    required ResultActionType actionType,
    required int pageSize,
    SeerrMediaType? fallbackMediaType,
    SeerrMediaType? requiredMediaType,
  }) async {
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        endpointPath,
        queryParameters: queryParameters,
        options: Options(
          headers: <String, Object?>{_cookieHeaderName: sessionCookie},
        ),
      );
      final SeerrPaginatedMediaResponseDto responseDto =
          SeerrPaginatedMediaResponseDto.fromJson(response.data);
      final List<SeerrCatalogueItem> domainItems =
          SeerrCatalogueItemMapper.toDomainList(
            responseDto.results,
            fallbackMediaType: fallbackMediaType,
            requiredMediaType: requiredMediaType,
          );
      return CollectionResult<SeerrCatalogueItem>.success(
        actionType: actionType,
        items: domainItems,
        totalCount: responseDto.totalResults,
        page: responseDto.page,
        pageSize: pageSize,
        hasMore: responseDto.page < responseDto.totalPages,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          SeerrDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  ({String? canonicalUrl, String? sessionCookie, OpenfinError? validationError})
  _validateSessionInputs({
    required String serverUrl,
    required String sessionCredential,
  }) {
    final String? canonicalUrl = OpenfinServerUrlValidator.tryNormalizeBaseUrl(
      serverUrl,
    );
    if (canonicalUrl == null) {
      return (
        canonicalUrl: null,
        sessionCookie: null,
        validationError: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
          technicalMessage:
              'Seerr catalogue query requires a valid canonical HTTPS URL.',
        ),
      );
    }

    final String trimmedCookie = sessionCredential.trim();
    if (trimmedCookie.isEmpty) {
      return (
        canonicalUrl: null,
        sessionCookie: null,
        validationError: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Seerr catalogue query requires a non-empty session cookie.',
        ),
      );
    }

    return (
      canonicalUrl: canonicalUrl,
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

  void _closeClientIfOwned(Dio dioClient) {
    if (_clientFactory.httpClientAdapter == null) {
      dioClient.close();
    }
  }
}
