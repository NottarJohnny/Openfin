import 'package:meta/meta.dart';

/// Pure-Dart subtitle render styling contract forwarded to
/// `OpenfinPlayerEngine` and the platform video surface widget.
///
/// Styling overrides apply strictly to plain-text subtitle formats (`SRT`,
/// `VTT`); styled (`ASS`/`SSA`) and bitmap (`PGS`/`VOBSUB`) tracks preserve
/// their native rendering.
@immutable
final class PlayerSubtitleRenderStyle {
  /// Creates an immutable [PlayerSubtitleRenderStyle].
  const PlayerSubtitleRenderStyle({
    required this.showBackground,
    required this.backgroundOpacity,
    required this.fontSize,
  });

  /// Default subtitle render styling matching
  /// `SubtitleAppearancePreferences.defaults`.
  static const PlayerSubtitleRenderStyle defaults = PlayerSubtitleRenderStyle(
    showBackground: true,
    backgroundOpacity: 0.65,
    fontSize: 24.0,
  );

  /// Whether a dark translucent background box is drawn behind subtitle lines.
  final bool showBackground;

  /// Opacity (`0.0`–`1.0`) of the subtitle background box when
  /// [showBackground] is `true`.
  final double backgroundOpacity;

  /// Logical font size (`14.0`–`40.0`) used for rendered text subtitles.
  final double fontSize;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PlayerSubtitleRenderStyle &&
        other.showBackground == showBackground &&
        other.backgroundOpacity == backgroundOpacity &&
        other.fontSize == fontSize;
  }

  @override
  int get hashCode => Object.hash(showBackground, backgroundOpacity, fontSize);

  @override
  String toString() {
    return 'PlayerSubtitleRenderStyle('
        'showBackground: $showBackground, '
        'backgroundOpacity: $backgroundOpacity, '
        'fontSize: $fontSize'
        ')';
  }
}
