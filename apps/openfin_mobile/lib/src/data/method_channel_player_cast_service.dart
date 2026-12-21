import 'dart:async';

import 'package:flutter/services.dart';
import 'package:openfin_core/openfin_core.dart';

/// Platform-channel implementation of [PlayerCastService] bridging Flutter to
/// Android's `OpenfinCastBridge` (Google Cast SDK + MediaRouter) and iOS's
/// `OpenfinCastBridge` (`AVRoutePickerView` / `AVPlayer` AirPlay + conditional
/// Google Cast SDK).
final class MethodChannelPlayerCastService implements PlayerCastService {
  /// Creates a [MethodChannelPlayerCastService] with optional injectable
  /// [methodChannel] and [eventChannel] for deterministic unit testing.
  ///
  /// The native Cast [EventChannel] stream is attached lazily on the first
  /// Dart stream subscription or Cast operation so cold app startup avoids
  /// eager platform-channel/Cast SDK initialization overhead.
  MethodChannelPlayerCastService({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
    bool Function(String candidateUrl)? isAuthorizedLanRelayUrl,
  }) : _methodChannel =
           methodChannel ?? const MethodChannel(castMethodChannelName),
       _eventChannel = eventChannel ?? const EventChannel(castEventChannelName),
       _isAuthorizedLanRelayUrl = isAuthorizedLanRelayUrl {
    _sessionController = StreamController<CastSessionState>.broadcast(
      onListen: _ensureEventStreamAttached,
    );
    _devicesController = StreamController<List<CastDeviceDescriptor>>.broadcast(
      onListen: _ensureEventStreamAttached,
    );
  }

  /// Canonical Flutter MethodChannel name for Cast commands.
  static const String castMethodChannelName = 'com.openfin.openfin_mobile/cast';

  /// Canonical Flutter EventChannel name for Cast discovery and session events.
  static const String castEventChannelName =
      'com.openfin.openfin_mobile/cast_events';

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;
  final bool Function(String candidateUrl)? _isAuthorizedLanRelayUrl;
  late final StreamController<CastSessionState> _sessionController;
  late final StreamController<List<CastDeviceDescriptor>> _devicesController;

  StreamSubscription<Object?>? _eventSubscription;
  CastSessionState _currentSessionState = CastSessionState.disconnected;
  List<CastDeviceDescriptor> _currentDiscoveredDevices =
      const <CastDeviceDescriptor>[];
  bool _isDisposed = false;

  @override
  Stream<CastSessionState> get sessionStateStream => _sessionController.stream;

  @override
  CastSessionState get currentSessionState => _currentSessionState;

  @override
  Stream<List<CastDeviceDescriptor>> get discoveredDevicesStream =>
      _devicesController.stream;

  @override
  List<CastDeviceDescriptor> get currentDiscoveredDevices =>
      _currentDiscoveredDevices;

  @override
  Future<ObjectResult<bool>> isCastSupported(
    CheckCastSupportRequest request,
  ) async {
    try {
      final bool? isSupported = await _methodChannel.invokeMethod<bool>(
        'isCastSupported',
      );
      return ObjectResult<bool>.success(
        actionType: request.actionType,
        data: isSupported ?? false,
      );
    } on MissingPluginException {
      return ObjectResult<bool>.success(
        actionType: request.actionType,
        data: false,
      );
    } on PlatformException catch (platformError, stackTrace) {
      return ObjectResult<bool>.failure(
        actionType: request.actionType,
        error: _mapPlatformException(platformError, stackTrace),
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<bool>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerCastUnsupported,
          localizationKey: OpenfinErrorLocalizationKeys.playerCastUnsupported,
          technicalMessage: 'Failed to check Cast support: $caughtError',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ActionResult> startDiscovery(StartCastDiscoveryRequest request) async {
    return _invokeCommand(
      methodName: 'startDiscovery',
      actionType: request.actionType,
    );
  }

  @override
  Future<ActionResult> stopDiscovery(StopCastDiscoveryRequest request) async {
    return _invokeCommand(
      methodName: 'stopDiscovery',
      actionType: request.actionType,
    );
  }

  @override
  Future<ActionResult> connectDevice(ConnectCastDeviceRequest request) async {
    final String trimmedId = request.deviceId.trim();
    if (trimmedId.isEmpty) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerCastDeviceUnreachable,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastDeviceUnreachable,
          technicalMessage: 'Cast deviceId must not be empty.',
        ),
      );
    }
    return _invokeCommand(
      methodName: 'connectDevice',
      actionType: request.actionType,
      arguments: <String, Object?>{'deviceId': trimmedId},
    );
  }

  @override
  Future<ActionResult> disconnect(DisconnectCastSessionRequest request) async {
    return _invokeCommand(
      methodName: 'disconnect',
      actionType: request.actionType,
      arguments: <String, Object?>{
        'stopRemotePlayback': request.stopRemotePlayback,
      },
    );
  }

  @override
  Future<ActionResult> loadMedia(LoadCastMediaRequest request) async {
    // WHY (ADR-0005 / ADR-0015): All Cast media, subtitle, and artwork URLs
    // must use `https://` by default. Cleartext `http://` is permitted SOLELY
    // when `_isAuthorizedLanRelayUrl` confirms the URL matches Openfin's own
    // currently active, session-scoped RFC 1918 LAN Cast relay host, port, and
    // 256-bit `/c/<64-hex-token>/` prefix (zero arbitrary LAN/public HTTP).
    final ActionResult? mediaUrlRejection = _validateCastResourceUrl(
      rawUrl: request.mediaUrl,
      actionType: request.actionType,
      resourceLabel: 'media',
    );
    if (mediaUrlRejection != null) {
      return mediaUrlRejection;
    }

    for (final CastSubtitleTrackDescriptor track in request.subtitleTracks) {
      final ActionResult? subtitleRejection = _validateCastResourceUrl(
        rawUrl: track.url,
        actionType: request.actionType,
        resourceLabel: 'subtitle',
      );
      if (subtitleRejection != null) {
        return subtitleRejection;
      }
    }

    final String? trimmedArtworkUrl = request.artworkUrl?.trim();
    if (trimmedArtworkUrl != null && trimmedArtworkUrl.isNotEmpty) {
      final ActionResult? artworkRejection = _validateCastResourceUrl(
        rawUrl: trimmedArtworkUrl,
        actionType: request.actionType,
        resourceLabel: 'artwork',
      );
      if (artworkRejection != null) {
        return artworkRejection;
      }
    }

    final Uri parsedUri = Uri.parse(request.mediaUrl.trim());

    final List<Map<String, Object?>> serializedTracks = <Map<String, Object?>>[
      for (final CastSubtitleTrackDescriptor track in request.subtitleTracks)
        <String, Object?>{
          'trackId': track.trackId,
          'streamIndex': track.streamIndex,
          'url': track.url.trim(),
          'title': track.title,
          'languageCode': track.languageCode,
          'mimeType': track.mimeType,
        },
    ];

    return _invokeCommand(
      methodName: 'loadMedia',
      actionType: request.actionType,
      arguments: <String, Object?>{
        'mediaUrl': parsedUri.toString(),
        'contentType': request.contentType,
        'title': request.title,
        'subtitle': request.subtitle,
        'artworkUrl': trimmedArtworkUrl != null && trimmedArtworkUrl.isNotEmpty
            ? trimmedArtworkUrl
            : null,
        'startPositionMs': request.startPosition.inMilliseconds,
        'autoPlay': request.autoPlay,
        'subtitleTracks': serializedTracks,
        'activeSubtitleTrackId': request.activeSubtitleTrackId,
      },
    );
  }

  ActionResult? _validateCastResourceUrl({
    required String rawUrl,
    required ResultActionType actionType,
    required String resourceLabel,
  }) {
    final String trimmed = rawUrl.trim();
    final Uri? parsedUri = Uri.tryParse(trimmed);
    if (parsedUri != null &&
        parsedUri.scheme.toLowerCase() == 'https' &&
        parsedUri.host.isNotEmpty) {
      return null;
    }
    if (parsedUri != null &&
        parsedUri.scheme.toLowerCase() == 'http' &&
        (_isAuthorizedLanRelayUrl?.call(trimmed) ?? false)) {
      return null;
    }

    final bool isCleartext =
        OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(trimmed);
    return ActionResult.failure(
      actionType: actionType,
      status: ResultStatus.validationError,
      error: OpenfinError(
        code: isCleartext
            ? OpenfinErrorCodes.insecureHttpUrlRejected
            : OpenfinErrorCodes.playerCastMediaLoadFailed,
        localizationKey: isCleartext
            ? OpenfinErrorLocalizationKeys.insecureHttpUrlRejected
            : OpenfinErrorLocalizationKeys.playerCastMediaLoadFailed,
        technicalMessage:
            'Cast $resourceLabel URL must use HTTPS or an authorized active '
            'Openfin VPN LAN Cast relay session (ADR-0005 / ADR-0015).',
      ),
    );
  }

  @override
  Future<ActionResult> play(CastPlaybackCommandRequest request) async {
    return _invokeCommand(methodName: 'play', actionType: request.actionType);
  }

  @override
  Future<ActionResult> pause(CastPlaybackCommandRequest request) async {
    return _invokeCommand(methodName: 'pause', actionType: request.actionType);
  }

  @override
  Future<ActionResult> seek(CastSeekRequest request) async {
    if (request.position.isNegative) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerInvalidSeekPosition,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerInvalidSeekPosition,
          technicalMessage: 'Cast seek position must not be negative.',
        ),
      );
    }
    return _invokeCommand(
      methodName: 'seek',
      actionType: request.actionType,
      arguments: <String, Object?>{
        'positionMs': request.position.inMilliseconds,
      },
    );
  }

  @override
  Future<ActionResult> setVolume(CastSetVolumeRequest request) async {
    if (!request.volume.isFinite ||
        request.volume < 0.0 ||
        request.volume > 1.0) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerCastInvalidVolume,
          localizationKey: OpenfinErrorLocalizationKeys.playerCastInvalidVolume,
          technicalMessage: 'Cast volume must be between 0.0 and 1.0.',
        ),
      );
    }
    return _invokeCommand(
      methodName: 'setVolume',
      actionType: request.actionType,
      arguments: <String, Object?>{'volume': request.volume},
    );
  }

  @override
  Future<ActionResult> selectTracks(CastSelectTracksRequest request) async {
    return _invokeCommand(
      methodName: 'selectTracks',
      actionType: request.actionType,
      arguments: <String, Object?>{
        'audioTrackId': request.audioTrackId,
        'subtitleTrackId': request.subtitleTrackId,
        'disableSubtitles': request.disableSubtitles,
      },
    );
  }

  @override
  Future<ActionResult> openAirPlayRoutePicker(
    OpenAirPlayRoutePickerRequest request,
  ) async {
    return _invokeCommand(
      methodName: 'openAirPlayRoutePicker',
      actionType: request.actionType,
    );
  }

  @override
  Future<ActionResult> disposeService(
    CastPlaybackCommandRequest request,
  ) async {
    if (_isDisposed) {
      return ActionResult.success(actionType: request.actionType);
    }
    _isDisposed = true;
    await _eventSubscription?.cancel();
    _eventSubscription = null;
    try {
      await _methodChannel.invokeMethod<void>('disposeService');
    } on Object {
      // Best-effort native teardown during disposal.
    }
    await _sessionController.close();
    await _devicesController.close();
    return ActionResult.success(actionType: request.actionType);
  }

  void _ensureEventStreamAttached() {
    if (_isDisposed || _eventSubscription != null) {
      return;
    }
    try {
      _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
        _handlePlatformEvent,
        onError: (Object error, StackTrace stackTrace) {
          if (_isDisposed) {
            return;
          }
          // Keep the stream alive when the native EventChannel is unavailable
          // (for example in headless tests).
        },
      );
    } on MissingPluginException {
      // Headless widget tests without a native Cast EventChannel.
    }
  }

  void _handlePlatformEvent(Object? rawEvent) {
    if (_isDisposed || rawEvent is! Map<Object?, Object?>) {
      return;
    }
    final Object? eventType = rawEvent['type'];
    if (eventType == 'devices') {
      final Object? rawDevices = rawEvent['devices'];
      if (rawDevices is List<Object?>) {
        final List<CastDeviceDescriptor> parsed = <CastDeviceDescriptor>[
          for (final Object? entry in rawDevices)
            if (_parseDevice(entry) case final CastDeviceDescriptor device)
              device,
        ];
        _currentDiscoveredDevices = List<CastDeviceDescriptor>.unmodifiable(
          parsed,
        );
        _devicesController.add(_currentDiscoveredDevices);
      }
      return;
    }

    if (eventType == 'sessionState') {
      final CastSessionState parsedState = _parseSessionState(rawEvent);
      _currentSessionState = parsedState;
      _sessionController.add(parsedState);
    }
  }

  CastDeviceDescriptor? _parseDevice(Object? rawEntry) {
    if (rawEntry is! Map<Object?, Object?>) {
      return null;
    }
    final Object? rawId = rawEntry['id'];
    final Object? rawName = rawEntry['name'];
    if (rawId is! String ||
        rawId.trim().isEmpty ||
        rawName is! String ||
        rawName.trim().isEmpty) {
      return null;
    }
    final Object? rawProtocol = rawEntry['protocol'];
    final CastProtocolType protocol = rawProtocol == 'airPlay'
        ? CastProtocolType.airPlay
        : CastProtocolType.googleCast;
    final Object? rawModel = rawEntry['modelName'];
    final Object? rawIpAddress = rawEntry['ipAddress'];
    final String? normalizedIpAddress =
        rawIpAddress is String && rawIpAddress.trim().isNotEmpty
        ? IpCidrValidator.tryNormalizeIpAddress(rawIpAddress.trim())
        : null;
    return CastDeviceDescriptor(
      id: rawId.trim(),
      name: rawName.trim(),
      protocol: protocol,
      modelName: rawModel is String && rawModel.trim().isNotEmpty
          ? rawModel.trim()
          : null,
      ipAddress: normalizedIpAddress,
    );
  }

  CastSessionState _parseSessionState(Map<Object?, Object?> rawEvent) {
    final CastConnectionState connectionState =
        switch (rawEvent['connectionState']) {
          'connecting' => CastConnectionState.connecting,
          'connected' => CastConnectionState.connected,
          'disconnecting' => CastConnectionState.disconnecting,
          'error' => CastConnectionState.error,
          _ => CastConnectionState.disconnected,
        };

    final CastPlaybackStatus playbackStatus =
        switch (rawEvent['playbackStatus']) {
          'buffering' => CastPlaybackStatus.buffering,
          'playing' => CastPlaybackStatus.playing,
          'paused' => CastPlaybackStatus.paused,
          'completed' => CastPlaybackStatus.completed,
          'error' => CastPlaybackStatus.error,
          _ => CastPlaybackStatus.idle,
        };

    final CastDeviceDescriptor? connectedDevice = _parseDevice(
      rawEvent['connectedDevice'],
    );
    final int positionMs = _parseInt(rawEvent['positionMs']) ?? 0;
    final int durationMs = _parseInt(rawEvent['durationMs']) ?? 0;
    final double volume = (_parseDouble(rawEvent['volume']) ?? 1.0).clamp(
      0.0,
      1.0,
    );
    final bool isMuted = rawEvent['isMuted'] == true;
    final int? activeAudioTrackId = _parseInt(rawEvent['activeAudioTrackId']);
    final int? activeSubtitleTrackId = _parseInt(
      rawEvent['activeSubtitleTrackId'],
    );
    final Object? rawErrorCode = rawEvent['errorCode'];
    final OpenfinError? error =
        rawErrorCode is String && rawErrorCode.isNotEmpty
        ? _mapErrorCode(
            rawErrorCode,
            rawEvent['errorMessage'] is String
                ? rawEvent['errorMessage']! as String
                : 'Cast session error ($rawErrorCode).',
          )
        : null;

    return CastSessionState(
      connectionState: connectionState,
      playbackStatus: playbackStatus,
      connectedDevice: connectedDevice,
      position: Duration(milliseconds: positionMs < 0 ? 0 : positionMs),
      duration: Duration(milliseconds: durationMs < 0 ? 0 : durationMs),
      volume: volume,
      isMuted: isMuted,
      activeAudioTrackId: activeAudioTrackId,
      activeSubtitleTrackId: activeSubtitleTrackId,
      error: error,
      wasDisconnectedFromNotification:
          rawEvent['wasDisconnectedFromNotification'] == true,
    );
  }

  Future<ActionResult> _invokeCommand({
    required String methodName,
    required ResultActionType actionType,
    Map<String, Object?>? arguments,
  }) async {
    _ensureEventStreamAttached();
    try {
      await _methodChannel.invokeMethod<Object?>(methodName, arguments);
      return ActionResult.success(actionType: actionType);
    } on MissingPluginException catch (missingError, stackTrace) {
      return ActionResult.failure(
        actionType: actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerCastUnsupported,
          localizationKey: OpenfinErrorLocalizationKeys.playerCastUnsupported,
          technicalMessage:
              'Cast platform channel is unavailable for $methodName.',
          cause: missingError,
          stackTrace: stackTrace,
        ),
      );
    } on PlatformException catch (platformError, stackTrace) {
      return ActionResult.failure(
        actionType: actionType,
        error: _mapPlatformException(platformError, stackTrace),
      );
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerCastSessionLost,
          localizationKey: OpenfinErrorLocalizationKeys.playerCastSessionLost,
          technicalMessage: OpenfinServerUrlValidator.redactCapabilityTokens(
            'Cast command $methodName failed: $caughtError',
          ),
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  OpenfinError _mapPlatformException(
    PlatformException exception,
    StackTrace stackTrace,
  ) {
    return _mapErrorCode(
      exception.code,
      exception.message ?? 'Cast platform error (${exception.code}).',
      cause: exception,
      stackTrace: stackTrace,
    );
  }

  OpenfinError _mapErrorCode(
    String code,
    String technicalMessage, {
    Object? cause,
    StackTrace? stackTrace,
  }) {
    final String redactedMessage =
        OpenfinServerUrlValidator.redactCapabilityTokens(technicalMessage);
    return switch (code) {
      'PERMISSION_DENIED' => OpenfinError(
        code: OpenfinErrorCodes.playerCastPermissionDenied,
        localizationKey:
            OpenfinErrorLocalizationKeys.playerCastPermissionDenied,
        technicalMessage: redactedMessage,
        cause: cause,
        stackTrace: stackTrace,
      ),
      'DEVICE_UNREACHABLE' => OpenfinError(
        code: OpenfinErrorCodes.playerCastDeviceUnreachable,
        localizationKey:
            OpenfinErrorLocalizationKeys.playerCastDeviceUnreachable,
        technicalMessage: redactedMessage,
        cause: cause,
        stackTrace: stackTrace,
      ),
      'MEDIA_LOAD_FAILED' => OpenfinError(
        code: OpenfinErrorCodes.playerCastMediaLoadFailed,
        localizationKey: OpenfinErrorLocalizationKeys.playerCastMediaLoadFailed,
        technicalMessage: redactedMessage,
        cause: cause,
        stackTrace: stackTrace,
      ),
      'SESSION_LOST' => OpenfinError(
        code: OpenfinErrorCodes.playerCastSessionLost,
        localizationKey: OpenfinErrorLocalizationKeys.playerCastSessionLost,
        technicalMessage: redactedMessage,
        cause: cause,
        stackTrace: stackTrace,
      ),
      _ => OpenfinError(
        code: OpenfinErrorCodes.playerCastUnsupported,
        localizationKey: OpenfinErrorLocalizationKeys.playerCastUnsupported,
        technicalMessage: redactedMessage,
        cause: cause,
        stackTrace: stackTrace,
      ),
    };
  }

  int? _parseInt(Object? rawValue) {
    if (rawValue is int) {
      return rawValue;
    }
    if (rawValue is num) {
      return rawValue.toInt();
    }
    return null;
  }

  double? _parseDouble(Object? rawValue) {
    if (rawValue is double) {
      return rawValue;
    }
    if (rawValue is num) {
      return rawValue.toDouble();
    }
    return null;
  }
}
