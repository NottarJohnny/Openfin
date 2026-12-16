import 'package:meta/meta.dart';

import '../../results/openfin_error.dart';
import 'player_engine_status.dart';
import 'player_engine_track.dart';
import 'player_video_fit_mode.dart';

/// Immutable snapshot of an `OpenfinPlayerEngine`'s real-time playback state.
@immutable
final class PlayerEngineState {
  /// Creates an immutable [PlayerEngineState].
  PlayerEngineState({
    this.status = PlayerEngineStatus.idle,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.bufferedPosition = Duration.zero,
    this.playbackSpeed = 1.0,
    this.videoFitMode = PlayerVideoFitMode.contain,
    this.videoWidth,
    this.videoHeight,
    Iterable<PlayerEngineTrack> audioTracks = const <PlayerEngineTrack>[],
    Iterable<PlayerEngineTrack> subtitleTracks = const <PlayerEngineTrack>[],
    this.activeAudioTrackId,
    this.activeSubtitleTrackId,
    this.isActiveSubtitleText = true,
    this.hasRenderedFirstFrame = false,
    this.error,
  }) : audioTracks = List<PlayerEngineTrack>.unmodifiable(audioTracks),
       subtitleTracks = List<PlayerEngineTrack>.unmodifiable(subtitleTracks);

  /// Initial idle state before any media stream is opened.
  static final PlayerEngineState initial = PlayerEngineState();

  /// Current engine lifecycle status.
  final PlayerEngineStatus status;

  /// Current playback timestamp.
  final Duration position;

  /// Total media duration reported by the engine.
  final Duration duration;

  /// Furthest buffered playback timestamp reported by the engine.
  final Duration bufferedPosition;

  /// Active playback rate multiplier (`0.5`–`2.0`).
  final double playbackSpeed;

  /// Active video surface fit mode.
  final PlayerVideoFitMode videoFitMode;

  /// Optional decoded video width in pixels (used for PiP aspect ratio).
  final int? videoWidth;

  /// Optional decoded video height in pixels (used for PiP aspect ratio).
  final int? videoHeight;

  /// Unmodifiable list of engine-discovered audio tracks.
  final List<PlayerEngineTrack> audioTracks;

  /// Unmodifiable list of engine-discovered subtitle tracks.
  final List<PlayerEngineTrack> subtitleTracks;

  /// Currently selected engine audio track identifier, if any.
  final String? activeAudioTrackId;

  /// Currently selected engine subtitle track identifier, or `null` when
  /// subtitles are disabled.
  final String? activeSubtitleTrackId;

  /// Whether the active subtitle track is plain text (`SRT`/`VTT`) eligible
  /// for Flutter `SubtitleView` rendering (`false` for `ASS`/`SSA`/`PGS`
  /// rendered natively by `libmpv` so duplicate overlays are never shown).
  final bool isActiveSubtitleText;

  /// Whether the playback engine has rendered (or readied) at least one video
  /// frame for the currently opened stream.
  ///
  /// Resets to `false` on every `openMedia` / `stop` call and flips to `true`
  /// once the first video frame is ready, enabling the fullscreen launch
  /// backdrop to dismiss cleanly without a black-screen flash.
  final bool hasRenderedFirstFrame;

  /// Structured error emitted when [status] is [PlayerEngineStatus.error].
  final OpenfinError? error;

  /// Returns `true` when video is actively playing.
  bool get isPlaying => status == PlayerEngineStatus.playing;

  /// Returns `true` when the engine is initializing or buffering.
  bool get isBuffering =>
      status == PlayerEngineStatus.loading ||
      status == PlayerEngineStatus.buffering;

  /// Returns a copy of this state with selectively overridden fields.
  PlayerEngineState copyWith({
    PlayerEngineStatus? status,
    Duration? position,
    Duration? duration,
    Duration? bufferedPosition,
    double? playbackSpeed,
    PlayerVideoFitMode? videoFitMode,
    int? videoWidth,
    int? videoHeight,
    bool clearVideoDimensions = false,
    Iterable<PlayerEngineTrack>? audioTracks,
    Iterable<PlayerEngineTrack>? subtitleTracks,
    String? activeAudioTrackId,
    bool clearActiveAudioTrackId = false,
    String? activeSubtitleTrackId,
    bool clearActiveSubtitleTrackId = false,
    bool? isActiveSubtitleText,
    bool? hasRenderedFirstFrame,
    OpenfinError? error,
    bool clearError = false,
  }) {
    return PlayerEngineState(
      status: status ?? this.status,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      bufferedPosition: bufferedPosition ?? this.bufferedPosition,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      videoFitMode: videoFitMode ?? this.videoFitMode,
      videoWidth: clearVideoDimensions ? null : (videoWidth ?? this.videoWidth),
      videoHeight: clearVideoDimensions
          ? null
          : (videoHeight ?? this.videoHeight),
      audioTracks: audioTracks ?? this.audioTracks,
      subtitleTracks: subtitleTracks ?? this.subtitleTracks,
      activeAudioTrackId: clearActiveAudioTrackId
          ? null
          : (activeAudioTrackId ?? this.activeAudioTrackId),
      activeSubtitleTrackId: clearActiveSubtitleTrackId
          ? null
          : (activeSubtitleTrackId ?? this.activeSubtitleTrackId),
      isActiveSubtitleText: isActiveSubtitleText ?? this.isActiveSubtitleText,
      hasRenderedFirstFrame:
          hasRenderedFirstFrame ?? this.hasRenderedFirstFrame,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! PlayerEngineState ||
        other.status != status ||
        other.position != position ||
        other.duration != duration ||
        other.bufferedPosition != bufferedPosition ||
        other.playbackSpeed != playbackSpeed ||
        other.videoFitMode != videoFitMode ||
        other.videoWidth != videoWidth ||
        other.videoHeight != videoHeight ||
        other.activeAudioTrackId != activeAudioTrackId ||
        other.activeSubtitleTrackId != activeSubtitleTrackId ||
        other.isActiveSubtitleText != isActiveSubtitleText ||
        other.hasRenderedFirstFrame != hasRenderedFirstFrame ||
        other.error != error ||
        other.audioTracks.length != audioTracks.length ||
        other.subtitleTracks.length != subtitleTracks.length) {
      return false;
    }
    for (int index = 0; index < audioTracks.length; index++) {
      if (other.audioTracks[index] != audioTracks[index]) {
        return false;
      }
    }
    for (int index = 0; index < subtitleTracks.length; index++) {
      if (other.subtitleTracks[index] != subtitleTracks[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    status,
    position,
    duration,
    bufferedPosition,
    playbackSpeed,
    videoFitMode,
    videoWidth,
    videoHeight,
    Object.hashAll(audioTracks),
    Object.hashAll(subtitleTracks),
    activeAudioTrackId,
    activeSubtitleTrackId,
    isActiveSubtitleText,
    hasRenderedFirstFrame,
    error,
  );

  @override
  String toString() {
    return 'PlayerEngineState('
        'status: $status, '
        'position: $position, '
        'duration: $duration, '
        'playbackSpeed: $playbackSpeed, '
        'videoFitMode: $videoFitMode, '
        'hasRenderedFirstFrame: $hasRenderedFirstFrame'
        ')';
  }
}
