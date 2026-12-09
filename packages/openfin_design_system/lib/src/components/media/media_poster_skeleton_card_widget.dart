import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';
import 'media_poster_card_widget.dart';

/// Reusable `2:3` Glass loading skeleton card matching the exact geometry of
/// [MediaPosterCardWidget] while media items are loading.
///
/// Uses zero `BackdropFilter` layers and adapts cleanly to Reduced Transparency
/// as well as Dark Cinema and Light Pearlescent themes.
final class MediaPosterSkeletonCardWidget extends StatelessWidget {
  /// Creates a [MediaPosterSkeletonCardWidget].
  const MediaPosterSkeletonCardWidget({required this.width, super.key});

  /// Subtle alpha applied to skeleton placeholder bars over the Glass card.
  static const double _placeholderBlockAlpha = 0.16;

  /// Secondary alpha applied to the artwork skeleton block.
  static const double _artworkPlaceholderAlpha = 0.12;

  /// Height of the simulated title placeholder bar (`14dp`).
  static const double _titleBarHeight = 14.0;

  /// Height of the simulated subtitle placeholder bar (`10dp`).
  static const double _subtitleBarHeight = 10.0;

  /// Width fraction of the simulated title bar (`82%`).
  static const double _titleBarWidthFactor = 0.82;

  /// Width fraction of the simulated subtitle bar (`54%`).
  static const double _subtitleBarWidthFactor = 0.54;

  /// Fixed horizontal width of the skeleton card in logical pixels.
  final double width;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color artworkColor = colorScheme.onSurface.withValues(
      alpha: _artworkPlaceholderAlpha,
    );
    final Color barColor = colorScheme.onSurface.withValues(
      alpha: _placeholderBlockAlpha,
    );

    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.subtle,
          enableBlur: false,
          borderRadius: OpenfinRadius.medium,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AspectRatio(
                aspectRatio: MediaPosterCardWidget.posterAspectRatio,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: artworkColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(OpenfinRadius.mediumValue),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(OpenfinSpacing.small),
                child: Column(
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
