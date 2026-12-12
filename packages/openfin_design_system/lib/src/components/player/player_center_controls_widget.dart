import 'package:material_ui/material_ui.dart';

import 'player_round_icon_button_widget.dart';

/// Center transport cluster of the Liquid Glass video player HUD.
///
/// ### Layout Geometry Invariant
/// Places the large primary Play/Pause round button at the exact screen center
/// (`Alignment.center`), and positions the `-10s` and `+10s` round seek buttons
/// horizontally at the exact midpoint between the center and the left/right
/// screen edges (`Alignment(-0.5, 0.0)` and `Alignment(0.5, 0.0)`).
final class PlayerCenterControlsWidget extends StatelessWidget {
  /// Creates a [PlayerCenterControlsWidget].
  const PlayerCenterControlsWidget({
    required this.isPlaying,
    required this.isBuffering,
    required this.playTooltip,
    required this.pauseTooltip,
    required this.rewindTooltip,
    required this.forwardTooltip,
    required this.onTogglePlayPause,
    required this.onRewind10,
    required this.onForward10,
    super.key,
  });

  /// Exact horizontal alignment putting `-10s` halfway between center and left
  /// edge (`-0.5` in Flutter's `-1.0..1.0` coordinate system).
  static const Alignment _rewindAlignment = Alignment(-0.5, 0.0);

  /// Exact horizontal alignment putting `+10s` halfway between center and right
  /// edge (`0.5` in Flutter's `-1.0..1.0` coordinate system).
  static const Alignment _forwardAlignment = Alignment(0.5, 0.0);

  /// Whether playback is currently active.
  final bool isPlaying;

  /// Whether the stream is currently buffering.
  final bool isBuffering;

  /// Localized tooltip for the Play action.
  final String playTooltip;

  /// Localized tooltip for the Pause action.
  final String pauseTooltip;

  /// Localized tooltip for the `-10s` rewind action.
  final String rewindTooltip;

  /// Localized tooltip for the `+10s` forward action.
  final String forwardTooltip;

  /// Invoked when the user taps the centered Play/Pause button.
  final VoidCallback onTogglePlayPause;

  /// Invoked when the user taps the `-10s` button.
  final VoidCallback onRewind10;

  /// Invoked when the user taps the `+10s` button.
  final VoidCallback onForward10;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Stack(
      children: <Widget>[
        Align(
          alignment: _rewindAlignment,
          child: PlayerRoundIconButtonWidget(
            icon: Icons.replay_10_rounded,
            tooltip: rewindTooltip,
            diameter: PlayerRoundIconButtonWidget.seekControlDiameter,
            iconSize: PlayerRoundIconButtonWidget.seekControlIconSize,
            onPressed: onRewind10,
          ),
        ),
        Align(
          child: isBuffering
              ? SizedBox(
                  width: PlayerRoundIconButtonWidget.primaryCenterDiameter,
                  height: PlayerRoundIconButtonWidget.primaryCenterDiameter,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: colorScheme.primary,
                    ),
                  ),
                )
              : PlayerRoundIconButtonWidget(
                  icon: isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  tooltip: isPlaying ? pauseTooltip : playTooltip,
                  diameter: PlayerRoundIconButtonWidget.primaryCenterDiameter,
                  iconSize: PlayerRoundIconButtonWidget.primaryCenterIconSize,
                  onPressed: onTogglePlayPause,
                ),
        ),
        Align(
          alignment: _forwardAlignment,
          child: PlayerRoundIconButtonWidget(
            icon: Icons.forward_10_rounded,
            tooltip: forwardTooltip,
            diameter: PlayerRoundIconButtonWidget.seekControlDiameter,
            iconSize: PlayerRoundIconButtonWidget.seekControlIconSize,
            onPressed: onForward10,
          ),
        ),
      ],
    );
  }
}
