import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/player/player_engine_state.dart';
import '../../../domain/requests/player/apply_player_subtitle_style_request.dart';
import '../../../domain/requests/player/open_player_media_request.dart';
import '../../../domain/requests/player/player_playback_command_request.dart';
import '../../../domain/requests/player/seek_player_request.dart';
import '../../../domain/requests/player/set_player_audio_track_request.dart';
import '../../../domain/requests/player/set_player_engine_volume_request.dart';
import '../../../domain/requests/player/set_player_playback_speed_request.dart';
import '../../../domain/requests/player/set_player_subtitle_track_request.dart';
import '../../../domain/requests/player/set_player_video_fit_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/player/openfin_player_engine.dart';

/// Safe fallback implementation of [OpenfinPlayerEngine] returned when no
/// concrete platform playback backend has been wired at the composition root.
///
/// All playback commands return a structured failure carrying
/// [OpenfinErrorCodes.playerEngineNotConfigured] without throwing.
final class UnconfiguredOpenfinPlayerEngine implements OpenfinPlayerEngine {
  /// Creates an [UnconfiguredOpenfinPlayerEngine].
  const UnconfiguredOpenfinPlayerEngine();

  static const OpenfinError _notConfiguredError = OpenfinError(
    code: OpenfinErrorCodes.playerEngineNotConfigured,
    localizationKey: OpenfinErrorLocalizationKeys.playerEngineNotConfigured,
    technicalMessage:
        'No OpenfinPlayerEngine implementation is configured in the active '
        'composition root.',
  );

  @override
  Stream<PlayerEngineState> get stateStream =>
      const Stream<PlayerEngineState>.empty();

  @override
  PlayerEngineState get currentState => PlayerEngineState.initial;

  @override
  Future<ActionResult> openMedia(OpenPlayerMediaRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> play(PlayerPlaybackCommandRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> pause(PlayerPlaybackCommandRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> seek(SeekPlayerRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> setAudioTrack(SetPlayerAudioTrackRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> setSubtitleTrack(
    SetPlayerSubtitleTrackRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> setPlaybackSpeed(
    SetPlayerPlaybackSpeedRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> setVolume(SetPlayerEngineVolumeRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> setVideoFit(SetPlayerVideoFitRequest request) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> applySubtitleStyle(
    ApplyPlayerSubtitleStyleRequest request,
  ) async {
    return ActionResult.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<ActionResult> stop(PlayerPlaybackCommandRequest request) async {
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> disposeEngine(
    PlayerPlaybackCommandRequest request,
  ) async {
    return ActionResult.success(actionType: request.actionType);
  }
}
