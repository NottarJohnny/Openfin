import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

import '../domain/media_kit_engine_profile.dart';
import 'media_kit_player_engine.dart';
import 'youtube_embed_script_builder.dart';
import 'youtube_iframe_player_engine.dart';

/// Composite [OpenfinPlayerEngine] routing trailer playback requests to the
/// appropriate underlying engine:
/// - **YouTube embed URLs** (`https://www.youtube.com/embed/...`) →
///   [YoutubeIframePlayerEngine] (`webview_flutter` official IFrame API).
/// - **Jellyfin Local Trailers** (direct HTTPS server streams) →
///   [MediaKitPlayerEngine] (`libmpv`).
///
/// Notifies `TrailerVideoSurfaceWidget` via [delegateChanges] whenever the
/// active delegate engine is created or swapped so the correct surface widget
/// (`YoutubeIframeVideoSurfaceWidget` vs `MediaKitVideoSurfaceWidget`) mounts
/// immediately.
final class HybridTrailerPlayerEngine implements OpenfinPlayerEngine {
  /// Creates a [HybridTrailerPlayerEngine].
  ///
  /// Supply [mediaKitProfile], [emitYoutubeProgressEvents], and
  /// [youtubeRefererHeaderValue] to distinguish lightweight ambient
  /// detail-header previews from fullscreen trailer playback and mobile vs TV
  /// application IDs.
  HybridTrailerPlayerEngine({
    OpenfinPlayerEngine Function()? createMediaKitEngine,
    OpenfinPlayerEngine Function()? createYoutubeEngine,
    this.mediaKitProfile = MediaKitEngineProfile.fullPlayback,
    this.emitYoutubeProgressEvents = true,
    this.youtubeRefererHeaderValue =
        YoutubeEmbedScriptBuilder.refererHeaderValue,
  }) : _createMediaKitEngine =
           createMediaKitEngine ??
           (() => MediaKitPlayerEngine(profile: mediaKitProfile)),
       _createYoutubeEngine =
           createYoutubeEngine ??
           (() => YoutubeIframePlayerEngine(
             emitProgressEvents: emitYoutubeProgressEvents,
             refererHeaderValue: youtubeRefererHeaderValue,
           ));

  /// Buffer profile applied when instantiating a default [MediaKitPlayerEngine].
  final MediaKitEngineProfile mediaKitProfile;

  /// Whether default [YoutubeIframePlayerEngine] delegates forward `timeupdate`
  /// progress messages across the JS-to-Dart bridge (`false` for ambient
  /// trailers without a timeline scrubber).
  final bool emitYoutubeProgressEvents;

  /// HTTPS `Referer` header forwarded to default [YoutubeIframePlayerEngine]
  /// delegates (mobile default or [YoutubeEmbedScriptBuilder.tvRefererHeaderValue]
  /// on `apps/openfin_tv`).
  final String youtubeRefererHeaderValue;

  final OpenfinPlayerEngine Function() _createMediaKitEngine;
  final OpenfinPlayerEngine Function() _createYoutubeEngine;

  final StreamController<PlayerEngineState> _stateController =
      StreamController<PlayerEngineState>.broadcast();
  final StreamController<OpenfinPlayerEngine?> _delegateController =
      StreamController<OpenfinPlayerEngine?>.broadcast();

  OpenfinPlayerEngine? _activeDelegate;
  StreamSubscription<PlayerEngineState>? _delegateStateSubscription;
  PlayerEngineState _currentState = PlayerEngineState.initial;
  bool _isDisposed = false;

  /// Currently active delegate engine (`YoutubeIframePlayerEngine` or
  /// `MediaKitPlayerEngine`), or `null` before [openMedia] is invoked.
  OpenfinPlayerEngine? get activeDelegate => _activeDelegate;

  /// Broadcast stream emitting whenever [activeDelegate] changes.
  Stream<OpenfinPlayerEngine?> get delegateChanges =>
      _delegateController.stream;

  @override
  Stream<PlayerEngineState> get stateStream => _stateController.stream;

  @override
  PlayerEngineState get currentState => _currentState;

  @override
  Future<ActionResult> openMedia(OpenPlayerMediaRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }

    final bool isYoutubeEmbed =
        YoutubeEmbedScriptBuilder.extractVideoIdFromEmbedUrl(
          request.streamUrl,
        ) !=
        null;

    final bool needsYoutubeEngine = isYoutubeEmbed;
    final bool canReuseCurrent =
        _activeDelegate != null &&
        ((needsYoutubeEngine && _activeDelegate is YoutubeIframePlayerEngine) ||
            (!needsYoutubeEngine && _activeDelegate is MediaKitPlayerEngine));

    if (!canReuseCurrent) {
      await _disposeActiveDelegate();
      if (_isDisposed) {
        return _disposedFailure(request.actionType);
      }
      final OpenfinPlayerEngine nextDelegate = needsYoutubeEngine
          ? _createYoutubeEngine()
          : _createMediaKitEngine();
      _activeDelegate = nextDelegate;
      _delegateStateSubscription = nextDelegate.stateStream.listen((
        PlayerEngineState state,
      ) {
        if (_isDisposed) {
          return;
        }
        _currentState = state;
        if (!_stateController.isClosed) {
          _stateController.add(state);
        }
      });
      if (!_delegateController.isClosed) {
        _delegateController.add(nextDelegate);
      }
    }

    return _activeDelegate!.openMedia(request);
  }

  @override
  Future<ActionResult> play(PlayerPlaybackCommandRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    return _activeDelegate?.play(request) ??
        ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> pause(PlayerPlaybackCommandRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    return _activeDelegate?.pause(request) ??
        ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> seek(SeekPlayerRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    return _activeDelegate?.seek(request) ??
        ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setAudioTrack(SetPlayerAudioTrackRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    return _activeDelegate?.setAudioTrack(request) ??
        ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setSubtitleTrack(
    SetPlayerSubtitleTrackRequest request,
  ) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    return _activeDelegate?.setSubtitleTrack(request) ??
        ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setPlaybackSpeed(
    SetPlayerPlaybackSpeedRequest request,
  ) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    return _activeDelegate?.setPlaybackSpeed(request) ??
        ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setVolume(SetPlayerEngineVolumeRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    return _activeDelegate?.setVolume(request) ??
        ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setVideoFit(SetPlayerVideoFitRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    return _activeDelegate?.setVideoFit(request) ??
        ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> applySubtitleStyle(
    ApplyPlayerSubtitleStyleRequest request,
  ) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    return _activeDelegate?.applySubtitleStyle(request) ??
        ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> stop(PlayerPlaybackCommandRequest request) async {
    if (_isDisposed) {
      return ActionResult.success(actionType: request.actionType);
    }
    return _activeDelegate?.stop(request) ??
        ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> disposeEngine(
    PlayerPlaybackCommandRequest request,
  ) async {
    if (_isDisposed) {
      return ActionResult.success(actionType: request.actionType);
    }
    _isDisposed = true;
    await _disposeActiveDelegate();
    await _delegateController.close();
    await _stateController.close();
    return ActionResult.success(actionType: request.actionType);
  }

  Future<void> _disposeActiveDelegate() async {
    await _delegateStateSubscription?.cancel();
    _delegateStateSubscription = null;
    final OpenfinPlayerEngine? previous = _activeDelegate;
    _activeDelegate = null;
    if (previous != null) {
      // `disposeEngine` already halts media playback and releases native
      // resources; skipping a redundant preceding `stop` avoids double
      // WebView unload races on Android.
      await previous.disposeEngine(const PlayerPlaybackCommandRequest());
    }
  }

  ActionResult _disposedFailure(ResultActionType actionType) {
    return ActionResult.failure(
      actionType: actionType,
      error: const OpenfinError(
        code: OpenfinErrorCodes.playerPlaybackFailed,
        localizationKey: OpenfinErrorLocalizationKeys.playerPlaybackFailed,
        technicalMessage:
            'HybridTrailerPlayerEngine has already been disposed.',
      ),
    );
  }
}
