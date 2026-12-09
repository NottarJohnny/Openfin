import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';

/// Reusable `16:9` Glass loading skeleton card matching the exact geometry of
/// `MediaSpotlightBackdropCardWidget` while media items are loading.
///
/// Uses zero `BackdropFilter` layers and respects Reduced Transparency and
/// Dark/Light themes.
final class MediaSpotlightSkeletonCardWidget extends StatelessWidget {
  /// Creates a [MediaSpotlightSkeletonCardWidget].
  const MediaSpotlightSkeletonCardWidget({
    required this.width,
    required this.height,
    super.key,
  });

  /// Subtle alpha applied to skeleton placeholder bars over the Glass surface.
  static const double _placeholderBlockAlpha = 0.16;

  /// Height of the simulated badge placeholder pill (`22dp`).
  static const double _badgeBarHeight = 22.0;

  /// Width of the simulated badge placeholder pill (`76dp`).
  static const double _badgeBarWidth = 76.0;

  /// Height of the simulated title placeholder bar (`18dp`).
  static const double _titleBarHeight = 18.0;

  /// Height of the simulated subtitle placeholder bar (`12dp`).
  static const double _subtitleBarHeight = 12.0;

  /// Width fraction of the simulated title bar (`64%`).
  static const double _titleBarWidthFactor = 0.64;

  /// Width fraction of the simulated subtitle bar (`42%`).
  static const double _subtitleBarWidthFactor = 0.42;

  /// Fixed horizontal width of the spotlight skeleton card in logical pixels.
  final double width;

  /// Fixed vertical height of the spotlight skeleton card in logical pixels.
  final double height;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color barColor = colorScheme.onSurface.withValues(
      alpha: _placeholderBlockAlpha,
    );

    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.subtle,
          enableBlur: false,
          padding: const EdgeInsets.all(OpenfinSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Align(
                alignment: Alignment.topRight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: OpenfinRadius.extraSmall,
                  ),
                  child: const SizedBox(
                    width: _badgeBarWidth,
                    height: _badgeBarHeight,
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  FractionallySizedBox(
                    widthFactor: _titleBarWidthFactor,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: OpenfinRadius.extraSmall,
                      ),
                      child: const SizedBox(height: _titleBarHeight),
                    ),
                  ),
                  const SizedBox(height: OpenfinSpacing.extraSmall),
                  FractionallySizedBox(
                    widthFactor: _subtitleBarWidthFactor,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: OpenfinRadius.extraSmall,
                      ),
                      child: const SizedBox(height: _subtitleBarHeight),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
