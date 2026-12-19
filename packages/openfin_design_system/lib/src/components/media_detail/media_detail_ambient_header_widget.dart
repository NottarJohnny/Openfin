import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_motion.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../media/media_artwork_surface_widget.dart';
import '../surfaces/glass_readability_scrim_widget.dart';
import 'media_detail_ambient_header_data.dart';
import 'media_detail_mute_toggle_widget.dart';

/// Reusable `16:9` cinematic media detail header rendering the static backdrop
/// image with an [AnimatedOpacity] crossfade into an optional ambient looping
/// video surface, a calibrated readability gradient scrim, and a compact
/// circular Glass Mute/Unmute toggle.
///
/// ### GPU Blur Budget & Clipping Invariants
/// - Strictly adds **0 `BackdropFilter` layers** over the live video surface:
///   [GlassReadabilityScrimWidget] is a GPU-cheap [LinearGradient] and
///   [MediaDetailMuteToggleWidget] renders with `enableBlur: false`.
/// - Clips both static backdrop and live video textures tightly to
///   [borderRadius] (`OpenfinRadius.large` by default) so video edges never
///   bleed outside Detail panes in landscape Master-Detail layouts.
final class MediaDetailAmbientHeaderWidget extends StatelessWidget {
  /// Creates a [MediaDetailAmbientHeaderWidget].
  const MediaDetailAmbientHeaderWidget({
    this.backdropUrl,
    this.fallbackIcon = Icons.movie_outlined,
    this.ambientHeaderData,
    this.overlayChild,
    this.borderRadius = OpenfinRadius.large,
    super.key,
  });

  /// Canonical `16:9` widescreen aspect ratio for detail hero headers.
  static const double widescreenAspectRatio = 16 / 9;

  /// Minimum height when [overlayChild] is overlaid over the ambient trailer so
  /// the backdrop/video always has cinematic presence on narrow viewports.
  static const double _minOverlayHeroHeight = 240.0;

  /// Maximum baseline height when [overlayChild] is overlaid on wide tablet
  /// split panes (grows further automatically if [overlayChild] requires more
  /// height, preventing vertical overflow).
  static const double _maxOverlayHeroBaseHeight = 360.0;

  /// Top clearance above [overlayChild] keeping the upper video canvas and the
  /// top-right circular Mute/Unmute toggle completely unobstructed.
  static const double _overlayTopBreathingRoom = 56.0;

  /// Optional static `16:9` backdrop image URL displayed immediately before
  /// ambient video playback settles (and permanently when autoplay is off or
  /// fails).
  final String? backdropUrl;

  /// Fallback icon shown by [MediaArtworkSurfaceWidget] when [backdropUrl] is
  /// absent or fails to load.
  final IconData fallbackIcon;

  /// Optional live ambient trailer surface and mute control state.
  final MediaDetailAmbientHeaderData? ambientHeaderData;

  /// Optional foreground header widget (for example
  /// `MediaDetailPosterHeaderWidget` with poster, title, tagline, and primary
  /// metadata tags) overlaid at the bottom of the ambient backdrop/trailer over
  /// the readability scrim.
  final Widget? overlayChild;

  /// Corner rounding clipping the backdrop, video surface, and readability
  /// scrim.
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final MediaDetailAmbientHeaderData? data = ambientHeaderData;
    final bool isReducedMotionActive = context.isReducedMotionActive;
    final bool isVideoVisible =
        data != null &&
        data.isVideoVisible &&
        data.ambientVideoWidget != null &&
        !isReducedMotionActive;
    final Duration crossfadeDuration = isReducedMotionActive
        ? Duration.zero
        : OpenfinMotion.standard;

    if (overlayChild != null) {
      return RepaintBoundary(
        child: ClipRRect(
          borderRadius: borderRadius,
          child: LayoutBuilder(
            builder: (BuildContext layoutContext, BoxConstraints constraints) {
              final double computed16by9Height =
                  constraints.hasBoundedWidth && constraints.maxWidth > 0
                  ? constraints.maxWidth / widescreenAspectRatio
                  : _minOverlayHeroHeight;
              final double heroMinHeight = computed16by9Height.clamp(
                _minOverlayHeroHeight,
                _maxOverlayHeroBaseHeight,
              );

              return Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: MediaArtworkSurfaceWidget(
                      imageUrl: backdropUrl,
                      fallbackIcon: fallbackIcon,
                    ),
                  ),
                  if (data?.ambientVideoWidget != null)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: isVideoVisible ? 1.0 : 0.0,
                          duration: crossfadeDuration,
                          curve: OpenfinMotion.standardCurve,
                          child: data!.ambientVideoWidget!,
                        ),
                      ),
                    ),
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: GlassReadabilityScrimWidget(
                        child: SizedBox.expand(),
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: heroMinHeight),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        OpenfinSpacing.medium,
                        _overlayTopBreathingRoom,
                        OpenfinSpacing.medium,
                        OpenfinSpacing.medium,
                      ),
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: overlayChild!,
                      ),
                    ),
                  ),
                  if (data != null && data.showMuteToggle && isVideoVisible)
                    Positioned(
                      top: OpenfinSpacing.small,
                      right: OpenfinSpacing.small,
                      child: MediaDetailMuteToggleWidget(
                        key: const ValueKey<String>(
                          'media_detail_ambient_mute_toggle',
                        ),
                        isMuted: data.isMuted,
                        muteTooltip: data.muteTooltip,
                        unmuteTooltip: data.unmuteTooltip,
                        onPressed: data.onToggleMute,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      );
    }

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: borderRadius,
        child: AspectRatio(
          aspectRatio: widescreenAspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              MediaArtworkSurfaceWidget(
                imageUrl: backdropUrl,
                fallbackIcon: fallbackIcon,
              ),
              if (data?.ambientVideoWidget != null)
                IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: isVideoVisible ? 1.0 : 0.0,
                    duration: crossfadeDuration,
                    curve: OpenfinMotion.standardCurve,
                    child: data!.ambientVideoWidget!,
                  ),
                ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: GlassReadabilityScrimWidget(
                    fadeTopToTransparent: true,
                    child: SizedBox.expand(),
                  ),
                ),
              ),
              if (data != null && data.showMuteToggle && isVideoVisible)
                Positioned(
                  right: OpenfinSpacing.small,
                  bottom: OpenfinSpacing.small,
                  child: MediaDetailMuteToggleWidget(
                    key: const ValueKey<String>(
                      'media_detail_ambient_mute_toggle',
                    ),
                    isMuted: data.isMuted,
                    muteTooltip: data.muteTooltip,
                    unmuteTooltip: data.unmuteTooltip,
                    onPressed: data.onToggleMute,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
