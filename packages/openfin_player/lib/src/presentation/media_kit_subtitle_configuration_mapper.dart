import 'package:flutter/widgets.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:openfin_core/openfin_core.dart';

/// Maps persisted [SubtitleAppearancePreferences] into a `media_kit_video`
/// [SubtitleViewConfiguration] for plain-text subtitles (`SRT`/`VTT`).
///
/// Styled (`ASS`/`SSA`) and bitmap (`PGS`/`VOBSUB`) subtitles are rendered
/// natively by `libmpv` directly on the video frame and are unaffected by
/// Flutter's [SubtitleViewConfiguration].
abstract final class MediaKitSubtitleConfigurationMapper {
  /// Base text color used for plain-text subtitles over video frames.
  static const Color _subtitleTextColor = Color(0xFFFFFFFF);

  /// Base dark scrim color tinted with the user's configured background
  /// opacity when `showBackground` is enabled.
  static const Color _subtitleBackgroundBaseColor = Color(0xFF000000);

  /// Fully transparent color used when subtitle background is disabled.
  static const Color _transparentColor = Color(0x00000000);

  /// Subtle drop shadow preserving text readability when `showBackground` is
  /// turned off.
  static const List<Shadow> _subtitleReadabilityShadows = <Shadow>[
    Shadow(color: Color(0xCC000000), blurRadius: 4.0, offset: Offset(0.0, 1.0)),
  ];

  /// Default bottom safe padding lifting subtitles slightly above the bottom
  /// video edge.
  static const EdgeInsets _subtitlePadding = EdgeInsets.fromLTRB(
    24.0,
    0.0,
    24.0,
    28.0,
  );

  /// Converts [preferences] into a [SubtitleViewConfiguration].
  ///
  /// When [visible] is `false` (for example, while `libmpv` renders styled
  /// `ASS`/`SSA` or bitmap `PGS`/`VOBSUB` tracks natively on the video frame),
  /// Flutter's `SubtitleView` is hidden so duplicate subtitles never appear.
  static SubtitleViewConfiguration toSubtitleViewConfiguration(
    SubtitleAppearancePreferences preferences, {
    bool visible = true,
  }) {
    final double clampedOpacity = preferences.backgroundOpacity.clamp(
      SubtitleAppearancePreferences.minBackgroundOpacity,
      SubtitleAppearancePreferences.maxBackgroundOpacity,
    );
    final double clampedFontSize = preferences.fontSize.clamp(
      SubtitleAppearancePreferences.minFontSize,
      SubtitleAppearancePreferences.maxFontSize,
    );

    return SubtitleViewConfiguration(
      visible: visible,
      padding: _subtitlePadding,
      style: TextStyle(
        height: 1.4,
        fontSize: clampedFontSize,
        color: _subtitleTextColor,
        fontWeight: FontWeight.w500,
        backgroundColor: preferences.showBackground
            ? _subtitleBackgroundBaseColor.withValues(alpha: clampedOpacity)
            : _transparentColor,
        shadows: _subtitleReadabilityShadows,
      ),
    );
  }
}
