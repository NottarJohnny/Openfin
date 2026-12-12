import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/trailer_player_error_kind.dart';

/// Immutable UI state snapshot driving `TrailerPlayerPage` and its minimal
/// Liquid Glass playback HUD.
@immutable
final class TrailerPlayerViewState {
  /// Creates an immutable [TrailerPlayerViewState].
  const TrailerPlayerViewState({
    required this.intent,
    required this.engineState,
    this.isInitializing = true,
    this.isHudVisible = true,
    this.isMuted = false,
    this.isScrubbing = false,
    this.scrubPosition = Duration.zero,
    this.errorKind,
    this.externalLaunchFailed = false,
  });

  /// Active fullscreen trailer navigation intent.
  final TrailerPlaybackIntent intent;

  /// Latest engine playback snapshot reported by [OpenfinPlayerEngine].
  final PlayerEngineState engineState;

  /// Whether stream resolution and initial open are still in progress.
  final bool isInitializing;

  /// Whether the minimal Liquid Glass playback HUD is currently visible.
  final bool isHudVisible;

  /// Whether fullscreen trailer audio is muted (`false` by default so sound
  /// plays immediately when tapping **Watch Trailer**).
  final bool isMuted;

  /// Whether the user is actively dragging the timeline scrubber.
  final bool isScrubbing;

  /// Preview playback timestamp shown while [isScrubbing] is `true`.
  final Duration scrubPosition;

  /// Categorized error shown in `TrailerPlayerErrorRecoveryWidget`, or `null`
  /// when playback is healthy.
  final TrailerPlayerErrorKind? errorKind;

  /// Whether a recent **Open Externally** launch attempt failed so an inline
  /// localized notice can be displayed inside the error card.
  final bool externalLaunchFailed;

  /// Effective playback position accounting for active timeline scrubbing.
  Duration get effectivePosition =>
      isScrubbing ? scrubPosition : engineState.position;

  /// Normalized `0.0..1.0` playback progress ratio.
  double get progressFraction {
    final int totalMs = engineState.duration.inMilliseconds;
    if (totalMs <= 0) {
      return 0.0;
    }
    return (effectivePosition.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  /// Normalized `0.0..1.0` buffered progress ratio.
  double get bufferedFraction {
    final int totalMs = engineState.duration.inMilliseconds;
    if (totalMs <= 0) {
      return 0.0;
    }
    return (engineState.bufferedPosition.inMilliseconds / totalMs).clamp(
      0.0,
      1.0,
    );
  }

  /// Returns `true` when the fullscreen trailer can offer an **Open
  /// Externally** fallback button (remote YouTube trailers with an HTTPS URL).
  bool get canOpenExternally =>
      intent.trailer.isYouTube &&
      intent.trailer.externalLaunchUrl != null &&
      intent.trailer.externalLaunchUrl!.trim().isNotEmpty;

  /// Returns a copy of this state with selectively overridden fields.
  TrailerPlayerViewState copyWith({
    PlayerEngineState? engineState,
    bool? isInitializing,
    bool? isHudVisible,
    bool? isMuted,
    bool? isScrubbing,
    Duration? scrubPosition,
    TrailerPlayerErrorKind? errorKind,
    bool clearErrorKind = false,
    bool? externalLaunchFailed,
  }) {
    return TrailerPlayerViewState(
      intent: intent,
      engineState: engineState ?? this.engineState,
      isInitializing: isInitializing ?? this.isInitializing,
      isHudVisible: isHudVisible ?? this.isHudVisible,
      isMuted: isMuted ?? this.isMuted,
      isScrubbing: isScrubbing ?? this.isScrubbing,
      scrubPosition: scrubPosition ?? this.scrubPosition,
      errorKind: clearErrorKind ? null : (errorKind ?? this.errorKind),
      externalLaunchFailed: externalLaunchFailed ?? this.externalLaunchFailed,
    );
  }
}
