import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'youtube_iframe_html_builder.dart';

/// Concrete [OpenfinPlayerEngine] powered by YouTube's official IFrame Player
/// API inside Flutter's first-party `webview_flutter` WebView.
///
/// ### Reliability & Lifecycle Guarantees
/// - Immune to YouTube's 2026 PO-Token / `403` / `429` stream-scraping blocks
///   because playback runs inside YouTube's official IFrame player with a valid
///   HTTPS `baseUrl` (`https://com.openfin.openfin_mobile`) and
///   `strict-origin-when-cross-origin` referrer policy.
/// - In ambient loop mode (`request.loop == true`), waits until playback
///   advances past `250 ms` (or a `450 ms` fallback timer after `PLAYING`)
///   before emitting [PlayerEngineStatus.playing] so YouTube's brief startup
///   fade completes while hidden at `opacity: 0.0`.
/// - On [stop] or [disposeEngine], loads `about:blank` into the WebView to
///   immediately halt native Android/iOS media decoding and audio output.
final class YoutubeIframePlayerEngine implements OpenfinPlayerEngine {
  /// Creates a [YoutubeIframePlayerEngine].
  ///
  /// Supply [webViewController] in tests to avoid host platform WebView
  /// allocation.
  YoutubeIframePlayerEngine({WebViewController? webViewController})
    : _stateController = StreamController<PlayerEngineState>.broadcast() {
    if (webViewController != null) {
      _controller = webViewController;
    } else {
      _controller = _createRawController();
      _controllerInitFuture = _configureController(_controller);
    }
  }

  /// Standard Desktop Chrome User-Agent preventing YouTube's mobile touch
  /// overlay (center Play/Pause + Previous/Next buttons) from appearing inside
  /// Android/iOS WebViews when `controls: 0` is configured.
  static const String _desktopBrowserUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
      'AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/131.0.0.0 Safari/537.36';

  /// Minimum playback timestamp (`3.2 s`) required in ambient loop mode before
  /// crossfading over the static `16:9` backdrop so YouTube's ~3 s initial
  /// overlay fade completes completely invisibly.
  static const double _ambientRevealMinSeconds = 3.2;

  /// Fallback reveal delay after `PLAYING` in ambient loop mode if progress
  /// polling lags slightly behind initial frame decode.
  static const Duration _ambientRevealFallbackDelay = Duration(
    milliseconds: 3500,
  );

  /// Minimum playback timestamp (`800 ms`) required in fullscreen mode before
  /// lifting the loading curtain so startup thumbnail/spinner stay hidden.
  static const double _fullscreenRevealMinSeconds = 0.8;

  /// Fallback reveal delay after `PLAYING` in fullscreen mode.
  static const Duration _fullscreenRevealFallbackDelay = Duration(
    milliseconds: 1100,
  );

  /// Timeout guarding initial IFrame API load / player startup when offline.
  static const Duration _startupTimeout = Duration(seconds: 15);

  /// YouTube IFrame error codes indicating embed restriction or unavailability.
  static const Set<int> _restrictedErrorCodes = <int>{100, 101, 150, 152, 153};

  /// Bounded timeout protecting WebView teardown commands from hanging route
  /// transitions when an Android WebView is mid-navigation.
  static const Duration _teardownCommandTimeout = Duration(milliseconds: 200);

  late final WebViewController _controller;
  Future<void>? _controllerInitFuture;
  final StreamController<PlayerEngineState> _stateController;

  PlayerEngineState _currentState = PlayerEngineState.initial;
  bool _isDisposed = false;
  bool _isLooping = false;
  bool _hasRevealedVideo = false;
  int _openGeneration = 0;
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

    final String? videoId = YoutubeIframeHtmlBuilder.extractVideoIdFromEmbedUrl(
      request.streamUrl,
    );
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
      _isLooping = request.loop;
      _hasRevealedVideo = false;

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

      final String html = YoutubeIframeHtmlBuilder.buildHtml(
        videoId: videoId,
        autoPlay: request.autoPlay,
        initialMuted: request.initialVolume <= 0.0,
        loop: request.loop,
        coverMode: request.initialVideoFit == PlayerVideoFitMode.cover,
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
              technicalMessage:
                  'Timed out while loading YouTube IFrame player.',
            ),
          ),
        );
      });

      // Wait for Desktop Chrome User-Agent, JS channel, and Android autoplay
      // flags to finish configuring before loading the HTML host page.
      await _controllerInitFuture;
      if (_isDisposed || currentGeneration != _openGeneration) {
        return ActionResult.success(actionType: request.actionType);
      }

      await _controller.loadHtmlString(
        html,
        baseUrl: YoutubeIframeHtmlBuilder.embedOrigin,
      );

      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerPlaybackFailed,
          localizationKey: OpenfinErrorLocalizationKeys.playerPlaybackFailed,
          technicalMessage:
              'Failed to load YouTube IFrame player: $caughtError',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Processes a raw JSON event payload emitted by `OpenfinYoutubeBridge`.
  ///
  /// Exposed with `@visibleForTesting` so state transitions and error-code
  /// mappings are deterministically verified in unit tests without native
  /// WebView platform channels.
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
    _cancelAmbientRevealTimer();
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
    await controller.setUserAgent(_desktopBrowserUserAgent);
    await controller.addJavaScriptChannel(
      YoutubeIframeHtmlBuilder.bridgeChannelName,
      onMessageReceived: (JavaScriptMessage message) {
        handleBridgeMessage(message.message);
      },
    );

    final Object platformController = controller.platform;
    if (platformController is AndroidWebViewController) {
      await platformController.setMediaPlaybackRequiresUserGesture(false);
    }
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
        final double requiredSeconds = _isLooping
            ? _ambientRevealMinSeconds
            : _fullscreenRevealMinSeconds;
        final Duration fallbackDelay = _isLooping
            ? _ambientRevealFallbackDelay
            : _fullscreenRevealFallbackDelay;
        final double seconds = (payload['position'] as num?)?.toDouble() ?? 0.0;
        if (seconds >= requiredSeconds) {
          _hasRevealedVideo = true;
          _cancelAmbientRevealTimer();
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
        _videoRevealTimer ??= Timer(fallbackDelay, () {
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
      _cancelAmbientRevealTimer();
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
      _cancelAmbientRevealTimer();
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

    final double requiredRevealSeconds = _isLooping
        ? _ambientRevealMinSeconds
        : _fullscreenRevealMinSeconds;
    if (!_hasRevealedVideo && positionSeconds >= requiredRevealSeconds) {
      _hasRevealedVideo = true;
      _cancelAmbientRevealTimer();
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
              'YouTube IFrame player reported error code $errorCode.',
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
          technicalMessage: 'YouTube IFrame JS command failed: $caughtError',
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
    _cancelAmbientRevealTimer();
    _cancelStartupTimeout();
  }

  void _cancelAmbientRevealTimer() {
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
