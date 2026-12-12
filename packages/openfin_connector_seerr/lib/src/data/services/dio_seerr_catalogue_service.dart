import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/seerr_http_client_config.dart';
import '../client/seerr_api_paths.dart';
import '../client/seerr_dio_client_factory.dart';
import '../client/seerr_dio_error_mapper.dart';
import '../client/seerr_discover_query_builder.dart';
import '../client/seerr_media_metadata_hydrator.dart';
import '../client/seerr_search_query_builder.dart';
import '../dtos/seerr_paginated_media_response_dto.dart';
import '../dtos/seerr_user_request_entry_dto.dart';
import '../dtos/seerr_user_requests_response_dto.dart';
import '../dtos/seerr_watchlist_item_dto.dart';
import '../dtos/seerr_watchlist_response_dto.dart';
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
  Future<CollectionResult<SeerrCatalogueItem>> getUpcomingMedia(
    GetSeerrUpcomingMediaRequest request,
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
    if (!request.hasValidPagination) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: _buildInvalidPaginationError('GetSeerrUpcomingMediaRequest'),
      );
    }

    final String endpointPath = request.mediaType == SeerrMediaType.movie
        ? SeerrApiPaths.discoverMoviesUpcoming
        : SeerrApiPaths.discoverTvUpcoming;
    final Map<String, Object?> queryParameters = <String, Object?>{
      'page': request.page,
      if (request.languageCode.trim().isNotEmpty)
        'language': request.languageCode.trim(),
    };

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
  Future<CollectionResult<SeerrCatalogueItem>> getRecommendations(
    GetSeerrRecommendationsRequest request,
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
    if (request.tmdbId <= 0) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.seerrUnexpectedResponse,
          localizationKey: OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
          technicalMessage:
              'GetSeerrRecommendationsRequest requires a positive tmdbId.',
        ),
      );
    }
    if (!request.hasValidPagination) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: _buildInvalidPaginationError('GetSeerrRecommendationsRequest'),
      );
    }

    final String endpointPath = request.mediaType == SeerrMediaType.movie
        ? SeerrApiPaths.movieRecommendations(request.tmdbId)
        : SeerrApiPaths.tvRecommendations(request.tmdbId);
    final Map<String, Object?> queryParameters = <String, Object?>{
      'page': request.page,
      if (request.languageCode.trim().isNotEmpty)
        'language': request.languageCode.trim(),
    };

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
  Future<CollectionResult<SeerrCatalogueItem>> getUserWatchlist(
    GetSeerrUserWatchlistRequest request,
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
    if (request.userId <= 0) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'GetSeerrUserWatchlistRequest requires a positive userId.',
        ),
      );
    }
    if (!request.hasValidPagination) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: _buildInvalidPaginationError('GetSeerrUserWatchlistRequest'),
      );
    }

    final Dio dioClient = _clientFactory.createClient(validation.canonicalUrl!);
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        SeerrApiPaths.userWatchlist(request.userId),
        queryParameters: <String, Object?>{'page': request.page},
        options: Options(
          headers: <String, Object?>{
            _cookieHeaderName: validation.sessionCookie!,
          },
        ),
      );
      final SeerrWatchlistResponseDto responseDto =
          SeerrWatchlistResponseDto.fromJson(response.data);

      final List<SeerrCatalogueItem> resolvedItems = <SeerrCatalogueItem>[];
      final List<
        ({
          int tmdbId,
          SeerrMediaType mediaType,
          SeerrMediaAvailabilityStatus fallbackStatus,
        })
      >
      hydrationTargets =
          <
            ({
              int tmdbId,
              SeerrMediaType mediaType,
              SeerrMediaAvailabilityStatus fallbackStatus,
            })
          >[];
      final Map<String, int> targetSlots = <String, int>{};

      for (final SeerrWatchlistItemDto row in responseDto.results) {
        final SeerrMediaType? mediaType = _parseMediaType(row.mediaType);
        if (mediaType == null) {
          continue;
        }
        final SeerrMediaAvailabilityStatus status =
            SeerrCatalogueItemMapper.mapAvailabilityStatus(row.mediaInfoStatus);
        final bool hasCompleteArtwork =
            row.title != null &&
            row.posterPath != null &&
            row.backdropPath != null;

        if (hasCompleteArtwork) {
          resolvedItems.add(
            SeerrCatalogueItem(
              tmdbId: row.tmdbId,
              mediaType: mediaType,
              title: row.title!,
              posterUrl: _normalizeTmdbImageUrl(
                rawPath: row.posterPath,
                baseUrl: SeerrCatalogueItemMapper.tmdbPosterBaseUrl,
              ),
              backdropUrl: _normalizeTmdbImageUrl(
                rawPath: row.backdropPath,
                baseUrl: SeerrCatalogueItemMapper.tmdbBackdropBaseUrl,
              ),
              voteAverage: row.voteAverage,
              releaseYear: _parseYear(
                mediaType == SeerrMediaType.movie
                    ? (row.releaseDate ?? row.firstAirDate)
                    : (row.firstAirDate ?? row.releaseDate),
              ),
              availabilityStatus: status,
            ),
          );
        } else {
          final String compositeKey = '${mediaType.name}:${row.tmdbId}';
          if (targetSlots.containsKey(compositeKey)) {
            continue;
          }
          targetSlots[compositeKey] = resolvedItems.length;
          resolvedItems.add(
            SeerrCatalogueItem(
              tmdbId: row.tmdbId,
              mediaType: mediaType,
              title: row.title ?? '',
              availabilityStatus: status,
            ),
          );
          hydrationTargets.add((
            tmdbId: row.tmdbId,
            mediaType: mediaType,
            fallbackStatus: status,
          ));
        }
      }

      if (hydrationTargets.isNotEmpty) {
        final List<SeerrCatalogueItem> hydrated =
            await SeerrMediaMetadataHydrator.hydrateTargets(
              dioClient: dioClient,
              sessionCookie: validation.sessionCookie!,
              languageCode: request.languageCode,
              targets: hydrationTargets,
            );
        final Map<String, SeerrCatalogueItem> hydratedByKey =
            <String, SeerrCatalogueItem>{
              for (final SeerrCatalogueItem item in hydrated)
                item.compositeKey: item,
            };

        final List<SeerrCatalogueItem> mergedItems = <SeerrCatalogueItem>[];
        for (final SeerrCatalogueItem item in resolvedItems) {
          final SeerrCatalogueItem? replacement =
              hydratedByKey[item.compositeKey];
          if (replacement != null) {
            mergedItems.add(replacement);
          } else if (item.title.isNotEmpty) {
            mergedItems.add(item);
          }
        }
        return CollectionResult<SeerrCatalogueItem>.success(
          actionType: request.actionType,
          items: mergedItems,
          totalCount: responseDto.totalResults,
          page: responseDto.page,
          pageSize: request.pageSize,
          hasMore: responseDto.page < responseDto.totalPages,
        );
      }

      return CollectionResult<SeerrCatalogueItem>.success(
        actionType: request.actionType,
        items: resolvedItems,
        totalCount: responseDto.totalResults,
        page: responseDto.page,
        pageSize: request.pageSize,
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
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<CollectionResult<SeerrCatalogueItem>> getUserRequests(
    GetSeerrUserRequestsRequest request,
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
    if (request.userId <= 0) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'GetSeerrUserRequestsRequest requires a positive userId.',
        ),
      );
    }
    if (!request.hasValidPagination) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: _buildInvalidPaginationError('GetSeerrUserRequestsRequest'),
      );
    }

    final int skipOffset = (request.page - 1) * request.pageSize;
    final Dio dioClient = _clientFactory.createClient(validation.canonicalUrl!);
    try {
      // WHY: Seerr's `express-openapi-validator` rejects an unknown `sort`
      // query parameter on `GET /api/v1/user/{userId}/requests` with HTTP 400.
      // Only `take` and `skip` are declared in the OpenAPI schema, and the
      // endpoint already orders user requests newest-first (`createdAt DESC`).
      final Response<Object?> response = await dioClient.get<Object?>(
        SeerrApiPaths.userRequests(request.userId),
        queryParameters: <String, Object?>{
          'take': request.pageSize,
          'skip': skipOffset,
        },
        options: Options(
          headers: <String, Object?>{
            _cookieHeaderName: validation.sessionCookie!,
          },
        ),
      );
      final SeerrUserRequestsResponseDto responseDto =
          SeerrUserRequestsResponseDto.fromJson(response.data);

      // WHY: A user can submit multiple season requests for the same TV series.
      // Deduplicating by `(mediaType, tmdbId)` while preserving Seerr's
      // newest-first ordering collapses duplicate cards in "My Recent Requests"
      // so each requested title appears once at its most recent position.
      // Availability status prefers `media.status` (`2`..`5`) and falls back to
      // `request.status` (`1` = pending approval, `2` = approved/processing)
      // when `media.status` is unknown.
      final Set<String> seenKeys = <String>{};
      final List<
        ({
          int tmdbId,
          SeerrMediaType mediaType,
          SeerrMediaAvailabilityStatus fallbackStatus,
        })
      >
      hydrationTargets =
          <
            ({
              int tmdbId,
              SeerrMediaType mediaType,
              SeerrMediaAvailabilityStatus fallbackStatus,
            })
          >[];

      for (final SeerrUserRequestEntryDto entry in responseDto.results) {
        final SeerrMediaType? mediaType = _parseMediaType(entry.mediaType);
        if (mediaType == null) {
          continue;
        }
        final String compositeKey = '${mediaType.name}:${entry.tmdbId}';
        if (!seenKeys.add(compositeKey)) {
          continue;
        }
        final SeerrMediaAvailabilityStatus resolvedStatus =
            _resolveUserRequestStatus(
              mediaStatus: entry.mediaStatus,
              requestStatus: entry.requestStatus,
            );
        hydrationTargets.add((
          tmdbId: entry.tmdbId,
          mediaType: mediaType,
          fallbackStatus: resolvedStatus,
        ));
      }

      final List<SeerrCatalogueItem> hydratedItems =
          await SeerrMediaMetadataHydrator.hydrateTargets(
            dioClient: dioClient,
            sessionCookie: validation.sessionCookie!,
            languageCode: request.languageCode,
            targets: hydrationTargets,
          );

      return CollectionResult<SeerrCatalogueItem>.success(
        actionType: request.actionType,
        items: hydratedItems,
        totalCount: responseDto.totalResults,
        page: responseDto.page,
        pageSize: request.pageSize,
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
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<SeerrCatalogueItem>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<ActionResult> addToWatchlist(
    AddSeerrWatchlistItemRequest request,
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
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validation.validationError!,
      );
    }
    final String trimmedTitle = request.title.trim();
    if (request.tmdbId <= 0 || trimmedTitle.isEmpty) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.seerrUnexpectedResponse,
          localizationKey: OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
          technicalMessage:
              'AddSeerrWatchlistItemRequest requires a positive tmdbId and '
              'non-empty title.',
        ),
      );
    }

    final Dio dioClient = _clientFactory.createClient(validation.canonicalUrl!);
    try {
      await dioClient.post<Object?>(
        SeerrApiPaths.watchlist,
        data: <String, Object?>{
          'tmdbId': request.tmdbId,
          'mediaType': request.mediaType.name,
          'title': trimmedTitle,
        },
        options: Options(
          headers: <String, Object?>{
            _cookieHeaderName: validation.sessionCookie!,
          },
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
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<ActionResult> removeFromWatchlist(
    RemoveSeerrWatchlistItemRequest request,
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
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validation.validationError!,
      );
    }
    if (request.tmdbId <= 0) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.seerrUnexpectedResponse,
          localizationKey: OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
          technicalMessage:
              'RemoveSeerrWatchlistItemRequest requires a positive tmdbId.',
        ),
      );
    }

    final Dio dioClient = _clientFactory.createClient(validation.canonicalUrl!);
    try {
      await dioClient.delete<Object?>(
        SeerrApiPaths.watchlistByTmdbId(request.tmdbId),
        options: Options(
          headers: <String, Object?>{
            _cookieHeaderName: validation.sessionCookie!,
          },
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
    } finally {
      _closeClientIfOwned(dioClient);
    }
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

    final String normalizedQuery = SeerrSearchQueryBuilder.normalizeQuery(
      request.query,
    );
    if (normalizedQuery.isEmpty) {
      return CollectionResult<SeerrCatalogueItem>.success(
        actionType: request.actionType,
        items: const <SeerrCatalogueItem>[],
        totalCount: 0,
        page: request.page,
        pageSize: request.pageSize,
      );
    }

    // WHY: Passing the pre-encoded query string directly in `endpointPath`
    // with an empty `queryParameters` map bypasses `Dio`'s
    // `Transformer.urlEncodeQueryMap`, which would otherwise form-encode spaces
    // as `+` (rejected by Seerr's `express-openapi-validator` with HTTP 400) or
    // double-encode already percent-encoded `%` sequences into `%25`. Because
    // `searchRequestPath` is strictly relative (`api/v1/search?...`) and
    // `SeerrDioClientFactory` guarantees a trailing-slash `baseUrl`,
    // `RequestOptions.uri` still preserves any reverse-proxy subpath.
    final String searchRequestPath =
        SeerrSearchQueryBuilder.buildSearchRequestPath(request);

    return _executePaginatedMediaQuery(
      canonicalServerUrl: validation.canonicalUrl!,
      sessionCookie: validation.sessionCookie!,
      endpointPath: searchRequestPath,
      queryParameters: const <String, Object?>{},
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

  OpenfinError _buildInvalidPaginationError(String requestName) {
    return OpenfinError(
      code: OpenfinErrorCodes.seerrUnexpectedResponse,
      localizationKey: OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
      technicalMessage:
          '$requestName requires strictly positive page and pageSize values '
          '(>= 1).',
    );
  }

  static SeerrMediaType? _parseMediaType(String rawMediaType) {
    return switch (rawMediaType.trim().toLowerCase()) {
      'movie' => SeerrMediaType.movie,
      'tv' => SeerrMediaType.tv,
      _ => null,
    };
  }

  static SeerrMediaAvailabilityStatus _resolveUserRequestStatus({
    required int? mediaStatus,
    required int? requestStatus,
  }) {
    final SeerrMediaAvailabilityStatus mappedMediaStatus =
        SeerrCatalogueItemMapper.mapAvailabilityStatus(mediaStatus);
    if (mappedMediaStatus != SeerrMediaAvailabilityStatus.unknown) {
      return mappedMediaStatus;
    }
    return switch (requestStatus) {
      1 => SeerrMediaAvailabilityStatus.pending,
      2 => SeerrMediaAvailabilityStatus.requested,
      _ => SeerrMediaAvailabilityStatus.unknown,
    };
  }

  static String? _normalizeTmdbImageUrl({
    required String? rawPath,
    required String baseUrl,
  }) {
    if (rawPath == null) {
      return null;
    }
    final String trimmed = rawPath.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '$baseUrl$trimmed';
    }
    return null;
  }

  static int? _parseYear(String? rawDate) {
    if (rawDate == null || rawDate.length < 4) {
      return null;
    }
    return int.tryParse(rawDate.substring(0, 4));
  }

  void _closeClientIfOwned(Dio dioClient) {
    if (_clientFactory.httpClientAdapter == null) {
      dioClient.close();
    }
  }
}
