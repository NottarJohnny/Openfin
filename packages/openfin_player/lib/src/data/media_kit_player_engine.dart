import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:openfin_core/openfin_core.dart';

import '../domain/media_kit_engine_profile.dart';
import 'media_kit_track_mapper.dart';
import 'openfin_player_bootstrap.dart';

/// Concrete [OpenfinPlayerEngine] implementation powered by `media_kit`
/// (`libmpv`) and `media_kit_video`'s [VideoController].
///
/// Translates all `media_kit` reactive streams (playing, buffering, completed,
/// position, duration, buffer, rate, tracks, video dimensions, and errors)
/// into a single immutable [PlayerEngineState] stream while guarding every
/// command behind structured `ActionResult` error handling.
final class MediaKitPlayerEngine implements OpenfinPlayerEngine {
  /// Creates a [MediaKitPlayerEngine] backed by a fresh `media_kit` [Player]
  /// and [VideoController] tuned for [profile].
  ///
  /// Optional [player] and [videoController] parameters allow deterministic
  /// injection in unit tests.
  MediaKitPlayerEngine({
    Player? player,
    VideoController? videoController,
    this.profile = MediaKitEngineProfile.fullPlayback,
  }) : _player = player ?? _createDefaultPlayer(profile),
       _stateController = StreamController<PlayerEngineState>.broadcast() {
    _videoController =
        videoController ??
        VideoController(
          _player,
          // `enableHardwareAcceleration` defaults to `true` in
          // `VideoControllerConfiguration`; attach the Android surface after
          // video parameters settle for clean zero-copy MediaCodec output.
          configuration: const VideoControllerConfiguration(
            androidAttachSurfaceAfterVideoParameters: true,
          ),
        );
    _attachSubscriptions();
  }

  /// Buffer and demuxer profile applied to this `libmpv` instance.
  final MediaKitEngineProfile profile;

  /// Network socket timeout (`15 seconds`) preventing indefinite stalls over
  /// lossy mobile or WireGuard links.
  static const int _networkTimeoutSeconds = 15;

  /// FFmpeg/lavf HTTP reconnect options recovering automatically from
  /// transient TCP/VPN resets during streaming.
  static const String _streamReconnectLavfOptions =
      'reconnect=1,reconnect_streamed=1,reconnect_delay_max=5';

  /// Android zero-copy MediaCodec hardware decode preference order.
  static const String _androidZeroCopyHwdecOrder =
      'mediacodec,mediacodec-copy,auto-safe';

  static Player _createDefaultPlayer(MediaKitEngineProfile profile) {
    // WHY: Composition roots may defer `MediaKit` native warmup past Frame 1
    // to speed up cold startup. Lazily calling `ensureInitialized()` right
    // before allocating a default `Player` guarantees safety even if playback
    // starts before the post-frame warmup runs.
    OpenfinPlayerBootstrap.ensureInitialized();
    return Player(
      configuration: PlayerConfiguration(
        bufferSize: profile.forwardBufferBytes,
      ),
    );
  }

  final Player _player;
  late final VideoController _videoController;
  final StreamController<PlayerEngineState> _stateController;
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];

  PlayerEngineState _currentState = PlayerEngineState.initial;
  bool _isDisposed = false;
  bool _hasConfiguredNativeProperties = false;
  int _openGeneration = 0;
  int _firstFrameGeneration = 0;
  Duration? _pendingInitialSeekPosition;
  bool _isApplyingInitialSeek = false;
  bool _isAwaitingInitialMediaReady = false;
  bool _expectedAutoPlay = true;
  bool _hasVideoControllerRenderedFirstFrame = false;
  Timer? _firstFrameFallbackTimer;

  /// Defensive safety timeout (`3 seconds`) after playback becomes active
  /// before marking [PlayerEngineState.hasRenderedFirstFrame] `true` if the
  /// platform video texture never completes `waitUntilFirstFrameRendered` (for
  /// example audio-only streams or headless test controllers).
  static const Duration firstFrameReadinessFallbackTimeout = Duration(
    seconds: 3,
  );

  /// Pattern matching sensitive key/value pairs (`api_key=...`, `Token="..."`,
  /// `access_token=...`, etc.) in URLs or comma-separated Jellyfin headers.
  static final RegExp _sensitiveQueryParamPattern = RegExp(
    r'(\b(?:api_key|token|access_token|password|secret)\s*=\s*"?)[^"\s&,;'
    "']+",
    caseSensitive: false,
  );

  /// Pattern matching sensitive HTTP header values (`Authorization`,
  /// `X-Emby-Token`, `X-MediaBrowser-Token`) in diagnostic messages.
  static final RegExp _sensitiveHeaderPattern = RegExp(
    r'((?:authorization|x-emby-token|x-mediabrowser-token)\s*[:=]\s*)[^\r\n,;]+',
    caseSensitive: false,
  );

  /// Redacts embedded credentials (`api_key`, `token`, `Authorization`, etc.)
  /// and `/t/<64-hex-token>/` loopback capability tokens from raw `libmpv` or
  /// Dart diagnostic messages before storing them in
  /// [OpenfinError.technicalMessage].
  static String sanitizeDiagnosticMessage(String rawMessage) {
    final String redactedBridgeTokens =
        OpenfinServerUrlValidator.redactLoopbackBridgeToken(rawMessage);
    final String redactedQuery = redactedBridgeTokens.replaceAllMapped(
      _sensitiveQueryParamPattern,
      (Match match) => '${match.group(1)}[REDACTED]',
    );
    return redactedQuery.replaceAllMapped(
      _sensitiveHeaderPattern,
      (Match match) => '${match.group(1)}[REDACTED]',
    );
  }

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
      _cancelFirstFrameFallbackTimer();
      _openGeneration++;
      final int firstFrameGeneration = ++_firstFrameGeneration;
      _pendingInitialSeekPosition = request.startPosition > Duration.zero
          ? request.startPosition
          : null;
      _isApplyingInitialSeek = false;
      // WHY: `libmpv` frequently emits `playing=false` and `buffering=false`
      // while opening a remote HTTP/HLS stream before the first frame decodes.
      // Tracking `_isAwaitingInitialMediaReady` prevents premature downgrade
      // from `loading` to `paused`, avoiding any dead-gap spinner flicker when
      // the player HUD hides or locks during stream startup.
      _isAwaitingInitialMediaReady = true;
      _expectedAutoPlay = request.autoPlay;

      // Clear stale duration, track lists, active tracks, dimensions, and
      // first-frame readiness from any previously opened stream so episode
      // transitions and HLS retries never match against outgoing metadata.
      _emitState(
        _currentState.copyWith(
          status: PlayerEngineStatus.loading,
          position: request.startPosition,
          duration: Duration.zero,
          bufferedPosition: Duration.zero,
          playbackSpeed: request.initialPlaybackSpeed,
          videoFitMode: request.initialVideoFit,
          clearVideoDimensions: true,
          audioTracks: const <PlayerEngineTrack>[],
          subtitleTracks: const <PlayerEngineTrack>[],
          clearActiveAudioTrackId: true,
          clearActiveSubtitleTrackId: true,
          isActiveSubtitleText: true,
          hasRenderedFirstFrame: false,
          clearError: true,
        ),
      );
      _observeFirstFrameRendered(firstFrameGeneration);

      // Configure `libmpv` cache, demuxer RAM bounds, network reconnect flags,
      // and Android zero-copy hardware decoding idempotently before first open.
      await _configureNativeEnginePropertiesIfNeeded();

      // Reset `start` on zero-offset opens so a previous resume timestamp
      // never leaks into a Restart or Next Episode open in `libmpv`, and reset
      // native `sub-visibility` until a non-text subtitle track is selected.
      if (request.startPosition <= Duration.zero) {
        await _setNativeProperty('start', 'none');
      }
      await _setNativeSubtitleVisibility(false);

      final Media playableMedia = Media(
        request.streamUrl,
        httpHeaders: request.httpHeaders.isEmpty ? null : request.httpHeaders,
        start: request.startPosition > Duration.zero
            ? request.startPosition
            : null,
      );

      // Apply looping mode (`PlaylistMode.single` for seamless ambient trailer
      // loops), initial software engine volume (`0.0` for muted ambient
      // previews), and playback rate before opening the stream so the first
      // rendered frame never emits an audible pop.
      await _player.setPlaylistMode(
        request.loop ? PlaylistMode.single : PlaylistMode.none,
      );
      await _player.setVolume(
        request.initialVolume
            .clamp(
              SetPlayerEngineVolumeRequest.minVolume,
              SetPlayerEngineVolumeRequest.maxVolume,
            )
            .toDouble(),
      );
      await _player.setRate(request.initialPlaybackSpeed);
      await _player.open(playableMedia, play: request.autoPlay);

      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      // Do NOT also emit `PlayerEngineStatus.error` onto `_stateController`
      // here; callers inspect the returned `ActionResult.failure` directly,
      // preventing duplicate HLS fallback triggers.
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerPlaybackFailed,
          localizationKey: OpenfinErrorLocalizationKeys.playerPlaybackFailed,
          technicalMessage: sanitizeDiagnosticMessage(
            'media_kit failed to open stream: $caughtError',
          ),
          cause: caughtError,
          stackTrace: stackTrace,
        ),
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
      _isAwaitingInitialMediaReady = false;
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
      _openGeneration++;
      _pendingInitialSeekPosition = null;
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
      AudioTrack? matchedTrack;
      for (final AudioTrack candidate in _player.state.tracks.audio) {
        if (candidate.id == request.trackId) {
          matchedTrack = candidate;
          break;
        }
      }
      if (matchedTrack == null) {
        final String normalizedId = request.trackId.trim().toLowerCase();
        if (normalizedId == 'auto') {
          matchedTrack = AudioTrack.auto();
        } else if (normalizedId == 'no') {
          matchedTrack = AudioTrack.no();
        } else {
          // Never fabricate a nonexistent `libmpv` audio track ID — doing so
          // executes `set aid <invalid>` and silences audio playback.
          return ActionResult.success(actionType: request.actionType);
        }
      }
      await _player.setAudioTrack(matchedTrack);
      _emitState(_currentState.copyWith(activeAudioTrackId: matchedTrack.id));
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
        await _setNativeSubtitleVisibility(!request.isTextSubtitle);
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
            isActiveSubtitleText: request.isTextSubtitle,
          ),
        );
        return ActionResult.success(actionType: request.actionType);
      }

      final String? trackId = request.trackId?.trim();
      if (trackId == null || trackId.isEmpty) {
        await _setNativeSubtitleVisibility(false);
        await _player.setSubtitleTrack(SubtitleTrack.no());
        _emitState(
          _currentState.copyWith(
            clearActiveSubtitleTrackId: true,
            isActiveSubtitleText: true,
          ),
        );
        return ActionResult.success(actionType: request.actionType);
      }

      SubtitleTrack? matchedTrack;
      for (final SubtitleTrack candidate in _player.state.tracks.subtitle) {
        if (candidate.id == trackId) {
          matchedTrack = candidate;
          break;
        }
      }
      if (matchedTrack == null) {
        return ActionResult.success(actionType: request.actionType);
      }

      // Enable `libmpv`'s native renderer for bitmap (`PGS`/`VOBSUB`) and
      // styled (`ASS`/`SSA`) tracks, while disabling it for plain-text
      // (`SRT`/`VTT`) tracks so Flutter's `SubtitleView` renders them with
      // the user's custom appearance without duplicate subtitles.
      await _setNativeSubtitleVisibility(!request.isTextSubtitle);
      await _player.setSubtitleTrack(matchedTrack);
      _emitState(
        _currentState.copyWith(
          activeSubtitleTrackId: matchedTrack.id,
          isActiveSubtitleText: request.isTextSubtitle,
        ),
      );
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
    try {
      await _player.setVolume(request.volume);
      return ActionResult.success(actionType: request.actionType);
    } on Object catch (caughtError, stackTrace) {
      return _playbackFailure(
        actionType: request.actionType,
        technicalMessage: 'media_kit failed to update software volume.',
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
      _cancelFirstFrameFallbackTimer();
      _openGeneration++;
      _firstFrameGeneration++;
      _pendingInitialSeekPosition = null;
      _isAwaitingInitialMediaReady = false;
      await _player.stop();
      _emitState(
        _currentState.copyWith(
          status: PlayerEngineStatus.idle,
          position: Duration.zero,
          hasRenderedFirstFrame: false,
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
    _cancelFirstFrameFallbackTimer();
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
        if (isPlaying) {
          _isAwaitingInitialMediaReady = false;
          _emitState(
            _currentState.copyWith(
              status: PlayerEngineStatus.playing,
              clearError: true,
            ),
          );
          _handleActivePlaybackForFirstFrame();
          unawaited(_applyPendingInitialSeekIfReady());
          return;
        }
        if (_currentState.status == PlayerEngineStatus.error) {
          return;
        }
        if (_isAwaitingInitialMediaReady &&
            (_expectedAutoPlay || _currentState.duration <= Duration.zero)) {
          return;
        }
        final PlayerEngineStatus resolvedStatus =
            _currentState.status == PlayerEngineStatus.completed
            ? PlayerEngineStatus.completed
            : PlayerEngineStatus.paused;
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
          return;
        }
        if (_player.state.playing) {
          _isAwaitingInitialMediaReady = false;
          _emitState(
            _currentState.copyWith(status: PlayerEngineStatus.playing),
          );
          _handleActivePlaybackForFirstFrame();
          return;
        }
        if (_isAwaitingInitialMediaReady &&
            (_expectedAutoPlay || _currentState.duration <= Duration.zero)) {
          return;
        }
        _emitState(_currentState.copyWith(status: PlayerEngineStatus.paused));
      }),
      _player.stream.completed.listen((bool isCompleted) {
        if (isCompleted) {
          _isAwaitingInitialMediaReady = false;
          _emitState(
            _currentState.copyWith(status: PlayerEngineStatus.completed),
          );
        }
      }),
      _player.stream.position.listen((Duration position) {
        final Duration? pendingTarget = _pendingInitialSeekPosition;
        if (pendingTarget != null) {
          if (position > Duration.zero &&
              (position - pendingTarget).abs() <= const Duration(seconds: 2)) {
            _pendingInitialSeekPosition = null;
          } else if (position < const Duration(seconds: 2)) {
            // Suppress transient `00:00` emissions while the initial resume
            // seek is still settling so Jellyfin `Start` reports the true
            // resume timestamp instead of overwriting it with zero.
            return;
          }
        }
        _emitState(_currentState.copyWith(position: position));
      }),
      _player.stream.duration.listen((Duration duration) {
        if (duration > Duration.zero &&
            !_expectedAutoPlay &&
            _isAwaitingInitialMediaReady) {
          _isAwaitingInitialMediaReady = false;
          _emitState(
            _currentState.copyWith(
              duration: duration,
              status: _currentState.status == PlayerEngineStatus.loading
                  ? PlayerEngineStatus.paused
                  : _currentState.status,
            ),
          );
          _handleActivePlaybackForFirstFrame();
        } else {
          _emitState(_currentState.copyWith(duration: duration));
        }
        if (duration > Duration.zero) {
          unawaited(_applyPendingInitialSeekIfReady());
        }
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
        final String sanitized = sanitizeDiagnosticMessage(
          rawErrorMessage.trim(),
        );
        if (sanitized.isEmpty) {
          return;
        }
        // WHY: `libmpv` occasionally emits non-fatal demuxer/property warnings
        // onto `stream.error` while playback is already actively decoding.
        // Ignoring non-fatal warnings during active playback prevents latching
        // an unclosable error overlay over a playing video.
        if (_player.state.playing && _currentState.duration > Duration.zero) {
          return;
        }
        _cancelFirstFrameFallbackTimer();
        _isAwaitingInitialMediaReady = false;
        _emitState(
          _currentState.copyWith(
            status: PlayerEngineStatus.error,
            error: OpenfinError(
              code: OpenfinErrorCodes.playerPlaybackFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.playerPlaybackFailed,
              technicalMessage: sanitized,
            ),
          ),
        );
      }),
    ]);
  }

  void _observeFirstFrameRendered(int firstFrameGeneration) {
    // WHY: `VideoController.waitUntilFirstFrameRendered` resolves when the
    // native GPU surface has produced its first decoded frame. Guarding with
    // `_firstFrameGeneration` and `_isDisposed` ensures a late completion from
    // an outgoing stream can never mark a newly opened stream as ready.
    unawaited(
      _videoController.waitUntilFirstFrameRendered.then<void>(
        (_) {
          _hasVideoControllerRenderedFirstFrame = true;
          _markFirstFrameReadyIfEligible(
            firstFrameGeneration: firstFrameGeneration,
          );
        },
        onError: (Object _, StackTrace _) {
          // Non-fatal: the post-`playing` safety timer guarantees the launch
          // backdrop still dismisses if a headless or audio-only backend fails
          // to report GPU texture readiness.
        },
      ),
    );
  }

  void _handleActivePlaybackForFirstFrame() {
    if (_isDisposed || _currentState.hasRenderedFirstFrame) {
      return;
    }
    final int activeGeneration = _firstFrameGeneration;
    if (_hasVideoControllerRenderedFirstFrame) {
      _markFirstFrameReadyIfEligible(firstFrameGeneration: activeGeneration);
      return;
    }
    if (_firstFrameFallbackTimer != null) {
      return;
    }
    // WHY: If playback is already active (`playing`, or paused with valid
    // duration when `autoPlay == false`) but the video texture has not yet
    // signalled `waitUntilFirstFrameRendered`, arm a defensive 3-second safety
    // timer so audio-only streams or unusual hardware decoders never trap the
    // fullscreen launch backdrop indefinitely.
    _firstFrameFallbackTimer = Timer(firstFrameReadinessFallbackTimeout, () {
      _firstFrameFallbackTimer = null;
      if (_isDisposed ||
          activeGeneration != _firstFrameGeneration ||
          _currentState.hasRenderedFirstFrame) {
        return;
      }
      if (_isPlaybackReadyForFirstFrame) {
        _emitState(_currentState.copyWith(hasRenderedFirstFrame: true));
      }
    });
  }

  void _markFirstFrameReadyIfEligible({required int firstFrameGeneration}) {
    if (_isDisposed ||
        firstFrameGeneration != _firstFrameGeneration ||
        _currentState.hasRenderedFirstFrame ||
        !_isPlaybackReadyForFirstFrame) {
      return;
    }
    _cancelFirstFrameFallbackTimer();
    _emitState(_currentState.copyWith(hasRenderedFirstFrame: true));
  }

  bool get _isPlaybackReadyForFirstFrame {
    return _currentState.status == PlayerEngineStatus.playing ||
        (!_expectedAutoPlay &&
            _currentState.status == PlayerEngineStatus.paused &&
            _currentState.duration > Duration.zero);
  }

  void _cancelFirstFrameFallbackTimer() {
    _firstFrameFallbackTimer?.cancel();
    _firstFrameFallbackTimer = null;
  }

  Future<void> _applyPendingInitialSeekIfReady() async {
    final Duration? target = _pendingInitialSeekPosition;
    if (_isDisposed ||
        target == null ||
        _isApplyingInitialSeek ||
        _currentState.duration <= Duration.zero) {
      return;
    }

    final int generation = _openGeneration;
    final Duration clampedTarget = target > _currentState.duration
        ? _currentState.duration
        : target;
    if (_player.state.position > Duration.zero &&
        (_player.state.position - clampedTarget).abs() <=
            const Duration(seconds: 2)) {
      _pendingInitialSeekPosition = null;
      return;
    }

    _isApplyingInitialSeek = true;
    try {
      await _player.seek(clampedTarget);
      if (!_isDisposed && generation == _openGeneration) {
        _emitState(_currentState.copyWith(position: clampedTarget));
      }
    } on Object {
      // Best-effort resume seek; playback continues cleanly if stream is
      // non-seekable.
    } finally {
      if (generation == _openGeneration) {
        _pendingInitialSeekPosition = null;
      }
      _isApplyingInitialSeek = false;
    }
  }

  Future<void> _configureNativeEnginePropertiesIfNeeded() async {
    if (_hasConfiguredNativeProperties || _isDisposed) {
      return;
    }
    _hasConfiguredNativeProperties = true;

    // WHY: Explicitly disable on-disk caching (`cache-on-disk=no`), bound RAM
    // demuxer buffers by `profile`, enable FFmpeg HTTP reconnects for mobile
    // roaming/VPN hiccups, and prefer zero-copy MediaCodec on Android.
    await _setNativeProperty('cache', 'yes');
    await _setNativeProperty('cache-on-disk', 'no');
    await _setNativeProperty(
      'demuxer-max-bytes',
      '${profile.forwardBufferBytes}',
    );
    await _setNativeProperty(
      'demuxer-max-back-bytes',
      '${profile.backBufferBytes}',
    );
    await _setNativeProperty(
      'demuxer-readahead-secs',
      '${profile.readaheadSeconds}',
    );
    await _setNativeProperty('network-timeout', '$_networkTimeoutSeconds');
    await _setNativeProperty('stream-lavf-o', _streamReconnectLavfOptions);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _setNativeProperty('hwdec', _androidZeroCopyHwdecOrder);
    }
  }

  Future<void> _setNativeSubtitleVisibility(bool isVisible) async {
    await _setNativeProperty('sub-visibility', isVisible ? 'yes' : 'no');
  }

  Future<void> _setNativeProperty(String property, String value) async {
    if (_isDisposed) {
      return;
    }
    try {
      final PlatformPlayer? platform = _player.platform;
      if (platform is NativePlayer) {
        await platform.setProperty(property, value);
      }
    } on Object {
      // Ignore on non-native backends or test doubles.
    }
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
