import 'package:meta/meta.dart';

import '../player/player_subtitle_render_style.dart';

/// Immutable persisted user preferences controlling text subtitle (`SRT`,
/// `VTT`) appearance during video playback.
///
/// Styled (`ASS`/`SSA`) and bitmap (`PGS`/`VOBSUB`) subtitle formats ignore
/// these text styling overrides to preserve native rendering.
@immutable
final class SubtitleAppearancePreferences {
  /// Creates an immutable [SubtitleAppearancePreferences].
  const SubtitleAppearancePreferences({
    this.showBackground = defaultShowBackground,
    this.backgroundOpacity = defaultBackgroundOpacity,
    this.fontSize = defaultFontSize,
  });

  /// Default background visibility (`true`).
  static const bool defaultShowBackground = true;

  /// Default subtitle background opacity (`0.65`).
  static const double defaultBackgroundOpacity = 0.65;

  /// Minimum valid subtitle background opacity (`0.0`).
  static const double minBackgroundOpacity = 0.0;

  /// Maximum valid subtitle background opacity (`1.0`).
  static const double maxBackgroundOpacity = 1.0;

  /// Default subtitle logical font size (`24.0`).
  static const double defaultFontSize = 24.0;

  /// Minimum valid subtitle logical font size (`14.0`).
  static const double minFontSize = 14.0;

  /// Maximum valid subtitle logical font size (`40.0`).
  static const double maxFontSize = 40.0;

  /// Canonical default subtitle appearance preferences.
  static const SubtitleAppearancePreferences defaults =
      SubtitleAppearancePreferences();

  /// Whether a dark translucent background box is rendered behind subtitle
  /// lines.
  final bool showBackground;

  /// Opacity (`0.0`–`1.0`) of the subtitle background box when
  /// [showBackground] is `true`.
  final double backgroundOpacity;

  /// Logical font size (`14.0`–`40.0`) used for rendered text subtitles.
  final double fontSize;

  /// Converts these persisted preferences into a [PlayerSubtitleRenderStyle]
  /// consumed by `OpenfinPlayerEngine` and the video surface widget.
  PlayerSubtitleRenderStyle toRenderStyle() {
    return PlayerSubtitleRenderStyle(
      showBackground: showBackground,
      backgroundOpacity: backgroundOpacity.clamp(
        minBackgroundOpacity,
        maxBackgroundOpacity,
      ),
      fontSize: fontSize.clamp(minFontSize, maxFontSize),
    );
  }

  /// Returns a copy of this preference set with selectively overridden fields.
  SubtitleAppearancePreferences copyWith({
    bool? showBackground,
    double? backgroundOpacity,
    double? fontSize,
  }) {
    return SubtitleAppearancePreferences(
      showBackground: showBackground ?? this.showBackground,
      backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
      fontSize: fontSize ?? this.fontSize,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SubtitleAppearancePreferences &&
        other.showBackground == showBackground &&
        other.backgroundOpacity == backgroundOpacity &&
        other.fontSize == fontSize;
  }

  @override
  int get hashCode => Object.hash(showBackground, backgroundOpacity, fontSize);

  @override
  String toString() {
    return 'SubtitleAppearancePreferences('
        'showBackground: $showBackground, '
        'backgroundOpacity: $backgroundOpacity, '
        'fontSize: $fontSize'
        ')';
  }
}
