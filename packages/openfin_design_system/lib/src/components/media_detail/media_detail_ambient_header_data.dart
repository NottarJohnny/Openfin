import 'package:material_ui/material_ui.dart';

/// Pure-UI immutable data contract configuring the optional ambient background
/// trailer preview rendered inside `MediaDetailAmbientHeaderWidget`.
///
/// Keeps `openfin_design_system` 100% decoupled from `openfin_core`,
/// `openfin_player`, and `media_kit`: the host feature injects the pre-built
/// [ambientVideoWidget] and handles audio/lifecycle callbacks.
@immutable
final class MediaDetailAmbientHeaderData {
  /// Creates an immutable [MediaDetailAmbientHeaderData].
  const MediaDetailAmbientHeaderData({
    required this.isVideoVisible,
    required this.isMuted,
    required this.showMuteToggle,
    required this.muteTooltip,
    required this.unmuteTooltip,
    this.ambientVideoWidget,
    this.onToggleMute,
    this.onHeaderVisibilityChanged,
  });

  /// Optional live video surface widget crossfaded over the static `16:9`
  /// backdrop once playback is ready.
  final Widget? ambientVideoWidget;

  /// Whether [ambientVideoWidget] should be crossfaded to full opacity over
  /// the static `16:9` backdrop.
  final bool isVideoVisible;

  /// Whether ambient trailer audio is currently muted (`true` = muted icon).
  final bool isMuted;

  /// Whether the circular Glass Mute/Unmute toggle button should be visible.
  final bool showMuteToggle;

  /// Localized accessibility tooltip shown when audio is active and tapping
  /// will mute the preview.
  final String muteTooltip;

  /// Localized accessibility tooltip shown when audio is muted and tapping
  /// will unmute the preview.
  final String unmuteTooltip;

  /// Callback invoked when the user taps the circular Mute/Unmute toggle.
  final VoidCallback? onToggleMute;

  /// Callback invoked when the ambient header scrolls into or completely out
  /// of the detail viewport so the host controller can pause/resume playback.
  final ValueChanged<bool>? onHeaderVisibilityChanged;
}
