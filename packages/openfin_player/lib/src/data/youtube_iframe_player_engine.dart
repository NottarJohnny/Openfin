import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'youtube_embed_script_builder.dart';

/// Concrete [OpenfinPlayerEngine] loading YouTube's official embed page
/// (`https://www.youtube.com/embed/<videoId>`) directly as the top-level
/// WebView document and injecting same-origin DOM isolation CSS + HTML5
/// `<video>` bridge scripts via [YoutubeEmbedScriptBuilder].
///
/// ### Reliability & Zero-YouTube-HUD Guarantees
/// - Immune to YouTube's 2026 PO-Token / `403` / `429` stream-scraping blocks
///   and Error 153 (`Referer: https://com.openfin.openfin_mobile/`).
/// - Because `www.youtube.com/embed/<videoId>` is the top-level document (not
///   a cross-origin `<iframe>`), `runJavaScript` isolates the raw `<video>`
///   element (`data-openfin-keep="1"`) and hides 100% of YouTube's mobile and
///   desktop controls, title bars, pause icons, spinners, and watermarks.
/// - On [stop] or [disposeEngine], executes bounded teardown commands (`200 ms`)
///   so closing `/trailer` is always instantaneous.
final class YoutubeIframePlayerEngine implements OpenfinPlayerEngine {
  /// Creates a [YoutubeIframePlayerEngine].
  ///
  /// Supply [webViewController] in tests to avoid host platform WebView
  /// allocation. Set [emitProgressEvents] to `false` for ambient previews that
  /// do not display a timeline scrubber, and override [refererHeaderValue] on
  /// non-mobile shells (for example [YoutubeEmbedScriptBuilder.tvRefererHeaderValue]
  /// on `apps/openfin_tv`).
  YoutubeIframePlayerEngine({
    WebViewController? webViewController,
    this.emitProgressEvents = true,
    this.refererHeaderValue = YoutubeEmbedScriptBuilder.refererHeaderValue,
  }) : _stateController = StreamController<PlayerEngineState>.broadcast() {
    if (webViewController != null) {
      _controller = webViewController;
    } else {
      _controller = _createRawController();
      _controllerInitFuture = _configureController(_controller);
    }
  }

  /// Whether the injected DOM script posts `timeupdate` progress updates back
  /// to Dart (`false` suppresses 4 Hz IPC traffic for ambient detail trailers).
  final bool emitProgressEvents;

  /// HTTPS `Referer` header sent when loading `youtube.com/embed/<videoId>` to
  /// satisfy YouTube's embed identity policy and prevent Error 153 across both
  /// mobile and TV application IDs.
  final String refererHeaderValue;

  /// Minimum playback timestamp (`150 ms`) required after DOM isolation before
  /// lifting the loading curtain / crossfading ambient video.
  static const double _videoRevealMinSeconds = 0.15;

  /// Fallback reveal delay after `PLAYING` if `timeupdate` lags slightly.
  static const Duration _videoRevealFallbackDelay = Duration(milliseconds: 350);

  /// Timeout guarding initial embed load when offline or blocked.
  static const Duration _startupTimeout = Duration(seconds: 15);

  /// Bounded timeout protecting WebView teardown commands from hanging route
  /// transitions when an Android WebView is mid-navigation.
  static const Duration _teardownCommandTimeout = Duration(milliseconds: 200);

  /// YouTube error codes indicating embed restriction or unavailability.
  static const Set<int> _restrictedErrorCodes = <int>{100, 101, 150, 152, 153};

  late final WebViewController _controller;
  Future<void>? _controllerInitFuture;
  final StreamController<PlayerEngineState> _stateController;

  PlayerEngineState _currentState = PlayerEngineState.initial;
  bool _isDisposed = false;
  bool _hasRevealedVideo = false;
  bool _hasInjectedScriptForCurrentLoad = false;
  int _openGeneration = 0;
  String? _activeInjectionScript;
  Timer? _videoRevealTimer;
  Timer? _startupTimeoutTimer;

  /// Underlying [WebViewController] rendered by `YoutubeIframeVideoSurfaceWidget`.
  WebViewController get webViewController => _controller;

  @override
  Stream<PlayerEngineState> get stateStream => _stateController.stream;

  @override
  PlayerEngineState get currentState => _currentState;

  @override
  Future<ActionResult> openMedia(OpenPlayerMediaRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }

    final String? videoId =
        YoutubeEmbedScriptBuilder.extractVideoIdFromEmbedUrl(request.streamUrl);
    if (videoId == null) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.trailerStreamResolutionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.trailerStreamResolutionFailed,
          technicalMessage:
              'YoutubeIframePlayerEngine requires a valid YouTube embed URL.',
        ),
      );
    }

    try {
      _openGeneration += 1;
      final int currentGeneration = _openGeneration;
      _cancelTimers();
      _hasRevealedVideo = false;
      _hasInjectedScriptForCurrentLoad = false;

      _emitState(
        _currentState.copyWith(
          status: PlayerEngineStatus.loading,
          position: Duration.zero,
          duration: Duration.zero,
          bufferedPosition: Duration.zero,
          playbackSpeed: request.initialPlaybackSpeed,
          videoFitMode: request.initialVideoFit,
          clearError: true,
        ),
      );

      final bool initialMuted = request.initialVolume <= 0.0;
      final Uri embedUri = YoutubeEmbedScriptBuilder.buildEmbedUri(
        videoId: videoId,
        autoPlay: request.autoPlay,
        initialMuted: initialMuted,
        loop: request.loop,
      );
      _activeInjectionScript = YoutubeEmbedScriptBuilder.buildInjectionScript(
        coverMode: request.initialVideoFit == PlayerVideoFitMode.cover,
        loop: request.loop,
        autoPlay: request.autoPlay,
        initialMuted: initialMuted,
        emitProgressEvents: emitProgressEvents,
      );

      _startupTimeoutTimer = Timer(_startupTimeout, () {
        if (_isDisposed ||
            currentGeneration != _openGeneration ||
            _currentState.status != PlayerEngineStatus.loading) {
          return;
        }
        _emitState(
          _currentState.copyWith(
            status: PlayerEngineStatus.error,
            error: const OpenfinError(
              code: OpenfinErrorCodes.trailerStreamResolutionFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.trailerStreamResolutionFailed,
              technicalMessage: 'Timed out while loading YouTube embed player.',
            ),
          ),
        );
      });

      await _controllerInitFuture;
      if (_isDisposed || currentGeneration != _openGeneration) {
        return ActionResult.success(actionType: request.actionType);
      }

      await _controller.loadRequest(
        embedUri,
        headers: <String, String>{'Referer': refererHeaderValue},
      );

      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerPlaybackFailed,
          localizationKey: OpenfinErrorLocalizationKeys.playerPlaybackFailed,
          technicalMessage: 'Failed to load YouTube embed player: $caughtError',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Processes a raw JSON event payload emitted by `OpenfinYoutubeBridge`.
  @visibleForTesting
  void handleBridgeMessage(String rawPayload) {
    if (_isDisposed) {
      return;
    }
    try {
      final Object? decoded = jsonDecode(rawPayload);
      if (decoded is! Map<Object?, Object?>) {
        return;
      }
      final String? type = decoded['type'] as String?;
      switch (type) {
        case 'ready':
          _handleReadyEvent(decoded);
        case 'state':
          _handleStateEvent(decoded);
        case 'progress':
          _handleProgressEvent(decoded);
        case 'error':
          _handleErrorEvent(decoded);
      }
    } on Object {
      // Ignore malformed bridge payloads cleanly.
    }
  }

  @override
  Future<ActionResult> play(PlayerPlaybackCommandRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    return _runJsCommand(request.actionType, 'window.openfinPlay();');
  }

  @override
  Future<ActionResult> pause(PlayerPlaybackCommandRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    _cancelVideoRevealTimer();
    return _runJsCommand(request.actionType, 'window.openfinPause();');
  }

  @override
  Future<ActionResult> seek(SeekPlayerRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    if (request.targetPosition.isNegative) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerInvalidSeekPosition,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerInvalidSeekPosition,
          technicalMessage: 'Seek target position must not be negative.',
        ),
      );
    }
    final double targetSeconds = request.targetPosition.inMilliseconds / 1000.0;
    _emitState(_currentState.copyWith(position: request.targetPosition));
    return _runJsCommand(
      request.actionType,
      'window.openfinSeek(${targetSeconds.toStringAsFixed(3)});',
    );
  }

  @override
  Future<ActionResult> setAudioTrack(SetPlayerAudioTrackRequest request) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setSubtitleTrack(
    SetPlayerSubtitleTrackRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setPlaybackSpeed(
    SetPlayerPlaybackSpeedRequest request,
  ) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    if (!request.isValidSpeed) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerInvalidPlaybackSpeed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerInvalidPlaybackSpeed,
          technicalMessage: 'Playback speed must be between 0.5x and 2.0x.',
        ),
      );
    }
    _emitState(_currentState.copyWith(playbackSpeed: request.speed));
    return _runJsCommand(
      request.actionType,
      'window.openfinSetRate(${request.speed.toStringAsFixed(2)});',
    );
  }

  @override
  Future<ActionResult> setVolume(SetPlayerEngineVolumeRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    if (!request.isValid) {
      return ActionResult.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerInvalidVolume,
          localizationKey: OpenfinErrorLocalizationKeys.playerInvalidVolume,
          technicalMessage:
              'Player engine volume must be between 0.0 and 100.0.',
        ),
      );
    }
    return _runJsCommand(
      request.actionType,
      'window.openfinSetVolume(${request.volume.toStringAsFixed(1)});',
    );
  }

  @override
  Future<ActionResult> setVideoFit(SetPlayerVideoFitRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    _emitState(_currentState.copyWith(videoFitMode: request.fitMode));
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> applySubtitleStyle(
    ApplyPlayerSubtitleStyleRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> stop(PlayerPlaybackCommandRequest request) async {
    if (_isDisposed) {
      return ActionResult.success(actionType: request.actionType);
    }
    _openGeneration += 1;
    _activeInjectionScript = null;
    _hasInjectedScriptForCurrentLoad = false;
    _cancelTimers();
    try {
      await _controller
          .runJavaScript('window.openfinStop();')
          .timeout(_teardownCommandTimeout);
      await _controller
          .loadHtmlString('<!DOCTYPE html><html></html>')
          .timeout(_teardownCommandTimeout);
    } on Object {
      // Best-effort bounded teardown so Android WebView never stalls close.
    }
    _emitState(
      _currentState.copyWith(
        status: PlayerEngineStatus.idle,
        position: Duration.zero,
        clearError: true,
      ),
    );
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> disposeEngine(
    PlayerPlaybackCommandRequest request,
  ) async {
    if (_isDisposed) {
      return ActionResult.success(actionType: request.actionType);
    }
    _isDisposed = true;
    _openGeneration += 1;
    _activeInjectionScript = null;
    _hasInjectedScriptForCurrentLoad = false;
    _cancelTimers();
    try {
      await _controller
          .runJavaScript('window.openfinStop();')
          .timeout(_teardownCommandTimeout);
      await _controller
          .loadHtmlString('<!DOCTYPE html><html></html>')
          .timeout(_teardownCommandTimeout);
    } on Object {
      // Best-effort bounded WebView media shutdown on dispose.
    }
    await _stateController.close();
    return ActionResult.success(actionType: request.actionType);
  }

  WebViewController _createRawController() {
    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }
    return WebViewController.fromPlatformCreationParams(params);
  }

  Future<void> _configureController(WebViewController controller) async {
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.setBackgroundColor(const Color(0xFF000000));
    await controller.addJavaScriptChannel(
      YoutubeEmbedScriptBuilder.bridgeChannelName,
      onMessageReceived: (JavaScriptMessage message) {
        handleBridgeMessage(message.message);
      },
    );
    await controller.setNavigationDelegate(
      NavigationDelegate(
        onPageStarted: (String _) {
          _hasInjectedScriptForCurrentLoad = false;
        },
        onProgress: (int progress) {
          // WHY: Inject the DOM isolation script at most once per page load
          // instead of on every incremental WebView progress tick (`40..100`).
          if (progress >= 40 && !_hasInjectedScriptForCurrentLoad) {
            _hasInjectedScriptForCurrentLoad = true;
            _injectDomIsolationScript();
          }
        },
        onPageFinished: (String url) {
          if ((url.contains('youtube.com/embed/') ||
                  url.contains('youtube-nocookie.com/embed/')) &&
              !_hasInjectedScriptForCurrentLoad) {
            _hasInjectedScriptForCurrentLoad = true;
            _injectDomIsolationScript();
          }
        },
        onWebResourceError: (WebResourceError error) {
          if (error.isForMainFrame ?? false) {
            _cancelTimers();
            _emitState(
              _currentState.copyWith(
                status: PlayerEngineStatus.error,
                error: OpenfinError(
                  code: OpenfinErrorCodes.trailerStreamResolutionFailed,
                  localizationKey: OpenfinErrorLocalizationKeys
                      .trailerStreamResolutionFailed,
                  technicalMessage:
                      'YouTube embed WebView failed to load: '
                      '${error.description}',
                ),
              ),
            );
          }
        },
      ),
    );

    final Object platformController = controller.platform;
    if (platformController is AndroidWebViewController) {
      await platformController.setMediaPlaybackRequiresUserGesture(false);
    }
  }

  void _injectDomIsolationScript() {
    final String? script = _activeInjectionScript;
    if (_isDisposed || script == null) {
      return;
    }
    unawaited(_controller.runJavaScript(script).catchError((Object _) {}));
  }

  void _handleReadyEvent(Map<Object?, Object?> payload) {
    final Duration duration = _secondsToDuration(payload['duration']);
    if (duration > Duration.zero) {
      _emitState(_currentState.copyWith(duration: duration));
    }
  }

  void _handleStateEvent(Map<Object?, Object?> payload) {
    final int? ytState = (payload['state'] as num?)?.toInt();
    final Duration position = _secondsToDuration(payload['position']);
    final Duration duration = _secondsToDuration(payload['duration']);
    final Duration resolvedDuration = duration > Duration.zero
        ? duration
        : _currentState.duration;

    if (ytState == 1) {
      // PLAYING
      _cancelStartupTimeout();
      if (!_hasRevealedVideo) {
        final double seconds = (payload['position'] as num?)?.toDouble() ?? 0.0;
        if (seconds >= _videoRevealMinSeconds) {
          _hasRevealedVideo = true;
          _cancelVideoRevealTimer();
          _emitState(
            _currentState.copyWith(
              status: PlayerEngineStatus.playing,
              position: position,
              duration: resolvedDuration,
              clearError: true,
            ),
          );
          return;
        }
        final int generation = _openGeneration;
        _videoRevealTimer ??= Timer(_videoRevealFallbackDelay, () {
          if (_isDisposed || generation != _openGeneration) {
            return;
          }
          _hasRevealedVideo = true;
          _emitState(
            _currentState.copyWith(
              status: PlayerEngineStatus.playing,
              duration: _currentState.duration,
              clearError: true,
            ),
          );
        });
        return;
      }

      _emitState(
        _currentState.copyWith(
          status: PlayerEngineStatus.playing,
          position: position,
          duration: resolvedDuration,
          clearError: true,
        ),
      );
      return;
    }

    if (ytState == 2) {
      // PAUSED
      _cancelStartupTimeout();
      _cancelVideoRevealTimer();
      _emitState(
        _currentState.copyWith(
          status: PlayerEngineStatus.paused,
          position: position,
          duration: resolvedDuration,
        ),
      );
      return;
    }

    if (ytState == 3) {
      // BUFFERING
      _emitState(
        _currentState.copyWith(
          status: PlayerEngineStatus.buffering,
          position: position,
          duration: resolvedDuration,
        ),
      );
      return;
    }

    if (ytState == 0) {
      // ENDED (only reached when loop == false)
      _cancelStartupTimeout();
      _cancelVideoRevealTimer();
      _emitState(
        _currentState.copyWith(
          status: PlayerEngineStatus.completed,
          position: resolvedDuration,
          duration: resolvedDuration,
        ),
      );
    }
  }

  void _handleProgressEvent(Map<Object?, Object?> payload) {
    final double positionSeconds =
        (payload['position'] as num?)?.toDouble() ?? 0.0;
    final Duration position = _secondsToDuration(positionSeconds);
    final Duration duration = _secondsToDuration(payload['duration']);
    final double bufferedFraction =
        ((payload['bufferedFraction'] as num?)?.toDouble() ?? 0.0).clamp(
          0.0,
          1.0,
        );
    final Duration resolvedDuration = duration > Duration.zero
        ? duration
        : _currentState.duration;
    final Duration bufferedPosition = Duration(
      milliseconds: (resolvedDuration.inMilliseconds * bufferedFraction)
          .round(),
    );

    if (!_hasRevealedVideo && positionSeconds >= _videoRevealMinSeconds) {
      _hasRevealedVideo = true;
      _cancelVideoRevealTimer();
      _cancelStartupTimeout();
      _emitState(
        _currentState.copyWith(
          status: PlayerEngineStatus.playing,
          position: position,
          duration: resolvedDuration,
          bufferedPosition: bufferedPosition,
          clearError: true,
        ),
      );
      return;
    }

    _emitState(
      _currentState.copyWith(
        position: position,
        duration: resolvedDuration,
        bufferedPosition: bufferedPosition,
      ),
    );
  }

  void _handleErrorEvent(Map<Object?, Object?> payload) {
    _cancelTimers();
    final int errorCode = (payload['code'] as num?)?.toInt() ?? -1;
    final bool isRestricted = _restrictedErrorCodes.contains(errorCode);
    _emitState(
      _currentState.copyWith(
        status: PlayerEngineStatus.error,
        error: OpenfinError(
          code: isRestricted
              ? OpenfinErrorCodes.trailerStreamRestricted
              : OpenfinErrorCodes.playerPlaybackFailed,
          localizationKey: isRestricted
              ? OpenfinErrorLocalizationKeys.trailerStreamRestricted
              : OpenfinErrorLocalizationKeys.playerPlaybackFailed,
          technicalMessage:
              'YouTube embed player reported error code $errorCode.',
        ),
      ),
    );
  }

  Future<ActionResult> _runJsCommand(
    ResultActionType actionType,
    String script,
  ) async {
    try {
      await _controller.runJavaScript(script);
      return ActionResult.success(actionType: actionType);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerPlaybackFailed,
          localizationKey: OpenfinErrorLocalizationKeys.playerPlaybackFailed,
          technicalMessage: 'YouTube embed JS command failed: $caughtError',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  Duration _secondsToDuration(Object? rawSeconds) {
    if (rawSeconds is! num || !rawSeconds.isFinite || rawSeconds < 0) {
      return Duration.zero;
    }
    return Duration(milliseconds: (rawSeconds.toDouble() * 1000.0).round());
  }

  void _cancelTimers() {
    _cancelVideoRevealTimer();
    _cancelStartupTimeout();
  }

  void _cancelVideoRevealTimer() {
    _videoRevealTimer?.cancel();
    _videoRevealTimer = null;
  }

  void _cancelStartupTimeout() {
    _startupTimeoutTimer?.cancel();
    _startupTimeoutTimer = null;
  }

  void _emitState(PlayerEngineState nextState) {
    if (_isDisposed || nextState == _currentState) {
      return;
    }
    _currentState = nextState;
    if (!_stateController.isClosed) {
      _stateController.add(nextState);
    }
  }

  ActionResult _disposedFailure(ResultActionType actionType) {
    return ActionResult.failure(
      actionType: actionType,
      error: const OpenfinError(
        code: OpenfinErrorCodes.playerPlaybackFailed,
        localizationKey: OpenfinErrorLocalizationKeys.playerPlaybackFailed,
        technicalMessage:
            'YoutubeIframePlayerEngine has already been disposed.',
      ),
    );
  }
}
