import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_shimmer_box_widget.dart';
import '../surfaces/glass_surface_widget.dart';
import 'full_bleed_media_poster_card_widget.dart';

/// Zero-blur `2:3` Glass shimmer skeleton card matching the exact geometry of
/// [FullBleedMediaPosterCardWidget] while catalogue items are loading.
///
/// Automatically stops animating when `context.isReducedMotionActive` is `true`
/// and adapts to Reduced Transparency via [GlassShimmerBoxWidget].
final class FullBleedMediaPosterSkeletonCardWidget extends StatelessWidget {
  /// Creates a [FullBleedMediaPosterSkeletonCardWidget].
  const FullBleedMediaPosterSkeletonCardWidget({super.key});

  /// Height of the simulated bottom title shimmer bar (`14dp`).
  static const double _titleBarHeight = 14.0;

  /// Height of the simulated bottom subtitle shimmer bar (`10dp`).
  static const double _subtitleBarHeight = 10.0;

  /// Width fraction of the simulated title bar (`78%`).
  static const double _titleBarWidthFactor = 0.78;

  /// Width fraction of the simulated subtitle bar (`42%`).
  static const double _subtitleBarWidthFactor = 0.42;

  /// Width of the simulated top-left rating badge (`44dp`).
  static const double _badgeWidth = 44.0;

  /// Height of the simulated top-left rating badge (`20dp`).
  static const double _badgeHeight = 20.0;

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: FullBleedMediaPosterCardWidget.posterAspectRatio,
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.subtle,
          enableBlur: false,
          borderRadius: OpenfinRadius.medium,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              GlassShimmerBoxWidget(borderRadius: OpenfinRadius.medium),
              Positioned(
                top: OpenfinSpacing.extraSmall,
                left: OpenfinSpacing.extraSmall,
                child: GlassShimmerBoxWidget(
                  width: _badgeWidth,
                  height: _badgeHeight,
                  borderRadius: OpenfinRadius.extraSmall,
                ),
              ),
              Positioned(
                left: OpenfinSpacing.small,
                right: OpenfinSpacing.small,
                bottom: OpenfinSpacing.small,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    FractionallySizedBox(
                      widthFactor: _titleBarWidthFactor,
                      child: GlassShimmerBoxWidget(
                        height: _titleBarHeight,
                        borderRadius: OpenfinRadius.extraSmall,
                      ),
                    ),
                    SizedBox(height: OpenfinSpacing.extraSmall),
                    FractionallySizedBox(
                      widthFactor: _subtitleBarWidthFactor,
                      child: GlassShimmerBoxWidget(
                        height: _subtitleBarHeight,
                        borderRadius: OpenfinRadius.extraSmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
