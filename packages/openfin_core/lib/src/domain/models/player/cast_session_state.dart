import 'package:meta/meta.dart';

import '../../results/openfin_error.dart';
import 'cast_connection_state.dart';
import 'cast_device_descriptor.dart';
import 'cast_playback_status.dart';

/// Immutable snapshot describing the current remote Cast session, receiver
/// connection, playback timeline, volume, and active track selections.
@immutable
final class CastSessionState {
  /// Creates a [CastSessionState].
  const CastSessionState({
    this.connectionState = CastConnectionState.disconnected,
    this.playbackStatus = CastPlaybackStatus.idle,
    this.connectedDevice,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.volume = 1.0,
    this.isMuted = false,
    this.activeAudioTrackId,
    this.activeSubtitleTrackId,
    this.error,
    this.wasDisconnectedFromNotification = false,
  });

  /// Sentinel disconnected snapshot used before any Cast session starts.
  static const CastSessionState disconnected = CastSessionState();

  /// Current connection lifecycle state with the Cast receiver.
  final CastConnectionState connectionState;

  /// Current remote media playback status reported by the receiver.
  final CastPlaybackStatus playbackStatus;

  /// Currently connected or connecting Cast receiver device, if any.
  final CastDeviceDescriptor? connectedDevice;

  /// Latest reported remote playback position.
  final Duration position;

  /// Latest reported remote media duration.
  final Duration duration;

  /// Normalized remote receiver volume (`0.0` to `1.0`).
  final double volume;

  /// Whether remote receiver audio is currently muted.
  final bool isMuted;

  /// Optional active audio track identifier reported by the receiver.
  final int? activeAudioTrackId;

  /// Optional active subtitle track identifier reported by the receiver.
  final int? activeSubtitleTrackId;

  /// Optional structured error reported on connection or media failure.
  final OpenfinError? error;

  /// Whether this disconnected transition was initiated from the Android VPN
  /// Cast persistent notification's **Disconnect** action so the player knows
  /// to restore local playback paused when backgrounded.
  final bool wasDisconnectedFromNotification;

  /// Whether a Cast receiver is currently connected.
  bool get isConnected => connectionState == CastConnectionState.connected;

  /// Whether a Cast receiver connection is currently in progress.
  bool get isConnecting => connectionState == CastConnectionState.connecting;

  /// Whether the remote receiver is actively playing media.
  bool get isPlaying => playbackStatus == CastPlaybackStatus.playing;

  /// Whether the remote receiver is currently loading or buffering media.
  bool get isBuffering => playbackStatus == CastPlaybackStatus.buffering;

  /// Whether a Cast session is either connecting or connected.
  bool get isActive => isConnecting || isConnected;

  /// Returns a copy of this [CastSessionState] with the given fields replaced.
  CastSessionState copyWith({
    CastConnectionState? connectionState,
    CastPlaybackStatus? playbackStatus,
    CastDeviceDescriptor? connectedDevice,
    bool clearConnectedDevice = false,
    Duration? position,
    Duration? duration,
    double? volume,
    bool? isMuted,
    int? activeAudioTrackId,
    bool clearActiveAudioTrackId = false,
    int? activeSubtitleTrackId,
    bool clearActiveSubtitleTrackId = false,
    OpenfinError? error,
    bool clearError = false,
    bool? wasDisconnectedFromNotification,
  }) {
    return CastSessionState(
      connectionState: connectionState ?? this.connectionState,
      playbackStatus: playbackStatus ?? this.playbackStatus,
      connectedDevice: clearConnectedDevice
          ? null
          : (connectedDevice ?? this.connectedDevice),
      position: position ?? this.position,
      duration: duration ?? this.duration,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      activeAudioTrackId: clearActiveAudioTrackId
          ? null
          : (activeAudioTrackId ?? this.activeAudioTrackId),
      activeSubtitleTrackId: clearActiveSubtitleTrackId
          ? null
          : (activeSubtitleTrackId ?? this.activeSubtitleTrackId),
      error: clearError ? null : (error ?? this.error),
      wasDisconnectedFromNotification:
          wasDisconnectedFromNotification ??
          this.wasDisconnectedFromNotification,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CastSessionState &&
        other.connectionState == connectionState &&
        other.playbackStatus == playbackStatus &&
        other.connectedDevice == connectedDevice &&
        other.position == position &&
        other.duration == duration &&
        other.volume == volume &&
        other.isMuted == isMuted &&
        other.activeAudioTrackId == activeAudioTrackId &&
        other.activeSubtitleTrackId == activeSubtitleTrackId &&
        other.error == error &&
        other.wasDisconnectedFromNotification ==
            wasDisconnectedFromNotification;
  }

  @override
  int get hashCode => Object.hash(
    connectionState,
    playbackStatus,
    connectedDevice,
    position,
    duration,
    volume,
    isMuted,
    activeAudioTrackId,
    activeSubtitleTrackId,
    error,
    wasDisconnectedFromNotification,
  );

  @override
  String toString() {
    return 'CastSessionState('
        'connectionState: $connectionState, '
        'playbackStatus: $playbackStatus, '
        'connectedDevice: $connectedDevice, '
        'position: $position, '
        'duration: $duration, '
        'volume: $volume, '
        'isMuted: $isMuted, '
        'wasDisconnectedFromNotification: $wasDisconnectedFromNotification'
        ')';
  }
}
