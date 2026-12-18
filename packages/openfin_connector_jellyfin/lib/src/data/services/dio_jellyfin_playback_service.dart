import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/jellyfin_http_client_config.dart';
import '../client/jellyfin_api_paths.dart';
import '../client/jellyfin_authorization_header_builder.dart';
import '../client/jellyfin_dio_client_factory.dart';
import '../client/jellyfin_dio_error_mapper.dart';
import '../dtos/jellyfin_items_envelope_dto.dart';
import '../dtos/jellyfin_media_segment_dto.dart';
import '../dtos/jellyfin_playback_info_dto.dart';
import '../mappers/jellyfin_cast_device_profile_builder.dart';
import '../mappers/jellyfin_libmpv_device_profile_builder.dart';
import '../mappers/jellyfin_media_segment_mapper.dart';
import '../mappers/jellyfin_next_episode_resolver.dart';
import '../mappers/jellyfin_playback_info_mapper.dart';

/// `dio`-backed implementation of [JellyfinPlaybackService] handling stream
/// negotiation (`PlaybackInfo`), playback lifecycle reporting
/// (`Sessions/Playing`), Intro/Outro/Recap `MediaSegments` queries, and
/// cross-season next-episode resolution over mandatory HTTPS.
///
/// ### Key Invariants
/// - **HTTPS-only**: Rejects cleartext `http://` and malformed server URLs via
///   [OpenfinServerUrlValidator] prior to creating any HTTP client.
/// - **Reverse-Proxy Subpath Safe**: Uses strictly relative [JellyfinApiPaths]
///   and `JellyfinPlaybackInfoMapper.resolveSubpathSafeUrl`.
/// - **Silent `MediaSegments` Degradation**: HTTP `404` and `501` responses
///   from `GET MediaSegments/{itemId}` return an empty
///   `CollectionResult.success` so older servers or installations without the
///   MediaSegments plugin never display error banners.
final class DioJellyfinPlaybackService implements JellyfinPlaybackService {
  /// Creates a [DioJellyfinPlaybackService] with optional [clientConfig] and
  /// injectable [httpClientAdapter] for deterministic unit testing.
  DioJellyfinPlaybackService({
    JellyfinHttpClientConfig clientConfig = const JellyfinHttpClientConfig(),
    HttpClientAdapter? httpClientAdapter,
  }) : _clientConfig = clientConfig,
       _clientFactory = JellyfinDioClientFactory(
         clientConfig: clientConfig,
         httpClientAdapter: httpClientAdapter,
       );

  static const String _authorizationHeaderName = 'Authorization';
  static const int _httpNotFound = 404;
  static const int _httpNotImplemented = 501;

  final JellyfinHttpClientConfig _clientConfig;
  final JellyfinDioClientFactory _clientFactory;

  @override
  Future<ObjectResult<JellyfinPlaybackInfo>> getPlaybackInfo(
    GetJellyfinPlaybackInfoRequest request,
  ) async {
    final _ValidatedPlaybackSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
      requiredIdentifier: request.itemId,
      identifierName: 'itemId',
    );
    if (validated.validationError != null) {
      return ObjectResult<JellyfinPlaybackInfo>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final String canonicalServerUrl = validated.canonicalServerUrl!;
    final String itemId = validated.requiredIdentifier!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      // WHY: Explicit manual quality presets supply `maxStreamingBitrate`
      // (and optionally `maxVideoHeight`). Disabling Direct Play and Direct
      // Stream whenever a bitrate cap or `forceTranscoding` is active ensures
      // Jellyfin consistently negotiates a server-side HLS transcode capped to
      // the user's selected quality ladder rather than returning an unscaled
      // direct stream, while Auto mode (`maxStreamingBitrate == null &&
      // !forceTranscoding`) restores zero-transcode Direct Play.
      final bool shouldDisableDirectPlay =
          request.forceTranscoding || request.maxStreamingBitrate != null;

      final Map<String, Object?> requestBody = <String, Object?>{
        'UserId': validated.userId!,
        'StartTimeTicks': request.startTimeTicks,
        'AutoOpenLiveStream': true,
        'EnableDirectPlay': !shouldDisableDirectPlay,
        'EnableDirectStream': !shouldDisableDirectPlay,
        'EnableTranscoding': true,
        if (request.audioStreamIndex != null)
          'AudioStreamIndex': request.audioStreamIndex,
        if (request.subtitleStreamIndex != null)
          'SubtitleStreamIndex': request.subtitleStreamIndex,
        if (request.mediaSourceId != null &&
            request.mediaSourceId!.trim().isNotEmpty)
          'MediaSourceId': request.mediaSourceId!.trim(),
        if (request.maxStreamingBitrate != null)
          'MaxStreamingBitrate': request.maxStreamingBitrate,
        'DeviceProfile':
            request.profileTarget == JellyfinPlaybackProfileTarget.libmpv
            ? JellyfinLibmpvDeviceProfileBuilder.build(
                maxStreamingBitrate: request.maxStreamingBitrate,
                maxVideoHeight: request.maxVideoHeight,
                forceTranscoding: request.forceTranscoding,
              )
            : JellyfinCastDeviceProfileBuilder.build(
                target: request.profileTarget,
                maxStreamingBitrate: request.maxStreamingBitrate,
                maxVideoHeight: request.maxVideoHeight,
                forceTranscoding: request.forceTranscoding,
              ),
      };

      final Response<Object?> response = await dioClient.post<Object?>(
        JellyfinApiPaths.itemPlaybackInfo(itemId),
        queryParameters: <String, Object?>{'userId': validated.userId!},
        data: requestBody,
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );

      final JellyfinPlaybackInfoDto dto = JellyfinPlaybackInfoDto.fromJson(
        response.data,
      );
      final JellyfinPlaybackInfo playbackInfo =
          JellyfinPlaybackInfoMapper.toDomain(
            dto: dto,
            canonicalServerUrl: canonicalServerUrl,
            itemId: itemId,
            accessToken: validated.accessToken!,
            forceTranscoding: shouldDisableDirectPlay,
          );

      if (playbackInfo.sources.isEmpty) {
        return ObjectResult<JellyfinPlaybackInfo>.failure(
          actionType: request.actionType,
          error: const OpenfinError(
            code: OpenfinErrorCodes.jellyfinNoPlayableMediaSource,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinNoPlayableMediaSource,
            technicalMessage:
                'Jellyfin PlaybackInfo returned no playable media sources.',
          ),
        );
      }

      return ObjectResult<JellyfinPlaybackInfo>.success(
        actionType: request.actionType,
        data: playbackInfo,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return ObjectResult<JellyfinPlaybackInfo>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinPlaybackInfo>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<ActionResult> reportPlaybackStart(
    ReportJellyfinPlaybackStartRequest request,
  ) async {
    final _ValidatedPlaybackSession validated = _validateSessionInputs(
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
    try {
      await dioClient.post<Object?>(
        JellyfinApiPaths.sessionsPlaying,
        data: <String, Object?>{
          'ItemId': validated.requiredIdentifier!,
          'MediaSourceId': request.mediaSourceId,
          'PlaySessionId': request.playSessionId,
          'PositionTicks': request.positionTicks,
          'PlayMethod': request.playMethod.apiValue,
          'IsPaused': request.isPaused,
          'CanSeek': request.canSeek,
          if (request.audioStreamIndex != null)
            'AudioStreamIndex': request.audioStreamIndex,
          if (request.subtitleStreamIndex != null)
            'SubtitleStreamIndex': request.subtitleStreamIndex,
        },
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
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
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<ActionResult> reportPlaybackProgress(
    ReportJellyfinPlaybackProgressRequest request,
  ) async {
    final _ValidatedPlaybackSession validated = _validateSessionInputs(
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
    try {
      await dioClient.post<Object?>(
        JellyfinApiPaths.sessionsPlayingProgress,
        data: <String, Object?>{
          'ItemId': validated.requiredIdentifier!,
          'MediaSourceId': request.mediaSourceId,
          'PlaySessionId': request.playSessionId,
          'PositionTicks': request.positionTicks,
          'PlayMethod': request.playMethod.apiValue,
          'EventName': request.eventName.apiValue,
          'IsPaused': request.isPaused,
          'CanSeek': request.canSeek,
          if (request.audioStreamIndex != null)
            'AudioStreamIndex': request.audioStreamIndex,
          if (request.subtitleStreamIndex != null)
            'SubtitleStreamIndex': request.subtitleStreamIndex,
        },
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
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
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<ActionResult> reportPlaybackStopped(
    ReportJellyfinPlaybackStoppedRequest request,
  ) async {
    final _ValidatedPlaybackSession validated = _validateSessionInputs(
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
    try {
      await dioClient.post<Object?>(
        JellyfinApiPaths.sessionsPlayingStopped,
        data: <String, Object?>{
          'ItemId': validated.requiredIdentifier!,
          'MediaSourceId': request.mediaSourceId,
          'PlaySessionId': request.playSessionId,
          'PositionTicks': request.positionTicks,
        },
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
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
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<CollectionResult<JellyfinMediaSegment>> getMediaSegments(
    GetJellyfinMediaSegmentsRequest request,
  ) async {
    final _ValidatedPlaybackSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
      requiredIdentifier: request.itemId,
      identifierName: 'itemId',
    );
    if (validated.validationError != null) {
      return CollectionResult<JellyfinMediaSegment>.failure(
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
        JellyfinApiPaths.mediaSegments(validated.requiredIdentifier!),
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );
      final JellyfinItemsEnvelopeDto envelope =
          JellyfinItemsEnvelopeDto.fromJson(response.data);
      final List<JellyfinMediaSegmentDto> dtos = <JellyfinMediaSegmentDto>[
        for (final Object? entry in envelope.items)
          if (entry is Map<Object?, Object?>)
            JellyfinMediaSegmentDto.fromJson(entry),
      ];
      final List<JellyfinMediaSegment> segments =
          JellyfinMediaSegmentMapper.toDomainList(dtos);
      return CollectionResult<JellyfinMediaSegment>.success(
        actionType: request.actionType,
        items: segments,
        totalCount: segments.length,
      );
    } on DioException catch (dioException, stackTrace) {
      // WHY: Older Jellyfin servers (< 10.10) or servers without MediaSegments
      // providers return HTTP 404 or 501. Degrading silently to an empty
      // success list ensures playback continues uninterrupted without false
      // error overlays.
      final int? statusCode = dioException.response?.statusCode;
      if (dioException.type == DioExceptionType.badResponse &&
          (statusCode == _httpNotFound || statusCode == _httpNotImplemented)) {
        return CollectionResult<JellyfinMediaSegment>.success(
          actionType: request.actionType,
          items: const <JellyfinMediaSegment>[],
          totalCount: 0,
        );
      }

      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return CollectionResult<JellyfinMediaSegment>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return CollectionResult<JellyfinMediaSegment>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<ObjectResult<JellyfinNextEpisodeTarget?>> getNextEpisode(
    GetJellyfinNextEpisodeRequest request,
  ) async {
    final _ValidatedPlaybackSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
      requiredIdentifier: request.seriesId,
      identifierName: 'seriesId',
    );
    if (validated.validationError != null) {
      return ObjectResult<JellyfinNextEpisodeTarget?>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final String canonicalServerUrl = validated.canonicalServerUrl!;
    final String seriesId = validated.requiredIdentifier!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        JellyfinApiPaths.showEpisodes(seriesId),
        queryParameters: <String, Object?>{
          'userId': validated.userId!,
          'isMissing': false,
          'fields': 'Overview,PrimaryImageAspectRatio',
        },
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );
      final JellyfinItemsEnvelopeDto envelope =
          JellyfinItemsEnvelopeDto.fromJson(response.data);
      final JellyfinNextEpisodeTarget? nextEpisode =
          JellyfinNextEpisodeResolver.resolveNextEpisode(
            rawEpisodeItems: envelope.items,
            canonicalServerUrl: canonicalServerUrl,
            seriesId: seriesId,
            currentEpisodeId: request.currentEpisodeId.trim(),
            currentSeasonNumber: request.currentSeasonNumber,
            currentEpisodeNumber: request.currentEpisodeNumber,
          );
      return ObjectResult<JellyfinNextEpisodeTarget?>.success(
        actionType: request.actionType,
        data: nextEpisode,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return ObjectResult<JellyfinNextEpisodeTarget?>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinNextEpisodeTarget?>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
  }

  @override
  Future<ObjectResult<JellyfinAdjacentEpisodes>> getAdjacentEpisodes(
    GetJellyfinAdjacentEpisodesRequest request,
  ) async {
    final _ValidatedPlaybackSession validated = _validateSessionInputs(
      serverUrl: request.serverUrl,
      userId: request.userId,
      deviceId: request.deviceId,
      accessToken: request.accessToken,
      requiredIdentifier: request.seriesId,
      identifierName: 'seriesId',
    );
    if (validated.validationError != null) {
      return ObjectResult<JellyfinAdjacentEpisodes>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: validated.validationError!,
      );
    }

    final String canonicalServerUrl = validated.canonicalServerUrl!;
    final String seriesId = validated.requiredIdentifier!;
    final Dio dioClient = _clientFactory.createClient(canonicalServerUrl);
    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        JellyfinApiPaths.showEpisodes(seriesId),
        queryParameters: <String, Object?>{
          'userId': validated.userId!,
          'isMissing': false,
          'fields': 'Overview,PrimaryImageAspectRatio',
        },
        options: _buildAuthOptions(
          deviceId: validated.deviceId!,
          accessToken: validated.accessToken!,
        ),
      );
      final JellyfinItemsEnvelopeDto envelope =
          JellyfinItemsEnvelopeDto.fromJson(response.data);
      final JellyfinAdjacentEpisodes adjacentEpisodes =
          JellyfinNextEpisodeResolver.resolveAdjacentEpisodes(
            rawEpisodeItems: envelope.items,
            canonicalServerUrl: canonicalServerUrl,
            seriesId: seriesId,
            currentEpisodeId: request.currentEpisodeId.trim(),
            currentSeasonNumber: request.currentSeasonNumber,
            currentEpisodeNumber: request.currentEpisodeNumber,
          );
      return ObjectResult<JellyfinAdjacentEpisodes>.success(
        actionType: request.actionType,
        data: adjacentEpisodes,
      );
    } on DioException catch (dioException, stackTrace) {
      final ({ResultStatus status, OpenfinError error}) mappedFailure =
          _mapDioException(dioException, stackTrace);
      return ObjectResult<JellyfinAdjacentEpisodes>.failure(
        actionType: request.actionType,
        status: mappedFailure.status,
        error: mappedFailure.error,
      );
    } on FormatException catch (formatException, stackTrace) {
      return ObjectResult<JellyfinAdjacentEpisodes>.failure(
        actionType: request.actionType,
        error: _buildMalformedPayloadError(formatException, stackTrace),
      );
    } finally {
      _closeClientIfOwned(dioClient);
    }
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

  _ValidatedPlaybackSession _validateSessionInputs({
    required String serverUrl,
    required String userId,
    required String deviceId,
    required String accessToken,
    required String requiredIdentifier,
    required String identifierName,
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
              'Jellyfin playback requests require non-empty userId, deviceId, '
              'and accessToken.',
        ),
      );
    }

    final String trimmedIdentifier = requiredIdentifier.trim();
    final bool hasUnsafePathSegment =
        trimmedIdentifier.isEmpty ||
        trimmedIdentifier == '.' ||
        trimmedIdentifier == '..' ||
        trimmedIdentifier.contains('/') ||
        trimmedIdentifier.contains('\\');
    if (hasUnsafePathSegment) {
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
              'Jellyfin playback request requires a valid $identifierName.',
        ),
      );
    }

    return (
      canonicalServerUrl: canonicalServerUrl,
      userId: trimmedUserId,
      deviceId: trimmedDeviceId,
      accessToken: trimmedAccessToken,
      requiredIdentifier: trimmedIdentifier,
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

typedef _ValidatedPlaybackSession = ({
  String? canonicalServerUrl,
  String? userId,
  String? deviceId,
  String? accessToken,
  String? requiredIdentifier,
  OpenfinError? validationError,
});
