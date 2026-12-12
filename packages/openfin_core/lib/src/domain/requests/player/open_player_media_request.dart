import 'package:meta/meta.dart';

import '../../models/player/player_external_subtitle_source.dart';
import '../../models/player/player_subtitle_render_style.dart';
import '../../models/player/player_video_fit_mode.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to open a media stream inside an
/// `OpenfinPlayerEngine`.
@immutable
final class OpenPlayerMediaRequest extends BaseRequest {
  /// Creates an [OpenPlayerMediaRequest].
  OpenPlayerMediaRequest({
    required this.streamUrl,
    Map<String, String> httpHeaders = const <String, String>{},
    this.startPosition = Duration.zero,
    Iterable<PlayerExternalSubtitleSource> externalSubtitles =
        const <PlayerExternalSubtitleSource>[],
    this.initialPlaybackSpeed = 1.0,
    this.initialVideoFit = PlayerVideoFitMode.contain,
    this.initialSubtitleStyle = PlayerSubtitleRenderStyle.defaults,
    this.autoPlay = true,
    this.initialVolume = 100.0,
    this.loop = false,
    this.externalAudioUrl,
    super.correlationId,
    super.serverId,
  }) : httpHeaders = Map<String, String>.unmodifiable(httpHeaders),
       externalSubtitles = List<PlayerExternalSubtitleSource>.unmodifiable(
         externalSubtitles,
       ),
       super(actionType: ResultActionType.command);

  /// Fully resolved HTTPS media stream URL (Direct Play, Direct Stream, or HLS).
  final String streamUrl;

  /// Optional HTTP headers (for example Jellyfin authorization headers) passed
  /// to the media engine.
  final Map<String, String> httpHeaders;

  /// Initial seek position applied upon opening the stream.
  final Duration startPosition;

  /// External subtitle sources available for this media stream.
  final List<PlayerExternalSubtitleSource> externalSubtitles;

  /// Initial playback rate multiplier (`0.5`–`2.0`).
  final double initialPlaybackSpeed;

  /// Initial video surface scaling mode.
  final PlayerVideoFitMode initialVideoFit;

  /// Initial text subtitle rendering style.
  final PlayerSubtitleRenderStyle initialSubtitleStyle;

  /// Whether playback should start immediately upon opening the media stream.
  ///
  /// Set to `false` when re-opening a stream after a quality or version switch
  /// while the user had playback paused so the paused state is preserved.
  final bool autoPlay;

  /// Initial software engine gain (`0.0` muted to `100.0` full gain).
  ///
  /// Ambient background trailers pass `0.0` so previews begin completely silent
  /// without touching the host device's system media volume.
  final double initialVolume;

  /// Whether the engine should loop the single media item seamlessly upon
  /// reaching the end of the stream (used for ambient detail trailers).
  final bool loop;

  /// Optional external HTTPS audio stream URL paired with a video-only
  /// adaptive stream (wired to `libmpv`'s `audio-file` property).
  final String? externalAudioUrl;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! OpenPlayerMediaRequest ||
        other.streamUrl != streamUrl ||
        other.startPosition != startPosition ||
        other.initialPlaybackSpeed != initialPlaybackSpeed ||
        other.initialVideoFit != initialVideoFit ||
        other.initialSubtitleStyle != initialSubtitleStyle ||
        other.autoPlay != autoPlay ||
        other.initialVolume != initialVolume ||
        other.loop != loop ||
        other.externalAudioUrl != externalAudioUrl ||
        other.correlationId != correlationId ||
        other.serverId != serverId ||
        other.httpHeaders.length != httpHeaders.length ||
        other.externalSubtitles.length != externalSubtitles.length) {
      return false;
    }
    for (final MapEntry<String, String> entry in httpHeaders.entries) {
      if (other.httpHeaders[entry.key] != entry.value) {
        return false;
      }
    }
    for (int index = 0; index < externalSubtitles.length; index++) {
      if (other.externalSubtitles[index] != externalSubtitles[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    streamUrl,
    Object.hashAllUnordered(
      httpHeaders.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
    startPosition,
    Object.hashAll(externalSubtitles),
    initialPlaybackSpeed,
    initialVideoFit,
    initialSubtitleStyle,
    autoPlay,
    initialVolume,
    loop,
    externalAudioUrl,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'OpenPlayerMediaRequest('
        'startPosition: $startPosition, '
        'externalSubtitlesCount: ${externalSubtitles.length}, '
        'initialPlaybackSpeed: $initialPlaybackSpeed, '
        'initialVideoFit: $initialVideoFit, '
        'autoPlay: $autoPlay, '
        'initialVolume: $initialVolume, '
        'loop: $loop, '
        'hasExternalAudio: ${externalAudioUrl != null}'
        ')';
  }
}
