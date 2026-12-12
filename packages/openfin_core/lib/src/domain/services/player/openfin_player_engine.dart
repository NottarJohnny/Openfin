import '../../models/player/player_engine_state.dart';
import '../../requests/player/apply_player_subtitle_style_request.dart';
import '../../requests/player/open_player_media_request.dart';
import '../../requests/player/player_playback_command_request.dart';
import '../../requests/player/seek_player_request.dart';
import '../../requests/player/set_player_audio_track_request.dart';
import '../../requests/player/set_player_engine_volume_request.dart';
import '../../requests/player/set_player_playback_speed_request.dart';
import '../../requests/player/set_player_subtitle_track_request.dart';
import '../../requests/player/set_player_video_fit_request.dart';
import '../../results/action_result.dart';

/// Pure-Dart video playback engine contract implemented by platform adapters
/// (such as `packages/openfin_player`'s `MediaKitPlayerEngine`).
///
/// Keeps `openfin_core` and `feature_player` strictly decoupled from concrete
/// native player backends while exposing reactive state updates and typed
/// `BaseRequest` / `ActionResult` control commands.
abstract interface class OpenfinPlayerEngine {
  /// Broadcast stream emitting updated [PlayerEngineState] snapshots whenever
  /// playback status, position, duration, buffer, tracks, or errors change.
  Stream<PlayerEngineState> get stateStream;

  /// Latest synchronous [PlayerEngineState] snapshot.
  PlayerEngineState get currentState;

  /// Opens the target stream defined by [request] and begins playback.
  Future<ActionResult> openMedia(OpenPlayerMediaRequest request);

  /// Resumes or starts playback on the currently loaded media stream.
  Future<ActionResult> play(PlayerPlaybackCommandRequest request);

  /// Pauses playback while retaining the current media position.
  Future<ActionResult> pause(PlayerPlaybackCommandRequest request);

  /// Seeks playback to the timestamp specified in [request].
  Future<ActionResult> seek(SeekPlayerRequest request);

  /// Switches the active audio track on the current media stream.
  Future<ActionResult> setAudioTrack(SetPlayerAudioTrackRequest request);

  /// Switches or disables the active subtitle track on the current media
  /// stream.
  Future<ActionResult> setSubtitleTrack(SetPlayerSubtitleTrackRequest request);

  /// Updates the active playback speed multiplier (`0.5`–`2.0`).
  Future<ActionResult> setPlaybackSpeed(SetPlayerPlaybackSpeedRequest request);

  /// Updates the software engine volume (`0.0` muted to `100.0` full gain)
  /// without mutating the device's system media volume.
  Future<ActionResult> setVolume(SetPlayerEngineVolumeRequest request);

  /// Updates the active video surface fit mode (`contain`, `cover`, `stretch`).
  Future<ActionResult> setVideoFit(SetPlayerVideoFitRequest request);

  /// Applies updated text subtitle render styling for `SRT`/`VTT` tracks.
  Future<ActionResult> applySubtitleStyle(
    ApplyPlayerSubtitleStyleRequest request,
  );

  /// Stops active playback and clears the current media pipeline without
  /// permanently disposing the engine instance.
  Future<ActionResult> stop(PlayerPlaybackCommandRequest request);

  /// Releases all native resources and closes [stateStream].
  Future<ActionResult> disposeEngine(PlayerPlaybackCommandRequest request);
}
