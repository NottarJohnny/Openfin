import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [OpenfinPlayerEngine] double for unit and widget
/// tests without native `libmpv` FFI calls.
final class FakeOpenfinPlayerEngine implements OpenfinPlayerEngine {
  /// Creates a [FakeOpenfinPlayerEngine].
  FakeOpenfinPlayerEngine({
    this.openMediaHandler,
    this.autoRenderFirstFrame = true,
  });

  final StreamController<PlayerEngineState> _controller =
      StreamController<PlayerEngineState>.broadcast();

  /// Optional custom handler for [openMedia] invocations (e.g., to simulate
  /// Direct Play open failures triggering HLS fallback).
  final Future<ActionResult> Function(OpenPlayerMediaRequest request)?
  openMediaHandler;

  /// Whether [openMedia] immediately emits
  /// `PlayerEngineState.hasRenderedFirstFrame = true`.
  ///
  /// Defaults to `true` so existing playback tests proceed directly to active
  /// playback without needing to emit a synthetic first-frame event.
  final bool autoRenderFirstFrame;

  /// Recorded [OpenPlayerMediaRequest] calls.
  final List<OpenPlayerMediaRequest> openMediaRequests =
      <OpenPlayerMediaRequest>[];

  /// Recorded [SeekPlayerRequest] calls.
  final List<SeekPlayerRequest> seekRequests = <SeekPlayerRequest>[];

  /// Recorded [SetPlayerAudioTrackRequest] calls.
  final List<SetPlayerAudioTrackRequest> audioTrackRequests =
      <SetPlayerAudioTrackRequest>[];

  /// Recorded [SetPlayerSubtitleTrackRequest] calls.
  final List<SetPlayerSubtitleTrackRequest> subtitleTrackRequests =
      <SetPlayerSubtitleTrackRequest>[];

  /// Recorded [SetPlayerVideoFitRequest] calls.
  final List<SetPlayerVideoFitRequest> videoFitRequests =
      <SetPlayerVideoFitRequest>[];

  /// Recorded [SetPlayerPlaybackSpeedRequest] calls.
  final List<SetPlayerPlaybackSpeedRequest> playbackSpeedRequests =
      <SetPlayerPlaybackSpeedRequest>[];

  /// Recorded [SetPlayerEngineVolumeRequest] calls.
  final List<SetPlayerEngineVolumeRequest> volumeRequests =
      <SetPlayerEngineVolumeRequest>[];

  /// Number of [play] calls recorded.
  int playCount = 0;

  /// Number of [pause] calls recorded.
  int pauseCount = 0;

  /// Number of [stop] calls recorded.
  int stopCount = 0;

  /// Number of [disposeEngine] calls recorded.
  int disposeCount = 0;

  PlayerEngineState _state = PlayerEngineState();

  /// Pushes a synthetic [PlayerEngineState] snapshot into [stateStream].
  void emitState(PlayerEngineState nextState) {
    _state = nextState;
    if (!_controller.isClosed) {
      _controller.add(nextState);
    }
  }

  @override
  Stream<PlayerEngineState> get stateStream => _controller.stream;

  @override
  PlayerEngineState get currentState => _state;

  @override
  Future<ActionResult> openMedia(OpenPlayerMediaRequest request) async {
    openMediaRequests.add(request);
    if (openMediaHandler != null) {
      return openMediaHandler!(request);
    }
    emitState(
      _state.copyWith(
        status: request.autoPlay
            ? PlayerEngineStatus.playing
            : PlayerEngineStatus.paused,
        position: request.startPosition,
        duration: _state.duration > Duration.zero
            ? _state.duration
            : const Duration(minutes: 30),
        hasRenderedFirstFrame: autoRenderFirstFrame,
      ),
    );
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> play(PlayerPlaybackCommandRequest request) async {
    playCount += 1;
    emitState(_state.copyWith(status: PlayerEngineStatus.playing));
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> pause(PlayerPlaybackCommandRequest request) async {
    pauseCount += 1;
    emitState(_state.copyWith(status: PlayerEngineStatus.paused));
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> seek(SeekPlayerRequest request) async {
    seekRequests.add(request);
    emitState(_state.copyWith(position: request.targetPosition));
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setAudioTrack(SetPlayerAudioTrackRequest request) async {
    audioTrackRequests.add(request);
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setSubtitleTrack(
    SetPlayerSubtitleTrackRequest request,
  ) async {
    subtitleTrackRequests.add(request);
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setPlaybackSpeed(
    SetPlayerPlaybackSpeedRequest request,
  ) async {
    playbackSpeedRequests.add(request);
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setVolume(SetPlayerEngineVolumeRequest request) async {
    volumeRequests.add(request);
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> setVideoFit(SetPlayerVideoFitRequest request) async {
    videoFitRequests.add(request);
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
    stopCount += 1;
    emitState(
      _state.copyWith(
        status: PlayerEngineStatus.idle,
        hasRenderedFirstFrame: false,
      ),
    );
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> disposeEngine(
    PlayerPlaybackCommandRequest request,
  ) async {
    disposeCount += 1;
    if (!_controller.isClosed) {
      await _controller.close();
    }
    return ActionResult.success(actionType: request.actionType);
  }
}
