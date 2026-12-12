import 'package:flutter/widgets.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:openfin_core/openfin_core.dart';

import '../data/media_kit_player_engine.dart';
import 'media_kit_subtitle_configuration_mapper.dart';
import 'media_kit_video_fit_mapper.dart';

/// Hardware-accelerated video surface widget wrapping `media_kit_video`'s
/// [Video] widget with `NoVideoControls`, live [PlayerVideoFitMode] scaling,
/// and [SubtitleAppearancePreferences] text-subtitle configuration.
///
/// ### Lifecycle Invariant
/// Sets `wakelock: false` and `pauseUponEnteringBackgroundMode: false` on
/// [Video] because Openfin manages screen wakelock and background-pause vs.
/// Picture-in-Picture continuation explicitly through `PlayerSessionNotifier`
/// and `PlayerDeviceControlService`.
final class MediaKitVideoSurfaceWidget extends StatelessWidget {
  /// Creates a [MediaKitVideoSurfaceWidget].
  const MediaKitVideoSurfaceWidget({
    required this.engine,
    required this.videoFit,
    required this.subtitlePreferences,
    super.key,
  });

  /// Active [MediaKitPlayerEngine] owning the underlying `VideoController`.
  final MediaKitPlayerEngine engine;

  /// Active video surface scaling mode (`contain`, `cover`, `stretch`).
  final PlayerVideoFitMode videoFit;

  /// Active persisted text subtitle appearance preferences (`SRT`/`VTT`).
  final SubtitleAppearancePreferences subtitlePreferences;

  @override
  Widget build(BuildContext context) {
    return Video(
      controller: engine.videoController,
      fit: MediaKitVideoFitMapper.toBoxFit(videoFit),
      // Passing `null` matches `NoVideoControls` without triggering
      // `strict-casts` errors on `media_kit_video`'s `dynamic` constant.
      controls: null,
      wakelock: false,
      pauseUponEnteringBackgroundMode: false,
      subtitleViewConfiguration:
          MediaKitSubtitleConfigurationMapper.toSubtitleViewConfiguration(
            subtitlePreferences,
            visible: engine.currentState.isActiveSubtitleText,
          ),
    );
  }
}
