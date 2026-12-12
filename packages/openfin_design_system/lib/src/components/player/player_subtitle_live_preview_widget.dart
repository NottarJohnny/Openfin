import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';

/// Live subtitle appearance preview card rendering a localized sample subtitle
/// line over a dark cinema video-like backdrop.
///
/// Reused inside **Settings → UI Components → Player** so users immediately see
/// how background visibility, background opacity, and font size affect text
/// subtitles (`SRT`/`VTT`).
final class PlayerSubtitleLivePreviewWidget extends StatelessWidget {
  /// Creates a [PlayerSubtitleLivePreviewWidget].
  const PlayerSubtitleLivePreviewWidget({
    required this.sampleText,
    required this.showBackground,
    required this.backgroundOpacity,
    required this.fontSize,
    super.key,
  });

  /// Minimum preview viewport height (`124dp`) giving realistic cinema framing
  /// without dominating the Settings pane.
  static const double _previewMinHeight = 124.0;

  /// Base dark cinema gradient stops simulating a dark movie frame.
  static const Color _backdropTopColor = Color(0xFF141824);
  static const Color _backdropBottomColor = Color(0xFF06070B);

  /// Drop shadow preserving subtitle legibility when [showBackground] is `false`.
  static const List<Shadow> _subtitleShadows = <Shadow>[
    Shadow(color: Color(0xCC000000), blurRadius: 4.0, offset: Offset(0.0, 1.0)),
  ];

  /// Localized sample subtitle string rendered inside the preview frame.
  final String sampleText;

  /// Whether the dark translucent box behind the subtitle text is enabled.
  final bool showBackground;

  /// Opacity (`0.0`–`1.0`) of the subtitle background box.
  final double backgroundOpacity;

  /// Logical font size (`14.0`–`40.0`) of the preview subtitle text.
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final double clampedOpacity = backgroundOpacity.clamp(0.0, 1.0);
    final double clampedFontSize = fontSize.clamp(14.0, 40.0);

    return ClipRRect(
      borderRadius: OpenfinRadius.medium,
      child: Container(
        constraints: const BoxConstraints(minHeight: _previewMinHeight),
        width: double.infinity,
        padding: const EdgeInsets.all(OpenfinSpacing.medium),
        decoration: BoxDecoration(
          borderRadius: OpenfinRadius.medium,
          border: Border.all(color: colorScheme.outlineVariant),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[_backdropTopColor, _backdropBottomColor],
          ),
        ),
        alignment: Alignment.bottomCenter,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: OpenfinSpacing.small,
            vertical: OpenfinSpacing.extraExtraSmall,
          ),
          decoration: BoxDecoration(
            borderRadius: OpenfinRadius.extraSmall,
            color: showBackground
                ? Colors.black.withValues(alpha: clampedOpacity)
                : Colors.transparent,
          ),
          child: Text(
            sampleText,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: clampedFontSize,
              height: 1.35,
              fontWeight: FontWeight.w500,
              shadows: _subtitleShadows,
            ),
          ),
        ),
      ),
    );
  }
}
