import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import 'player_quality_preset.dart';

/// Immutable pre-switch playback snapshot captured by `PlayerSessionNotifier`
/// immediately before initiating a dynamic quality or physical version switch.
///
/// Enables deterministic rollback to the exact previous working stream,
/// timestamp, play/pause state, quality preset, and track preferences when a
/// server negotiation or engine open fails.
@immutable
final class PlayerSessionSwitchSnapshot {
  /// Creates an immutable [PlayerSessionSwitchSnapshot].
  const PlayerSessionSwitchSnapshot({
    required this.position,
    required this.wasPlaying,
    required this.playbackInfo,
    required this.activeSource,
    required this.selectedQualityPreset,
    required this.activeAudioStreamIndex,
    required this.activeSubtitleStreamIndex,
    required this.preferredAudioLanguageCode,
    required this.preferredSubtitleLanguageCode,
    required this.explicitlyDisabledSubtitles,
  });

  /// Playback position captured right before initiating the stream switch.
  final Duration position;

  /// Whether playback was actively playing (`true`) or paused (`false`).
  final bool wasPlaying;

  /// Previously working [JellyfinPlaybackInfo] payload.
  final JellyfinPlaybackInfo playbackInfo;

  /// Previously active [JellyfinPlaybackSource].
  final JellyfinPlaybackSource activeSource;

  /// Previously selected manual quality preset (`null` for `Auto (Original)`).
  final PlayerQualityPreset? selectedQualityPreset;

  /// Previously active Jellyfin audio stream index, if any.
  final int? activeAudioStreamIndex;

  /// Previously active Jellyfin subtitle stream index (`null` for Off).
  final int? activeSubtitleStreamIndex;

  /// Previously active preferred audio language code.
  final String? preferredAudioLanguageCode;

  /// Previously active preferred subtitle language code.
  final String? preferredSubtitleLanguageCode;

  /// Whether subtitles were explicitly disabled before the switch.
  final bool explicitlyDisabledSubtitles;
}
