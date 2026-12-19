import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/jellyfin_http_client_config.dart';
import '../client/jellyfin_api_paths.dart';
import '../client/jellyfin_authorization_header_builder.dart';
import '../client/jellyfin_dio_client_factory.dart';
import '../client/jellyfin_dio_error_mapper.dart';
import '../dtos/jellyfin_items_envelope_dto.dart';
import '../mappers/jellyfin_recommendation_seed_mapper.dart';

/// `dio`-backed implementation of [JellyfinRecommendationSeedService] querying
/// a Jellyfin user's recently played and favorited movies/series to seed
/// contextualized Seerr recommendations over mandatory HTTPS.
///
/// // WHY: Jellyfin watch history is the highest-signal source for
/// // "Because you watched {title}" recommendations. We query recently played
/// // items first (`Filters=IsPlayed`, `SortBy=DatePlayed`, `Descending`) with
/// // 2x fetch headroom so items missing `ProviderIds.Tmdb` (such as home
/// // videos or unmatched files) can be filtered out while still returning up
/// // to `request.limit` valid TMDB seeds. When played items yield fewer than
/// // `request.limit` valid seeds (for example on a brand-new watch profile),
/// // we perform a second query for `Filters=IsFavorite` and append
/// // deduplicated favorite seeds.
final class DioJellyfinRecommendationSeedService
    implements JellyfinRecommendationSeedService {
  /// Creates a [DioJellyfinRecommendationSeedService] with optional
  /// [clientConfig] and injectable [httpClientAdapter] for deterministic tests.
  DioJellyfinRecommendationSeedService({
    JellyfinHttpClientConfig clientConfig = const JellyfinHttpClientConfig(),
    HttpClientAdapter? httpClientAdapter,
  }) : _clientConfig = clientConfig,
       _clientFactory = JellyfinDioClientFactory(
         clientConfig: clientConfig,
         httpClientAdapter: httpClientAdapter,
       );

  static const String _authorizationHeaderName = 'Authorization';
  static const int _fetchHeadroomMultiplier = 2;

  final JellyfinHttpClientConfig _clientConfig;
  final JellyfinDioClientFactory _clientFactory;

  @override
  Future<CollectionResult<JellyfinRecommendationSeed>> getRecommendationSeeds(
    GetJellyfinRecommendationSeedsRequest request,
  ) async {
    if (request.limit <= 0) {
      return CollectionResult<JellyfinRecommendationSeed>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.jellyfinUnexpectedResponse,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
          technicalMessage:
              'GetJellyfinRecommendationSeedsRequest requires a strictly '
              'positive limit.',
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
      return CollectionResult<JellyfinRecommendationSeed>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final Dio dioClient = _clientFactory.createClient(
      validated.canonicalServerUrl!,
    );
    final Options authOptions = _buildAuthOptions(
      deviceId: validated.deviceId!,
      accessToken: validated.accessToken!,
    );
    final int queryLimit = request.limit * _fetchHeadroomMultiplier;

    try {
      final Set<String> seenKeys = <String>{};
      final List<JellyfinRecommendationSeed> combinedSeeds =
          <JellyfinRecommendationSeed>[];

      final Response<Object?> playedResponse = await dioClient.get<Object?>(
        JellyfinApiPaths.userItems(validated.userId!),
        queryParameters: <String, Object?>{
          'IncludeItemTypes': 'Movie,Series',
          'Recursive': true,
          'Filters': 'IsPlayed',
          'SortBy': 'DatePlayed',
          'SortOrder': 'Descending',
          'Fields': 'ProviderIds',
          'Limit': queryLimit,
        },
        options: authOptions,
      );
      final JellyfinItemsEnvelopeDto playedEnvelope =
          JellyfinItemsEnvelopeDto.fromJson(playedResponse.data);
      combinedSeeds.addAll(
        JellyfinRecommendationSeedMapper.toDomainList(
          rawItems: playedEnvelope.items,
          limit: request.limit,
          seenCompositeKeys: seenKeys,
        ),
      );

      final int remainingCapacity = request.limit - combinedSeeds.length;
      if (remainingCapacity > 0) {
        final Response<Object?> favoritesResponse = await dioClient
            .get<Object?>(
              JellyfinApiPaths.userItems(validated.userId!),
              queryParameters: <String, Object?>{
                'IncludeItemTypes': 'Movie,Series',
                'Recursive': true,
                'Filters': 'IsFavorite',
                'SortBy': 'DateCreated',
                'SortOrder': 'Descending',
                'Fields': 'ProviderIds',
                'Limit': queryLimit,
              },
              options: authOptions,
            );
        final JellyfinItemsEnvelopeDto favoritesEnvelope =
            JellyfinItemsEnvelopeDto.fromJson(favoritesResponse.data);
        combinedSeeds.addAll(
          JellyfinRecommendationSeedMapper.toDomainList(
            rawItems: favoritesEnvelope.items,
            limit: remainingCapacity,
            seenCompositeKeys: seenKeys,
          ),
        );
      }

      return CollectionResult<JellyfinRecommendationSeed>.success(
        actionType: request.actionType,
        items: combinedSeeds,
        totalCount: combinedSeeds.length,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          JellyfinDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
            stackTrace: stackTrace,
          );
      return CollectionResult<JellyfinRecommendationSeed>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<JellyfinRecommendationSeed>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.jellyfinUnexpectedResponse,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
          technicalMessage: formatException.message,
          cause: formatException,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Releases any owned pooled HTTP adapter without touching an externally
  /// injected shared adapter.
  void close({bool force = false}) {
    _clientFactory.close(force: force);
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
              'Jellyfin recommendation seed requests require non-empty '
              'userId, deviceId, and accessToken.',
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
}
