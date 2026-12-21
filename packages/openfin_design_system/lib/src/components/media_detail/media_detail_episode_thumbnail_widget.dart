import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_progress_bar_widget.dart';
import '../focus/glass_focus_frame_widget.dart';
import '../media/media_artwork_surface_widget.dart';

/// Zero-blur `16:9` episode still thumbnail rendered inside
/// `MediaDetailEpisodeCardWidget`.
///
/// Supports three non-overlapping visual overlays:
/// 1. **Centered Play/Resume circular overlay** (playable Jellyfin episodes
///    only; omitted on unreleased episodes, Seerr, and when playback is
///    disabled).
/// 2. **Top-right watched checkmark medallion** (watched Jellyfin episodes).
/// 3. **Bottom resume progress bar** (partially watched Jellyfin episodes).
///
/// Strictly uses zero `BackdropFilter` layers so scrolling episode lists stay
/// within Openfin's GPU blur budget.
final class MediaDetailEpisodeThumbnailWidget extends StatelessWidget {
  /// Creates a [MediaDetailEpisodeThumbnailWidget].
  const MediaDetailEpisodeThumbnailWidget({
    required this.width,
    this.thumbnailUrl,
    this.isWatched = false,
    this.progressFraction,
    this.showPlayOverlay = false,
    this.playTooltip,
    this.onPlayPressed,
    super.key,
  });

  /// Canonical `16:9` episode still aspect ratio.
  static const double _thumbnailAspectRatio = 16 / 9;

  /// Diameter of the watched checkmark medallion (`22dp`) positioned in the
  /// top-right corner so it never collides with the centered Play overlay.
  static const double _watchedBadgeSize = 22.0;

  /// Optical icon size (`14dp`) inside the watched checkmark medallion.
  static const double _watchedBadgeIconSize = 14.0;

  /// Diameter of the centered circular Play/Resume overlay (`36dp`).
  static const double _playOverlayDiameter = 36.0;

  /// Optical icon size (`22dp`) inside the centered Play/Resume overlay.
  static const double _playOverlayIconSize = 22.0;

  /// Translucent dark scrim alpha behind the centered Play/Resume medallion
  /// ensuring contrast over bright and dark episode stills alike.
  static const double _playOverlayBackgroundAlpha = 0.62;

  /// Subtle luminous white border alpha around the centered Play/Resume
  /// medallion.
  static const double _playOverlayBorderAlpha = 0.42;

  /// Subtle full-thumbnail dark scrim alpha applied when interactive playback
  /// is available so the centered Play medallion reads crisply.
  static const double _interactiveScrimAlpha = 0.22;

  /// Target width in logical pixels (`112dp` compact / `144dp` standard).
  final double width;

  /// Optional `16:9` episode still image URL.
  final String? thumbnailUrl;

  /// Whether this episode is marked watched.
  final bool isWatched;

  /// Optional normalized resume progress (`0.0 < value < 1.0`).
  final double? progressFraction;

  /// Whether the centered Play/Resume overlay and tap-to-play interaction
  /// should be rendered.
  final bool showPlayOverlay;

  /// Localized tooltip and accessibility label for the Play/Resume overlay.
  final String? playTooltip;

  /// Callback invoked when the user taps the playable thumbnail.
  final VoidCallback? onPlayPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;

    final Color positiveColor = glassTheme.resolveStatusColor(
      tone: GlassStatusTone.positive,
      colorScheme: colorScheme,
    );
    final Color positiveForegroundColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(positiveColor);

    final bool hasResumeProgress =
        !isWatched &&
        progressFraction != null &&
        progressFraction! > 0.0 &&
        progressFraction! < 1.0;

    final bool isPlayable = showPlayOverlay && onPlayPressed != null;

    final Widget thumbnailStack = Stack(
      fit: StackFit.expand,
      children: <Widget>[
        MediaArtworkSurfaceWidget(
          imageUrl: thumbnailUrl,
          fallbackIcon: Icons.tv_outlined,
          borderRadius: OpenfinRadius.small,
        ),
        if (isPlayable) ...<Widget>[
          ClipRRect(
            borderRadius: OpenfinRadius.small,
            child: ColoredBox(
              color: Colors.black.withValues(alpha: _interactiveScrimAlpha),
            ),
          ),
          Center(
            child: DecoratedBox(
              key: const ValueKey<String>('episode_thumbnail_play_overlay'),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(
                  alpha: _playOverlayBackgroundAlpha,
                ),
                border: Border.all(
                  color: Colors.white.withValues(
                    alpha: _playOverlayBorderAlpha,
                  ),
                ),
              ),
              child: const SizedBox(
                width: _playOverlayDiameter,
                height: _playOverlayDiameter,
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: _playOverlayIconSize,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
        if (isWatched)
          Positioned(
            top: OpenfinSpacing.extraExtraSmall,
            right: OpenfinSpacing.extraExtraSmall,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: positiveColor,
              ),
              child: SizedBox(
                width: _watchedBadgeSize,
                height: _watchedBadgeSize,
                child: Icon(
                  Icons.check_rounded,
                  size: _watchedBadgeIconSize,
                  color: positiveForegroundColor,
                ),
              ),
            ),
          ),
        if (hasResumeProgress)
          Positioned(
            left: OpenfinSpacing.extraExtraSmall,
            right: OpenfinSpacing.extraExtraSmall,
            bottom: OpenfinSpacing.extraExtraSmall,
            child: GlassProgressBarWidget(progress: progressFraction!),
          ),
      ],
    );

    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: _thumbnailAspectRatio,
        child: isPlayable
            ? Tooltip(
                message: playTooltip ?? '',
                child: Semantics(
                  button: true,
                  label: playTooltip,
                  child: GlassFocusFrameWidget(
                    borderRadius: OpenfinRadius.small,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        thumbnailStack,
                        Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            onTap: onPlayPressed,
                            borderRadius: OpenfinRadius.small,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : thumbnailStack,
      ),
    );
  }
}
