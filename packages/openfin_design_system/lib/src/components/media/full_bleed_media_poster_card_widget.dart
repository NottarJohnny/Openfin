import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_progress_bar_widget.dart';
import '../feedback/glass_status_badge_widget.dart';
import '../focus/glass_focus_frame_widget.dart';
import '../surfaces/glass_readability_scrim_widget.dart';
import '../surfaces/glass_surface_widget.dart';
import 'media_artwork_surface_widget.dart';

/// Zero-blur `2:3` full-bleed media poster card with top-left rating pill,
/// top-right availability status badge, selected highlight rim, and bottom
/// title + subtitle rendered over a calibrated [GlassReadabilityScrimWidget].
///
/// ### Performance & Accessibility Invariants
/// - Strictly **zero `BackdropFilter`** layers so infinite-scrolling grids
///   maintain 60/120fps frame pacing inside Openfin's `<= 2` blur budget.
/// - Respects Reduced Transparency via `GlassSurfaceWidget` and
///   `GlassReadabilityScrimWidget`.
final class FullBleedMediaPosterCardWidget extends StatelessWidget {
  /// Creates a [FullBleedMediaPosterCardWidget].
  const FullBleedMediaPosterCardWidget({
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.ratingLabel,
    this.statusBadgeLabel,
    this.statusBadgeTone = GlassStatusTone.neutral,
    this.statusBadgeSemanticsLabel,
    this.progressFraction,
    this.progressSemanticsLabel,
    this.fallbackIcon = Icons.movie_outlined,
    this.isSelected = false,
    this.semanticLabel,
    this.onPressed,
    super.key,
  });

  /// Canonical `2:3` cinema poster aspect ratio.
  static const double posterAspectRatio = 2.0 / 3.0;

  /// Translucent dark backing alpha for the top-left rating pill when Reduced
  /// Transparency is inactive.
  static const double _ratingPillAlpha = 0.78;

  /// Subtle alpha attenuation for the secondary subtitle line over the poster
  /// scrim while preserving WCAG AA contrast.
  static const double _subtitleTextAlpha = 0.85;

  /// Primary media title displayed at the bottom of the poster.
  final String title;

  /// Optional secondary metadata (such as release year) displayed below
  /// [title].
  final String? subtitle;

  /// Optional absolute HTTPS poster URL.
  final String? imageUrl;

  /// Optional formatted rating text rendered in the top-left pill (e.g. `8.4`).
  final String? ratingLabel;

  /// Optional availability badge label rendered in the top-right corner.
  final String? statusBadgeLabel;

  /// Semantic tone styling the top-right [statusBadgeLabel] pill.
  final GlassStatusTone statusBadgeTone;

  /// Optional localized screen-reader semantics label overriding the raw
  /// [statusBadgeLabel] text (for example, expanding a compact unplayed count
  /// badge `"12"` to `"12 unplayed episodes"`).
  final String? statusBadgeSemanticsLabel;

  /// Optional playback resume progress fraction (`0.0`–`1.0`).
  ///
  /// Renders a subtle [GlassProgressBarWidget] at the bottom of the poster
  /// strictly when `0.0 < progressFraction < 1.0`. Values at or below `0.0`
  /// or at or above `1.0` are omitted cleanly.
  final double? progressFraction;

  /// Optional localized screen-reader label attached to the resume progress
  /// bar when [progressFraction] is rendered.
  final String? progressSemanticsLabel;

  /// Fallback icon shown when [imageUrl] is missing or fails to load.
  final IconData fallbackIcon;

  /// Highlights the poster rim with `colorScheme.primary` when selected in
  /// Master-Detail view.
  final bool isSelected;

  /// Optional composite screen-reader semantic label.
  final String? semanticLabel;

  /// Callback invoked when the user taps the poster card.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;
    final bool hasRating =
        ratingLabel != null && ratingLabel!.trim().isNotEmpty;
    final bool hasStatusBadge =
        statusBadgeLabel != null && statusBadgeLabel!.trim().isNotEmpty;
    final bool hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;
    final bool hasPartialProgress =
        progressFraction != null &&
        progressFraction! > 0.0 &&
        progressFraction! < 1.0;

    final Color ratingPillBackground = isReducedTransparencyActive
        ? glassTheme.elevatedSurface.resolveFillColor(
            isReducedTransparencyActive: true,
          )
        : glassTheme.scrimBottomColor.withValues(alpha: _ratingPillAlpha);
    final Color scrimTextColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(
          glassTheme.scrimBottomColor,
        );

    return Semantics(
      button: onPressed != null,
      selected: isSelected,
      label: semanticLabel ?? title,
      child: AspectRatio(
        aspectRatio: posterAspectRatio,
        child: GlassFocusFrameWidget(
          enableScale: true,
          child: GlassSurfaceWidget(
            level: GlassSurfaceLevel.subtle,
            enableBlur: false,
            borderRadius: OpenfinRadius.medium,
            isSelected: isSelected,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: OpenfinRadius.medium,
                onTap: onPressed,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    MediaArtworkSurfaceWidget(
                      imageUrl: imageUrl,
                      fallbackIcon: fallbackIcon,
                      borderRadius: OpenfinRadius.medium,
                    ),
                    if (hasRating || hasStatusBadge)
                      Positioned(
                        top: OpenfinSpacing.extraSmall,
                        left: OpenfinSpacing.extraSmall,
                        right: OpenfinSpacing.extraSmall,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (hasRating)
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: ratingPillBackground,
                                  borderRadius: OpenfinRadius.pill,
                                  border: Border.all(
                                    color: glassTheme.subtleSurface
                                        .resolveBorderColor(
                                          isReducedTransparencyActive:
                                              isReducedTransparencyActive,
                                        ),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: OpenfinSpacing.extraSmall,
                                    vertical: OpenfinSpacing.extraExtraSmall,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Icon(
                                        Icons.star_rounded,
                                        size: OpenfinSpacing.compactIconSize,
                                        color: glassTheme.warningColor,
                                      ),
                                      const SizedBox(
                                        width: OpenfinSpacing.extraExtraSmall,
                                      ),
                                      Text(
                                        ratingLabel!,
                                        style: textTheme.labelMedium?.copyWith(
                                          color: isReducedTransparencyActive
                                              ? colorScheme.onSurface
                                              : scrimTextColor,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            const Spacer(),
                            if (hasStatusBadge)
                              Flexible(
                                child:
                                    statusBadgeSemanticsLabel != null &&
                                        statusBadgeSemanticsLabel!
                                            .trim()
                                            .isNotEmpty
                                    ? Semantics(
                                        label: statusBadgeSemanticsLabel,
                                        excludeSemantics: true,
                                        child: GlassStatusBadgeWidget(
                                          label: statusBadgeLabel!,
                                          tone: statusBadgeTone,
                                        ),
                                      )
                                    : GlassStatusBadgeWidget(
                                        label: statusBadgeLabel!,
                                        tone: statusBadgeTone,
                                      ),
                              ),
                          ],
                        ),
                      ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: GlassReadabilityScrimWidget(
                        fadeTopToTransparent: true,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(OpenfinRadius.mediumValue),
                        ),
                        padding: const EdgeInsets.fromLTRB(
                          OpenfinSpacing.small,
                          OpenfinSpacing.extraExtraLarge + OpenfinSpacing.small,
                          OpenfinSpacing.small,
                          OpenfinSpacing.small,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall?.copyWith(
                                color: scrimTextColor,
                              ),
                            ),
                            if (hasSubtitle) ...<Widget>[
                              const SizedBox(
                                height: OpenfinSpacing.extraExtraSmall,
                              ),
                              Text(
                                subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: scrimTextColor.withValues(
                                    alpha: _subtitleTextAlpha,
                                  ),
                                ),
                              ),
                            ],
                            if (hasPartialProgress) ...<Widget>[
                              const SizedBox(height: OpenfinSpacing.extraSmall),
                              GlassProgressBarWidget(
                                progress: progressFraction!,
                                semanticsLabel: progressSemanticsLabel,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
