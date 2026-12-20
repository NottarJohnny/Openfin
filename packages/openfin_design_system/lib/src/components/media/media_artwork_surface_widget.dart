import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_spacing.dart';
import 'image_decode_dimension_bucket_resolver.dart';

/// Reusable, zero-blur artwork surface rendering either a remote [imageUrl] or
/// a calibrated themed Liquid Glass gradient placeholder with [fallbackIcon].
///
/// Gracefully handles offline/unconfigured states and failed network image
/// loads without throwing or leaving blank surfaces, while respecting
/// `isReducedTransparencyActive` and Dark/Light themes.
final class MediaArtworkSurfaceWidget extends StatelessWidget {
  /// Creates a [MediaArtworkSurfaceWidget].
  const MediaArtworkSurfaceWidget({
    this.imageUrl,
    this.fallbackAccentColor,
    this.fallbackIcon = Icons.movie_outlined,
    this.borderRadius,
    super.key,
  });

  /// Subtle top-left accent blend ratio over the surface base color for the
  /// offline gradient placeholder.
  static const double _topGradientAccentBlend = 0.42;

  /// Deeper bottom-right accent blend ratio creating visual depth behind
  /// posters and backdrops.
  static const double _bottomGradientAccentBlend = 0.16;

  /// Soft circular medallion alpha framing the fallback icon.
  static const double _medallionAlpha = 0.22;

  /// Size of the centered fallback icon inside the placeholder surface.
  static const double _fallbackIconSize = 32.0;

  /// Optional remote artwork URL.
  final String? imageUrl;

  /// Optional accent color tinting the placeholder gradient.
  final Color? fallbackAccentColor;

  /// Icon displayed inside the placeholder artwork when [imageUrl] is absent
  /// or fails to load.
  final IconData fallbackIcon;

  /// Optional corner rounding clipping the artwork surface.
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;

    final Color effectiveAccentColor =
        fallbackAccentColor ?? colorScheme.primary;
    final Color baseSurfaceColor = glassTheme.subtleSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color topStopColor = Color.lerp(
      baseSurfaceColor,
      effectiveAccentColor,
      _topGradientAccentBlend,
    )!;
    final Color bottomStopColor = Color.lerp(
      glassTheme.canvasColor,
      effectiveAccentColor,
      _bottomGradientAccentBlend,
    )!;

    final Widget placeholderSurface = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[topStopColor, bottomStopColor],
        ),
      ),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: effectiveAccentColor.withValues(alpha: _medallionAlpha),
          ),
          child: Padding(
            padding: const EdgeInsets.all(OpenfinSpacing.small),
            child: Icon(
              fallbackIcon,
              size: _fallbackIconSize,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );

    final String? normalizedUrl = imageUrl?.trim();
    final Widget artworkContent =
        (normalizedUrl != null && normalizedUrl.isNotEmpty)
        ? LayoutBuilder(
            builder: (BuildContext layoutContext, BoxConstraints constraints) {
              // WHY: Bucketed `cacheWidth` caps decoded bitmap RAM and
              // improves `ImageCache` hit rate across slightly varying
              // card widths, while `gaplessPlayback` avoids blank flashes
              // during URL updates.
              final int? decodeWidth =
                  ImageDecodeDimensionBucketResolver.resolve(
                    logicalWidth: constraints.maxWidth,
                    devicePixelRatio: MediaQuery.devicePixelRatioOf(
                      layoutContext,
                    ),
                  );
              return Image.network(
                normalizedUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                cacheWidth: decodeWidth,
                gaplessPlayback: true,
                loadingBuilder:
                    (
                      BuildContext imageContext,
                      Widget child,
                      ImageChunkEvent? loadingProgress,
                    ) {
                      if (loadingProgress == null) {
                        return child;
                      }
                      return placeholderSurface;
                    },
                errorBuilder:
                    (
                      BuildContext imageContext,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      return placeholderSurface;
                    },
              );
            },
          )
        : placeholderSurface;

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: SizedBox.expand(child: artworkContent),
      );
    }

    return SizedBox.expand(child: artworkContent);
  }
}
