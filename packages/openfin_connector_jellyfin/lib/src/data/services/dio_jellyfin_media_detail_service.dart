import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/jellyfin_http_client_config.dart';
import '../client/jellyfin_api_paths.dart';
import '../client/jellyfin_authorization_header_builder.dart';
import '../client/jellyfin_dio_client_factory.dart';
import '../client/jellyfin_dio_error_mapper.dart';
import '../dtos/jellyfin_items_envelope_dto.dart';
import '../dtos/jellyfin_local_trailer_dto.dart';
import '../dtos/jellyfin_media_detail_dto.dart';
import '../mappers/jellyfin_episode_item_mapper.dart';
import '../mappers/jellyfin_media_detail_mapper.dart';
import '../mappers/jellyfin_season_item_mapper.dart';
import '../mappers/jellyfin_trailer_mapper.dart';

/// `dio`-backed implementation of [JellyfinMediaDetailService] fetching full
/// Jellyfin Movie/Series detail records, seasons, episodes, NextUp targets,
/// favorite/played mutations, and TMDB/IMDb cross-link lookups over mandatory
/// HTTPS.
///
/// ### Key Invariants
/// - **HTTPS-only**: Rejects cleartext `http://` and malformed URLs via
///   [OpenfinServerUrlValidator] before creating any HTTP client.
/// - **Reverse-Proxy Subpath Safe**: Uses strictly relative [JellyfinApiPaths]
///   and `JellyfinImageUrlBuilder` so subpaths such as `/jellyfin` are
///   preserved.
/// - **Typed Failure Mapping**: Never throws raw `DioException` or
///   `FormatException` across package boundaries; every failure returns a
///   structured `BaseResult` subclass (`ObjectResult`, `CollectionResult`, or
///   `ActionResult`).
final class DioJellyfinMediaDetailService
    implements JellyfinMediaDetailService {
  /// Creates a [DioJellyfinMediaDetailService] with optional [clientConfig]
  /// and injectable [httpClientAdapter] for deterministic unit testing.
  DioJellyfinMediaDetailService({
    JellyfinHttpClientConfig clientConfig = const JellyfinHttpClientConfig(),
    HttpClientAdapter? httpClientAdapter,
  }) : _clientConfig = clientConfig,
       _clientFactory = JellyfinDioClientFactory(
         clientConfig: clientConfig,
         httpClientAdapter: httpClientAdapter,
       );

  static const String _authorizationHeaderName = 'Authorization';
  static const int _httpNotFound = 404;

  static const String _detailFields =
      'Overview,Genres,ProviderIds,Taglines,MediaSources,MediaStreams,'
      'OfficialRating,ChildCount,DateCreated,RemoteTrailers';

  final JellyfinHttpClientConfig _clientConfig;
  final JellyfinDioClientFactory _clientFactory;

  @override
  Future<ObjectResult<JellyfinMediaDetail>> getMediaDetail(
    GetJellyfinMediaDetailRequest request,
  ) async {
    final _ValidatedJellyfinSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
      requiredIdentifier: request.itemId,
      identifierName: 'itemId',
    );
    if (validated.validationError != null) {
      return ObjectResult<JellyfinMediaDetail>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final String canonicalServerUrl = validated.canonicalServerUrl!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        JellyfinApiPaths.userItem(
          validated.userId!,
          validated.requiredIdentifier!,
        ),
        queryParameters: const <String, Object?>{'Fields': _detailFields},
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );
      final JellyfinMediaDetailDto detailDto = JellyfinMediaDetailDto.fromJson(
        response.data,
      );
      final JellyfinMediaDetail detail = JellyfinMediaDetailMapper.toDomain(
        dto: detailDto,
        canonicalServerUrl: canonicalServerUrl,
      );
      return ObjectResult<JellyfinMediaDetail>.success(
        actionType: request.actionType,
        data: detail,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return ObjectResult<JellyfinMediaDetail>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinMediaDetail>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<CollectionResult<JellyfinSeasonItem>> getSeriesSeasons(
    GetJellyfinSeriesSeasonsRequest request,
  ) async {
    final _ValidatedJellyfinSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
      requiredIdentifier: request.seriesId,
      identifierName: 'seriesId',
    );
    if (validated.validationError != null) {
      return CollectionResult<JellyfinSeasonItem>.failure(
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
        JellyfinApiPaths.showSeasons(validated.requiredIdentifier!),
        queryParameters: <String, Object?>{
          'userId': validated.userId!,
          'fields': 'ItemCounts,UserData',
        },
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );
      final JellyfinItemsEnvelopeDto envelope =
          JellyfinItemsEnvelopeDto.fromJson(response.data);
      final List<JellyfinSeasonItem> seasons =
          JellyfinSeasonItemMapper.toDomainList(envelope.items);
      return CollectionResult<JellyfinSeasonItem>.success(
        actionType: request.actionType,
        items: seasons,
        totalCount: seasons.length,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return CollectionResult<JellyfinSeasonItem>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<JellyfinSeasonItem>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<CollectionResult<JellyfinEpisodeItem>> getSeasonEpisodes(
    GetJellyfinSeasonEpisodesRequest request,
  ) async {
    final _ValidatedJellyfinSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
      requiredIdentifier: request.seriesId,
      identifierName: 'seriesId',
    );
    if (validated.validationError != null) {
      return CollectionResult<JellyfinEpisodeItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final String trimmedSeasonId = request.seasonId.trim();
    if (trimmedSeasonId.isEmpty) {
      return CollectionResult<JellyfinEpisodeItem>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.jellyfinUnexpectedResponse,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
          technicalMessage:
              'GetJellyfinSeasonEpisodesRequest requires a non-empty seasonId.',
        ),
      );
    }

    final String canonicalServerUrl = validated.canonicalServerUrl!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        JellyfinApiPaths.showEpisodes(validated.requiredIdentifier!),
        queryParameters: <String, Object?>{
          'userId': validated.userId!,
          'seasonId': trimmedSeasonId,
          'fields': 'Overview,PrimaryImageAspectRatio,MediaSources',
        },
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );
      final JellyfinItemsEnvelopeDto envelope =
          JellyfinItemsEnvelopeDto.fromJson(response.data);
      final List<JellyfinEpisodeItem> episodes =
          JellyfinEpisodeItemMapper.toDomainList(
            rawItems: envelope.items,
            canonicalServerUrl: canonicalServerUrl,
            fallbackSeriesId: validated.requiredIdentifier!,
            fallbackSeasonId: trimmedSeasonId,
          );
      return CollectionResult<JellyfinEpisodeItem>.success(
        actionType: request.actionType,
        items: episodes,
        totalCount: episodes.length,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return CollectionResult<JellyfinEpisodeItem>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<JellyfinEpisodeItem>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<ObjectResult<JellyfinEpisodeItem?>> getNextUpEpisode(
    GetJellyfinNextUpRequest request,
  ) async {
    final _ValidatedJellyfinSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
      requiredIdentifier: request.seriesId,
      identifierName: 'seriesId',
    );
    if (validated.validationError != null) {
      return ObjectResult<JellyfinEpisodeItem?>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final String canonicalServerUrl = validated.canonicalServerUrl!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        JellyfinApiPaths.showsNextUp,
        queryParameters: <String, Object?>{
          'userId': validated.userId!,
          'seriesId': validated.requiredIdentifier!,
          'limit': 1,
          'fields': 'Overview,MediaSources',
        },
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );
      final JellyfinItemsEnvelopeDto envelope =
          JellyfinItemsEnvelopeDto.fromJson(response.data);
      final List<JellyfinEpisodeItem> episodes =
          JellyfinEpisodeItemMapper.toDomainList(
            rawItems: envelope.items,
            canonicalServerUrl: canonicalServerUrl,
            fallbackSeriesId: validated.requiredIdentifier!,
          );
      return ObjectResult<JellyfinEpisodeItem?>.success(
        actionType: request.actionType,
        data: episodes.isNotEmpty ? episodes.first : null,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return ObjectResult<JellyfinEpisodeItem?>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinEpisodeItem?>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<ActionResult> toggleFavorite(
    ToggleJellyfinFavoriteRequest request,
  ) async {
    final _ValidatedJellyfinSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
      requiredIdentifier: request.itemId,
      identifierName: 'itemId',
    );
    if (validated.validationError != null) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    final String path = JellyfinApiPaths.userFavoriteItem(
      validated.userId!,
      validated.requiredIdentifier!,
    );
    final Options authOptions = _buildAuthOptions(
      deviceId: validated.deviceId!,
      accessToken: validated.accessToken!,
    );

    try {
      if (request.isFavorite) {
        await dioClient.post<Object?>(path, options: authOptions);
      } else {
        await dioClient.delete<Object?>(path, options: authOptions);
      }
      return ActionResult.success(actionType: request.actionType);
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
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
  Future<ActionResult> togglePlayed(ToggleJellyfinPlayedRequest request) async {
    final _ValidatedJellyfinSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
      requiredIdentifier: request.itemId,
      identifierName: 'itemId',
    );
    if (validated.validationError != null) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    final String path = JellyfinApiPaths.userPlayedItem(
      validated.userId!,
      validated.requiredIdentifier!,
    );
    final Options authOptions = _buildAuthOptions(
      deviceId: validated.deviceId!,
      accessToken: validated.accessToken!,
    );

    try {
      if (request.isPlayed) {
        await dioClient.post<Object?>(path, options: authOptions);
      } else {
        await dioClient.delete<Object?>(path, options: authOptions);
      }
      return ActionResult.success(actionType: request.actionType);
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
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
  Future<ObjectResult<JellyfinCrossLinkMatch?>> findItemByExternalIds(
    FindJellyfinItemByExternalIdsRequest request,
  ) async {
    final _ValidatedJellyfinSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
    );
    if (validated.validationError != null) {
      return ObjectResult<JellyfinCrossLinkMatch?>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    if (request.tmdbId <= 0) {
      return ObjectResult<JellyfinCrossLinkMatch?>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.jellyfinUnexpectedResponse,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
          technicalMessage:
              'FindJellyfinItemByExternalIdsRequest requires a positive '
              'tmdbId.',
        ),
      );
    }

    final bool expectsSeries = request.mediaType == SeerrMediaType.tv;
    final String? trimmedImdbId = request.imdbId?.trim();
    final List<String> providerFilters = <String>[
      'tmdb.${request.tmdbId}',
      if (trimmedImdbId != null && trimmedImdbId.isNotEmpty)
        'imdb.$trimmedImdbId',
    ];

    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        JellyfinApiPaths.userItems(validated.userId!),
        queryParameters: <String, Object?>{
          'Recursive': true,
          'IncludeItemTypes': expectsSeries ? 'Series' : 'Movie',
          'AnyProviderIdEquals': providerFilters.join(','),
          'Fields': 'ProviderIds',
          'Limit': 5,
        },
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );
      final JellyfinItemsEnvelopeDto envelope =
          JellyfinItemsEnvelopeDto.fromJson(response.data);
      final JellyfinCrossLinkMatch? matchedItem = _resolveCrossLinkMatch(
        rawItems: envelope.items,
        expectsSeries: expectsSeries,
        targetTmdbId: request.tmdbId,
        targetImdbId: trimmedImdbId,
      );
      return ObjectResult<JellyfinCrossLinkMatch?>.success(
        actionType: request.actionType,
        data: matchedItem,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return ObjectResult<JellyfinCrossLinkMatch?>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinCrossLinkMatch?>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<CollectionResult<MediaTrailerSource>> getLocalTrailers(
    GetJellyfinLocalTrailersRequest request,
  ) async {
    final _ValidatedJellyfinSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
      requiredIdentifier: request.itemId,
      identifierName: 'itemId',
    );
    if (validated.validationError != null) {
      return CollectionResult<MediaTrailerSource>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final String canonicalServerUrl = validated.canonicalServerUrl!;
    final String authorizationHeader =
        JellyfinAuthorizationHeaderBuilder.buildHeader(
          clientName: _clientConfig.clientName,
          deviceName: _clientConfig.deviceName,
          deviceId: validated.deviceId!,
          clientVersion: _clientConfig.clientVersion,
          accessToken: validated.accessToken!,
        );
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      // WHY: Read-only GET on LocalTrailers builds direct-stream URLs without
      // invoking PlaybackInfo or Sessions/Playing*, guaranteeing parent Movie
      // and Series watched status and resume positions remain untouched.
      final Response<Object?> response = await dioClient.get<Object?>(
        JellyfinApiPaths.userItemLocalTrailers(
          validated.userId!,
          validated.requiredIdentifier!,
        ),
        options: Options(
          headers: <String, Object?>{
            _authorizationHeaderName: authorizationHeader,
          },
        ),
      );
      final Object? rawData = response.data;
      if (rawData is! List<Object?>) {
        throw const FormatException(
          'Jellyfin LocalTrailers response is not a JSON array.',
        );
      }
      final List<JellyfinLocalTrailerDto> parsedDtos =
          <JellyfinLocalTrailerDto>[];
      for (final Object? entry in rawData) {
        final JellyfinLocalTrailerDto? trailerDto =
            JellyfinLocalTrailerDto.tryFromJson(entry);
        if (trailerDto != null) {
          parsedDtos.add(trailerDto);
        }
      }
      final List<MediaTrailerSource> trailers =
          JellyfinTrailerMapper.mapLocalTrailers(
            localTrailers: parsedDtos,
            canonicalServerUrl: canonicalServerUrl,
            accessToken: validated.accessToken!,
            authorizationHeader: authorizationHeader,
          );
      return CollectionResult<MediaTrailerSource>.success(
        actionType: request.actionType,
        items: trailers,
        totalCount: trailers.length,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return CollectionResult<MediaTrailerSource>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<MediaTrailerSource>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  /// Verifies returned Jellyfin candidates against [targetTmdbId] or
  /// [targetImdbId] client-side before returning a [JellyfinCrossLinkMatch].
  ///
  /// WHY: Older or misconfigured Jellyfin builds can ignore
  /// `AnyProviderIdEquals` and return unrelated library items. Checking the
  /// returned item's `ProviderIds` (preferring an exact TMDB match first, then
  /// IMDb) prevents false-positive *"Open on Jellyfin"* cross-links.
  JellyfinCrossLinkMatch? _resolveCrossLinkMatch({
    required List<Object?> rawItems,
    required bool expectsSeries,
    required int targetTmdbId,
    required String? targetImdbId,
  }) {
    final String expectedTmdbString = '$targetTmdbId';
    final String? normalizedTargetImdb =
        targetImdbId != null && targetImdbId.isNotEmpty
        ? targetImdbId.toLowerCase()
        : null;

    JellyfinCrossLinkMatch? imdbFallbackMatch;

    for (final Object? rawEntry in rawItems) {
      if (rawEntry is! Map<Object?, Object?>) {
        continue;
      }
      final Object? rawId = rawEntry['Id'];
      final Object? rawName = rawEntry['Name'];
      if (rawId is! String ||
          rawId.trim().isEmpty ||
          rawName is! String ||
          rawName.trim().isEmpty) {
        continue;
      }

      final Object? rawType = rawEntry['Type'];
      final bool itemIsSeries = rawType is String
          ? rawType.trim().toLowerCase() == 'series'
          : expectsSeries;

      final Object? rawProviderIds = rawEntry['ProviderIds'];
      if (rawProviderIds is! Map<Object?, Object?>) {
        continue;
      }

      String? candidateTmdb;
      String? candidateImdb;
      for (final MapEntry<Object?, Object?> entry in rawProviderIds.entries) {
        if (entry.key is! String || entry.value is! String) {
          continue;
        }
        final String key = (entry.key! as String).trim().toLowerCase();
        final String value = (entry.value! as String).trim();
        if (key == 'tmdb') {
          candidateTmdb = value;
        } else if (key == 'imdb') {
          candidateImdb = value.toLowerCase();
        }
      }

      if (candidateTmdb == expectedTmdbString) {
        return JellyfinCrossLinkMatch(
          jellyfinItemId: rawId.trim(),
          isSeries: itemIsSeries,
          title: rawName.trim(),
        );
      }

      if (imdbFallbackMatch == null &&
          normalizedTargetImdb != null &&
          candidateImdb == normalizedTargetImdb) {
        imdbFallbackMatch = JellyfinCrossLinkMatch(
          jellyfinItemId: rawId.trim(),
          isSeries: itemIsSeries,
          title: rawName.trim(),
        );
      }
    }

    return imdbFallbackMatch;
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
          code: OpenfinErrorCodes.jellyfinItemNotFound,
          localizationKey: OpenfinErrorLocalizationKeys.jellyfinItemNotFound,
          technicalMessage: 'Requested Jellyfin item was not found (HTTP 404).',
          cause: dioException,
          stackTrace: stackTrace,
        ),
      );
    }

    return JellyfinDioErrorMapper.mapDioException(
      dioException,
      isAuthenticationAttempt: false,
      stackTrace: stackTrace,
    );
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

  _ValidatedJellyfinSession _validateSessionInputs({
    required String serverUrl,
    required String userId,
    required String deviceId,
    required String accessToken,
    String? requiredIdentifier,
    String? identifierName,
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
          requiredIdentifier: null,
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
        requiredIdentifier: null,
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
        requiredIdentifier: null,
        validationError: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Jellyfin media detail requests require non-empty userId, '
              'deviceId, and accessToken.',
        ),
      );
    }

    String? trimmedRequiredIdentifier;
    if (identifierName != null) {
      trimmedRequiredIdentifier = requiredIdentifier?.trim() ?? '';
      if (trimmedRequiredIdentifier.isEmpty) {
        return (
          canonicalServerUrl: null,
          userId: null,
          deviceId: null,
          accessToken: null,
          requiredIdentifier: null,
          validationError: OpenfinError(
            code: OpenfinErrorCodes.jellyfinUnexpectedResponse,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
            technicalMessage:
                'Jellyfin media detail request requires a non-empty '
                '$identifierName.',
          ),
        );
      }
    }

    return (
      canonicalServerUrl: canonicalServerUrl,
      userId: trimmedUserId,
      deviceId: trimmedDeviceId,
      accessToken: trimmedAccessToken,
      requiredIdentifier: trimmedRequiredIdentifier,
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

typedef _ValidatedJellyfinSession = ({
  String? canonicalServerUrl,
  String? userId,
  String? deviceId,
  String? accessToken,
  String? requiredIdentifier,
  OpenfinError? validationError,
});
