import 'dart:async';

import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:openfin_core/openfin_core.dart';

import 'media_kit_track_mapper.dart';

/// Concrete [OpenfinPlayerEngine] implementation powered by `media_kit`
/// (`libmpv`) and `media_kit_video`'s [VideoController].
///
/// Translates all `media_kit` reactive streams (playing, buffering, completed,
/// position, duration, buffer, rate, tracks, video dimensions, and errors)
/// into a single immutable [PlayerEngineState] stream while guarding every
/// command behind structured `ActionResult` error handling.
final class MediaKitPlayerEngine implements OpenfinPlayerEngine {
  /// Creates a [MediaKitPlayerEngine] backed by a fresh `media_kit` [Player]
  /// and [VideoController].
  ///
  /// Optional [player] and [videoController] parameters allow deterministic
  /// injection in unit tests.
  MediaKitPlayerEngine({Player? player, VideoController? videoController})
    : _player = player ?? Player(),
      _stateController = StreamController<PlayerEngineState>.broadcast() {
    _videoController = videoController ?? VideoController(_player);
    _attachSubscriptions();
  }

  final Player _player;
  late final VideoController _videoController;
  final StreamController<PlayerEngineState> _stateController;
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];

  PlayerEngineState _currentState = PlayerEngineState.initial;
  bool _isDisposed = false;

  /// Underlying `media_kit_video` [VideoController] consumed by
  /// `MediaKitVideoSurfaceWidget`.
  VideoController get videoController => _videoController;

  @override
  Stream<PlayerEngineState> get stateStream => _stateController.stream;

  @override
  PlayerEngineState get currentState => _currentState;

  @override
  Future<ActionResult> openMedia(OpenPlayerMediaRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }

    try {
      _emitState(
        _currentState.copyWith(
          status: PlayerEngineStatus.loading,
          position: request.startPosition,
          playbackSpeed: request.initialPlaybackSpeed,
          videoFitMode: request.initialVideoFit,
          clearError: true,
        ),
      );

      final Media playableMedia = Media(
        request.streamUrl,
        httpHeaders: request.httpHeaders.isEmpty ? null : request.httpHeaders,
        start: request.startPosition > Duration.zero
            ? request.startPosition
            : null,
      );

      await _player.setPlaylistMode(PlaylistMode.none);
      await _player.setRate(request.initialPlaybackSpeed);
      await _player.open(playableMedia);

      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return _playbackFailure(
        actionType: request.actionType,
        technicalMessage: 'media_kit failed to open stream: $caughtError',
        cause: caughtError,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<ActionResult> play(PlayerPlaybackCommandRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    try {
      await _player.play();
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return _playbackFailure(
        actionType: request.actionType,
        technicalMessage: 'media_kit failed to resume playback.',
        cause: caughtError,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<ActionResult> pause(PlayerPlaybackCommandRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    try {
      await _player.pause();
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return _playbackFailure(
        actionType: request.actionType,
        technicalMessage: 'media_kit failed to pause playback.',
        cause: caughtError,
        stackTrace: stackTrace,
      );
    }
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

    try {
      await _player.seek(request.targetPosition);
      _emitState(_currentState.copyWith(position: request.targetPosition));
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return _playbackFailure(
        actionType: request.actionType,
        technicalMessage: 'media_kit failed to seek to target position.',
        cause: caughtError,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<ActionResult> setAudioTrack(SetPlayerAudioTrackRequest request) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    try {
      final AudioTrack targetTrack = _player.state.tracks.audio.firstWhere(
        (track) => track.id == request.trackId,
        orElse: () => AudioTrack(request.trackId, null, null),
      );
      await _player.setAudioTrack(targetTrack);
      _emitState(_currentState.copyWith(activeAudioTrackId: request.trackId));
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return _playbackFailure(
        actionType: request.actionType,
        technicalMessage: 'media_kit failed to switch audio track.',
        cause: caughtError,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<ActionResult> setSubtitleTrack(
    SetPlayerSubtitleTrackRequest request,
  ) async {
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    try {
      final String? externalUrl = request.externalSubtitleUrl?.trim();
      if (externalUrl != null && externalUrl.isNotEmpty) {
        await _player.setSubtitleTrack(
          SubtitleTrack.uri(
            externalUrl,
            title: request.externalSubtitleTitle,
            language: request.externalSubtitleLanguageCode,
          ),
        );
        _emitState(
          _currentState.copyWith(
            activeSubtitleTrackId: request.trackId ?? externalUrl,
          ),
        );
        return ActionResult.success(actionType: request.actionType);
      }

      final String? trackId = request.trackId?.trim();
      if (trackId == null || trackId.isEmpty) {
        await _player.setSubtitleTrack(SubtitleTrack.no());
        _emitState(_currentState.copyWith(clearActiveSubtitleTrackId: true));
        return ActionResult.success(actionType: request.actionType);
      }

      final SubtitleTrack targetTrack = _player.state.tracks.subtitle
          .firstWhere(
            (track) => track.id == trackId,
            orElse: () => SubtitleTrack(trackId, null, null),
          );
      await _player.setSubtitleTrack(targetTrack);
      _emitState(_currentState.copyWith(activeSubtitleTrackId: trackId));
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return _playbackFailure(
        actionType: request.actionType,
        technicalMessage: 'media_kit failed to switch subtitle track.',
        cause: caughtError,
        stackTrace: stackTrace,
      );
    }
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

    try {
      await _player.setRate(request.speed);
      _emitState(_currentState.copyWith(playbackSpeed: request.speed));
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return _playbackFailure(
        actionType: request.actionType,
        technicalMessage: 'media_kit failed to update playback speed.',
        cause: caughtError,
        stackTrace: stackTrace,
      );
    }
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
    if (_isDisposed) {
      return _disposedFailure(request.actionType);
    }
    // Text subtitle styling (`SRT`/`VTT`) is rendered declaratively by
    // `MediaKitVideoSurfaceWidget` via `SubtitleViewConfiguration`; native
    // `ASS`/`PGS` tracks continue rendering via `libmpv` unmodified.
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> stop(PlayerPlaybackCommandRequest request) async {
    if (_isDisposed) {
      return ActionResult.success(actionType: request.actionType);
    }
    try {
      await _player.stop();
      _emitState(
        _currentState.copyWith(
          status: PlayerEngineStatus.idle,
          position: Duration.zero,
          clearError: true,
        ),
      );
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return _playbackFailure(
        actionType: request.actionType,
        technicalMessage: 'media_kit failed to stop playback cleanly.',
        cause: caughtError,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<ActionResult> disposeEngine(
    PlayerPlaybackCommandRequest request,
  ) async {
    if (_isDisposed) {
      return ActionResult.success(actionType: request.actionType);
    }
    _isDisposed = true;
    for (final StreamSubscription<Object?> subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    try {
      await _player.dispose();
    } on Object catch (caughtError, stackTrace) {
      await _stateController.close();
      return _playbackFailure(
        actionType: request.actionType,
        technicalMessage: 'media_kit failed while disposing native player.',
        cause: caughtError,
        stackTrace: stackTrace,
      );
    }
    await _stateController.close();
    return ActionResult.success(actionType: request.actionType);
  }

  void _attachSubscriptions() {
    _subscriptions.addAll(<StreamSubscription<Object?>>[
      _player.stream.playing.listen((bool isPlaying) {
        if (_currentState.status == PlayerEngineStatus.error) {
          return;
        }
        final PlayerEngineStatus resolvedStatus = isPlaying
            ? PlayerEngineStatus.playing
            : (_currentState.status == PlayerEngineStatus.completed
                  ? PlayerEngineStatus.completed
                  : PlayerEngineStatus.paused);
        _emitState(_currentState.copyWith(status: resolvedStatus));
      }),
      _player.stream.buffering.listen((bool isBuffering) {
        if (_currentState.status == PlayerEngineStatus.error ||
            _currentState.status == PlayerEngineStatus.completed) {
          return;
        }
        if (isBuffering) {
          _emitState(
            _currentState.copyWith(status: PlayerEngineStatus.buffering),
          );
        } else {
          final PlayerEngineStatus resolvedStatus = _player.state.playing
              ? PlayerEngineStatus.playing
              : PlayerEngineStatus.paused;
          _emitState(_currentState.copyWith(status: resolvedStatus));
        }
      }),
      _player.stream.completed.listen((bool isCompleted) {
        if (isCompleted) {
          _emitState(
            _currentState.copyWith(status: PlayerEngineStatus.completed),
          );
        }
      }),
      _player.stream.position.listen((Duration position) {
        _emitState(_currentState.copyWith(position: position));
      }),
      _player.stream.duration.listen((Duration duration) {
        _emitState(_currentState.copyWith(duration: duration));
      }),
      _player.stream.buffer.listen((Duration bufferedPosition) {
        _emitState(_currentState.copyWith(bufferedPosition: bufferedPosition));
      }),
      _player.stream.rate.listen((double rate) {
        _emitState(_currentState.copyWith(playbackSpeed: rate));
      }),
      _player.stream.width.listen((int? width) {
        if (width != null && width > 0) {
          _emitState(_currentState.copyWith(videoWidth: width));
        }
      }),
      _player.stream.height.listen((int? height) {
        if (height != null && height > 0) {
          _emitState(_currentState.copyWith(videoHeight: height));
        }
      }),
      _player.stream.tracks.listen((Tracks tracks) {
        _emitState(
          _currentState.copyWith(
            audioTracks: MediaKitTrackMapper.mapAudioTracks(tracks.audio),
            subtitleTracks: MediaKitTrackMapper.mapSubtitleTracks(
              tracks.subtitle,
            ),
          ),
        );
      }),
      _player.stream.track.listen((Track activeTrack) {
        final String? audioId = MediaKitTrackMapper.resolveActiveTrackId(
          activeTrack.audio.id,
        );
        final String? subtitleId = MediaKitTrackMapper.resolveActiveTrackId(
          activeTrack.subtitle.id,
        );
        _emitState(
          _currentState.copyWith(
            activeAudioTrackId: audioId,
            clearActiveAudioTrackId: audioId == null,
            activeSubtitleTrackId: subtitleId,
            clearActiveSubtitleTrackId: subtitleId == null,
          ),
        );
      }),
      _player.stream.error.listen((String rawErrorMessage) {
        final String trimmed = rawErrorMessage.trim();
        if (trimmed.isEmpty) {
          return;
        }
        _emitState(
          _currentState.copyWith(
            status: PlayerEngineStatus.error,
            error: OpenfinError(
              code: OpenfinErrorCodes.playerPlaybackFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.playerPlaybackFailed,
              technicalMessage: trimmed,
            ),
          ),
        );
      }),
    ]);
  }

  void _emitState(PlayerEngineState nextState) {
    if (_isDisposed || nextState == _currentState) {
      return;
    }
    _currentState = nextState;
    _stateController.add(nextState);
  }

  ActionResult _disposedFailure(ResultActionType actionType) {
    return ActionResult.failure(
      actionType: actionType,
      error: const OpenfinError(
        code: OpenfinErrorCodes.playerPlaybackFailed,
        localizationKey: OpenfinErrorLocalizationKeys.playerPlaybackFailed,
        technicalMessage:
            'MediaKitPlayerEngine has already been disposed and cannot execute '
            'further commands.',
      ),
    );
  }

  ActionResult _playbackFailure({
    required ResultActionType actionType,
    required String technicalMessage,
    required Object cause,
    required StackTrace stackTrace,
  }) {
    final OpenfinError structuredError = OpenfinError(
      code: OpenfinErrorCodes.playerPlaybackFailed,
      localizationKey: OpenfinErrorLocalizationKeys.playerPlaybackFailed,
      technicalMessage: technicalMessage,
      cause: cause,
      stackTrace: stackTrace,
    );
    _emitState(
      _currentState.copyWith(
        status: PlayerEngineStatus.error,
        error: structuredError,
      ),
    );
    return ActionResult.failure(actionType: actionType, error: structuredError);
  }
}
