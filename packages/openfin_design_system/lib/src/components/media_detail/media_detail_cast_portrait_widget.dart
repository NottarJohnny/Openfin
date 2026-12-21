import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_radius.dart';
import '../media/image_decode_dimension_bucket_resolver.dart';
import 'person_initials_extractor.dart';

/// Reusable zero-blur `2:3` cast portrait frame rendering a top-centered
/// network headshot with a lightweight Glass-tinted initials or person
/// silhouette fallback.
///
/// Strictly uses zero `BackdropFilter` layers, respects Reduced Transparency
/// mode, and never throws when [profileImageUrl] is absent, offline, or
/// returns HTTP 404.
final class MediaDetailCastPortraitWidget extends StatelessWidget {
  /// Creates a [MediaDetailCastPortraitWidget].
  const MediaDetailCastPortraitWidget({
    required this.name,
    this.profileImageUrl,
    this.borderRadius = OpenfinRadius.small,
    super.key,
  });

  /// Canonical `2:3` vertical headshot aspect ratio matching TMDB and Jellyfin
  /// person portraits.
  static const double _portraitAspectRatio = 2 / 3;

  /// Diameter of the centered initials / silhouette medallion (`48dp`).
  static const double _medallionSize = 48.0;

  /// Optical icon size (`26dp`) for the fallback person silhouette icon.
  static const double _silhouetteIconSize = 26.0;

  /// Subtle translucent tint alpha applied to the fallback medallion when
  /// standard Glass transparency is active.
  static const double _medallionTintAlpha = 0.20;

  /// Subtle top gradient accent blend ratio behind the portrait placeholder.
  static const double _topGradientAccentBlend = 0.28;

  /// Actor's full display name used to derive fallback initials.
  final String name;

  /// Optional remote portrait URL (`w185` / proxy / Jellyfin person image).
  final String? profileImageUrl;

  /// Corner radius clipping the portrait frame.
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;

    final Color surfaceColor = glassTheme.subtleSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color topStopColor = isReducedTransparencyActive
        ? surfaceColor
        : Color.lerp(
            surfaceColor,
            colorScheme.primary,
            _topGradientAccentBlend,
          )!;
    final Color bottomStopColor = isReducedTransparencyActive
        ? colorScheme.surfaceContainerHigh
        : glassTheme.canvasColor;

    final Color medallionColor = isReducedTransparencyActive
        ? colorScheme.surfaceContainerHighest
        : colorScheme.primary.withValues(alpha: _medallionTintAlpha);

    final String? initials = PersonInitialsExtractor.extractInitials(name);

    final Widget fallbackSurface = DecoratedBox(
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
            color: medallionColor,
            border: Border.all(
              color: glassTheme.subtleSurface.resolveBorderColor(
                isReducedTransparencyActive: isReducedTransparencyActive,
              ),
            ),
          ),
          child: SizedBox(
            width: _medallionSize,
            height: _medallionSize,
            child: Center(
              child: initials != null
                  ? Text(
                      initials,
                      maxLines: 1,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    )
                  : Icon(
                      Icons.person_outline_rounded,
                      size: _silhouetteIconSize,
                      color: colorScheme.onSurfaceVariant,
                    ),
            ),
          ),
        ),
      ),
    );

    final String? normalizedUrl = profileImageUrl?.trim();
    final Widget portraitContent =
        (normalizedUrl != null && normalizedUrl.isNotEmpty)
        ? LayoutBuilder(
            builder: (BuildContext layoutContext, BoxConstraints constraints) {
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
                alignment: Alignment.topCenter,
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
                      return fallbackSurface;
                    },
                errorBuilder:
                    (
                      BuildContext imageContext,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      return fallbackSurface;
                    },
              );
            },
          )
        : fallbackSurface;

    return AspectRatio(
      aspectRatio: _portraitAspectRatio,
      child: borderRadius == BorderRadius.zero
          ? portraitContent
          : ClipRRect(borderRadius: borderRadius, child: portraitContent),
    );
  }
}
