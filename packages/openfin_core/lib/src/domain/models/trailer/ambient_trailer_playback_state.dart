import 'package:meta/meta.dart';

import 'ambient_trailer_playback_status.dart';

/// Immutable snapshot describing the live presentation state of an ambient
/// background trailer header.
@immutable
final class AmbientTrailerPlaybackState {
  /// Creates an immutable [AmbientTrailerPlaybackState].
  const AmbientTrailerPlaybackState({
    this.status = AmbientTrailerPlaybackStatus.idle,
    this.isVideoReady = false,
    this.isMuted = true,
    this.hasActiveEngine = false,
    this.activeTrailerKey,
  });

  /// Default initial idle snapshot (muted, video hidden).
  static const AmbientTrailerPlaybackState initial =
      AmbientTrailerPlaybackState();

  /// Current ambient trailer lifecycle status.
  final AmbientTrailerPlaybackStatus status;

  /// Whether at least one video frame is ready and the header should crossfade
  /// from the static `16:9` backdrop into the live video surface.
  final bool isVideoReady;

  /// Whether ambient trailer audio is currently muted (`true` by default and
  /// always reset to `true` on item switch).
  final bool isMuted;

  /// Whether an underlying `OpenfinPlayerEngine` has been allocated and should
  /// be mounted (hidden at `opacity: 0.0` until [isVideoReady] becomes `true`).
  final bool hasActiveEngine;

  /// Unique key of the currently bound `MediaTrailerSource`, or `null` when
  /// idle.
  final String? activeTrailerKey;

  /// Returns `true` when the live video surface should be visible over the
  /// static backdrop.
  bool get shouldShowVideo =>
      isVideoReady && status == AmbientTrailerPlaybackStatus.playing;

  /// Returns `true` when the circular Glass Mute/Unmute toggle should be shown.
  bool get shouldShowMuteToggle => shouldShowVideo;

  /// Returns a copy of this state with selectively overridden fields.
  AmbientTrailerPlaybackState copyWith({
    AmbientTrailerPlaybackStatus? status,
    bool? isVideoReady,
    bool? isMuted,
    bool? hasActiveEngine,
    String? activeTrailerKey,
    bool clearActiveTrailerKey = false,
  }) {
    return AmbientTrailerPlaybackState(
      status: status ?? this.status,
      isVideoReady: isVideoReady ?? this.isVideoReady,
      isMuted: isMuted ?? this.isMuted,
      hasActiveEngine: hasActiveEngine ?? this.hasActiveEngine,
      activeTrailerKey: clearActiveTrailerKey
          ? null
          : (activeTrailerKey ?? this.activeTrailerKey),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AmbientTrailerPlaybackState &&
        other.status == status &&
        other.isVideoReady == isVideoReady &&
        other.isMuted == isMuted &&
        other.hasActiveEngine == hasActiveEngine &&
        other.activeTrailerKey == activeTrailerKey;
  }

  @override
  int get hashCode => Object.hash(
    status,
    isVideoReady,
    isMuted,
    hasActiveEngine,
    activeTrailerKey,
  );

  @override
  String toString() {
    return 'AmbientTrailerPlaybackState('
        'status: $status, '
        'isVideoReady: $isVideoReady, '
        'isMuted: $isMuted, '
        'hasActiveEngine: $hasActiveEngine, '
        'activeTrailerKey: $activeTrailerKey'
        ')';
  }
}
