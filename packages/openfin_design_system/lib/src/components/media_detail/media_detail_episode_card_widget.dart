import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_icon_action_button_widget.dart';
import '../feedback/glass_progress_bar_widget.dart';
import '../feedback/glass_status_badge_widget.dart';
import '../media/media_artwork_surface_widget.dart';
import 'collapsible_synopsis_text_widget.dart';
import 'media_detail_episode_data.dart';

/// Zero-blur translucent Glass episode card rendered inside scrolling Series
/// detail lists.
///
/// Layout:
/// - **Left:** `16:9` episode still thumbnail with optional watched checkmark
///   badge (Jellyfin) and bottom progress bar (partially watched Jellyfin).
/// - **Center:** episode number + title, optional duration, air date /
///   *"Upcoming"* badge, and collapsible 2-line description.
/// - **Right:** optional Watch action button (disabled for unreleased
///   episodes) and optional Watched toggle button (Jellyfin).
///
/// Strictly uses zero `BackdropFilter` layers so long season lists scroll at
/// full frame rate without exhausting Openfin's GPU blur budget.
final class MediaDetailEpisodeCardWidget extends StatelessWidget {
  /// Creates a [MediaDetailEpisodeCardWidget].
  const MediaDetailEpisodeCardWidget({required this.episode, super.key});

  /// Canonical `16:9` episode still aspect ratio.
  static const double _thumbnailAspectRatio = 16 / 9;

  /// Compact thumbnail width (`112dp`) on narrow viewports (`< 460dp`).
  static const double _compactThumbnailWidth = 112.0;

  /// Standard thumbnail width (`144dp`) on regular/expanded panes.
  static const double _standardThumbnailWidth = 144.0;

  /// Narrow pane threshold switching between compact and standard thumbnail.
  static const double _narrowCardBreakpoint = 460.0;

  /// Compact action button hit target (`44dp`) fitting cleanly in card columns.
  static const double _episodeActionButtonSize = 44.0;

  /// Compact icon size inside episode card action buttons (`20dp`).
  static const double _episodeActionIconSize = 20.0;

  /// Diameter of the watched checkmark medallion overlaid on watched stills.
  static const double _watchedBadgeSize = 24.0;

  /// Pure-UI episode descriptor.
  final MediaDetailEpisodeData episode;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;

    final Color cardFillColor = glassTheme.subtleSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color cardBorderColor = glassTheme.subtleSurface.resolveBorderColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color positiveColor = glassTheme.resolveStatusColor(
      tone: GlassStatusTone.positive,
      colorScheme: colorScheme,
    );
    final Color positiveForegroundColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(positiveColor);

    final bool hasResumeProgress =
        !episode.isWatched &&
        episode.progressFraction != null &&
        episode.progressFraction! > 0.0 &&
        episode.progressFraction! < 1.0;

    final bool hasTrailingActions =
        episode.canWatch || episode.onToggleWatchedPressed != null;

    return LayoutBuilder(
      builder: (BuildContext layoutContext, BoxConstraints constraints) {
        final double thumbnailWidth =
            constraints.maxWidth < _narrowCardBreakpoint
            ? _compactThumbnailWidth
            : _standardThumbnailWidth;

        return DecoratedBox(
          decoration: BoxDecoration(
            color: cardFillColor,
            borderRadius: OpenfinRadius.large,
            border: Border.all(color: cardBorderColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(OpenfinSpacing.small),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: thumbnailWidth,
                  child: AspectRatio(
                    aspectRatio: _thumbnailAspectRatio,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        MediaArtworkSurfaceWidget(
                          imageUrl: episode.thumbnailUrl,
                          fallbackIcon: Icons.tv_outlined,
                          borderRadius: OpenfinRadius.small,
                        ),
                        if (episode.isWatched)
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
                                  size: OpenfinSpacing.compactIconSize,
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
                            child: GlassProgressBarWidget(
                              progress: episode.progressFraction!,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: OpenfinSpacing.small),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${episode.episodeNumberLabel} · ${episode.title}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (episode.durationLabel != null ||
                          episode.airDateLabel != null ||
                          episode.upcomingBadgeLabel != null) ...<Widget>[
                        const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                        Wrap(
                          spacing: OpenfinSpacing.extraSmall,
                          runSpacing: OpenfinSpacing.extraExtraSmall,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            if (episode.durationLabel != null)
                              Text(
                                episode.durationLabel!,
                                style: textTheme.labelMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            if (episode.airDateLabel != null)
                              Text(
                                episode.airDateLabel!,
                                style: textTheme.labelMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            if (episode.upcomingBadgeLabel != null)
                              GlassStatusBadgeWidget(
                                label: episode.upcomingBadgeLabel!,
                                tone: GlassStatusTone.info,
                              ),
                          ],
                        ),
                      ],
                      if (episode.overview != null &&
                          episode.overview!.trim().isNotEmpty) ...<Widget>[
                        const SizedBox(height: OpenfinSpacing.extraSmall),
                        CollapsibleSynopsisTextWidget(
                          key: ValueKey<String>(
                            'episode_synopsis_${episode.episodeKey}',
                          ),
                          text: episode.overview!,
                          seeMoreLabel: episode.seeMoreLabel,
                          seeLessLabel: episode.seeLessLabel,
                          collapsedMaxLines: 2,
                          textStyle: textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                if (hasTrailingActions) ...<Widget>[
                  const SizedBox(width: OpenfinSpacing.extraSmall),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (episode.canWatch)
                        GlassIconActionButtonWidget(
                          icon: Icons.play_arrow_rounded,
                          tooltip: episode.watchTooltip ?? episode.title,
                          onPressed: episode.onWatchPressed,
                          size: _episodeActionButtonSize,
                          iconSize: _episodeActionIconSize,
                        ),
                      if (episode.canWatch &&
                          episode.onToggleWatchedPressed != null)
                        const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                      if (episode.onToggleWatchedPressed != null)
                        GlassIconActionButtonWidget(
                          icon: episode.isWatched
                              ? Icons.check_circle_rounded
                              : Icons.check_circle_outline_rounded,
                          tooltip: episode.watchedTooltip ?? episode.title,
                          onPressed: episode.onToggleWatchedPressed,
                          isActive: episode.isWatched,
                          isLoading: episode.isTogglingWatched,
                          tone: episode.isWatched
                              ? GlassStatusTone.positive
                              : GlassStatusTone.neutral,
                          size: _episodeActionButtonSize,
                          iconSize: _episodeActionIconSize,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
