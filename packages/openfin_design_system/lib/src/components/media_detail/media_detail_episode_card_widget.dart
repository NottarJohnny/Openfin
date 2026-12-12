import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_anchored_popover_controller.dart';
import '../controls/glass_anchored_popover_trigger_widget.dart';
import '../controls/glass_icon_action_button_widget.dart';
import '../feedback/glass_status_badge_widget.dart';
import 'collapsible_synopsis_text_widget.dart';
import 'media_detail_episode_data.dart';
import 'media_detail_episode_thumbnail_widget.dart';
import 'media_detail_version_selector_widget.dart';

/// Zero-blur translucent Glass episode card rendered inside scrolling Series
/// detail lists (shared by Jellyfin Library and Seerr Catalogue).
///
/// Layout:
/// - **Top row:**
///   - **Left:** `16:9` [MediaDetailEpisodeThumbnailWidget] with centered
///     Play/Resume overlay on playable Jellyfin episodes, top-right watched
///     checkmark badge, and bottom resume progress bar.
///   - **Center:** episode number + title, optional duration, air date, and
///     *"Upcoming"* badge.
///   - **Right:** single trailing `⋮` overflow button when `menuActions` is
///     non-empty (omitted cleanly on Seerr).
/// - **Bottom row:** full-width [CollapsibleSynopsisTextWidget] spanning
///   underneath the thumbnail and metadata with 2-line clamping.
///
/// Long-pressing anywhere on the card opens the anchored Liquid Glass popover
/// menu when `menuActions` is non-empty (and is ignored when empty, such as on
/// Seerr). Strictly uses zero `BackdropFilter` layers while closed so long
/// season lists scroll smoothly within Openfin's GPU blur budget.
final class MediaDetailEpisodeCardWidget extends StatefulWidget {
  /// Creates a [MediaDetailEpisodeCardWidget].
  const MediaDetailEpisodeCardWidget({required this.episode, super.key});

  /// Pure-UI episode descriptor.
  final MediaDetailEpisodeData episode;

  @override
  State<MediaDetailEpisodeCardWidget> createState() =>
      _MediaDetailEpisodeCardWidgetState();
}

final class _MediaDetailEpisodeCardWidgetState
    extends State<MediaDetailEpisodeCardWidget> {
  /// Compact thumbnail width (`112dp`) on narrow viewports (`< 460dp`).
  static const double _compactThumbnailWidth = 112.0;

  /// Standard thumbnail width (`144dp`) on regular/expanded panes.
  static const double _standardThumbnailWidth = 144.0;

  /// Narrow pane threshold switching between compact and standard thumbnail.
  static const double _narrowCardBreakpoint = 460.0;

  /// Compact action button hit target (`44dp`) meeting touch accessibility.
  static const double _episodeActionButtonSize = 44.0;

  /// Compact icon size inside the trailing `⋮` overflow button (`20dp`).
  static const double _episodeActionIconSize = 20.0;

  final GlassAnchoredPopoverController _popoverController =
      GlassAnchoredPopoverController();

  @override
  void dispose() {
    _popoverController.dispose();
    super.dispose();
  }

  void _handleCardLongPress() {
    if (widget.episode.menuActions.isEmpty || widget.episode.isActionLoading) {
      return;
    }
    _popoverController.open();
  }

  @override
  Widget build(BuildContext context) {
    final MediaDetailEpisodeData episode = widget.episode;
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

    final bool hasMenuActions = episode.menuActions.isNotEmpty;
    final bool hasOverview =
        episode.overview != null && episode.overview!.trim().isNotEmpty;

    return LayoutBuilder(
      builder: (BuildContext layoutContext, BoxConstraints constraints) {
        final double thumbnailWidth =
            constraints.maxWidth < _narrowCardBreakpoint
            ? _compactThumbnailWidth
            : _standardThumbnailWidth;

        final Widget cardSurface = DecoratedBox(
          decoration: BoxDecoration(
            color: cardFillColor,
            borderRadius: OpenfinRadius.large,
            border: Border.all(color: cardBorderColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(OpenfinSpacing.small),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    MediaDetailEpisodeThumbnailWidget(
                      width: thumbnailWidth,
                      thumbnailUrl: episode.thumbnailUrl,
                      isWatched: episode.isWatched,
                      progressFraction: episode.progressFraction,
                      showPlayOverlay: episode.canWatch,
                      playTooltip: episode.watchTooltip,
                      onPlayPressed: episode.onWatchPressed,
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
                            const SizedBox(
                              height: OpenfinSpacing.extraExtraSmall,
                            ),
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
                          if (episode.versionSelector != null) ...<Widget>[
                            const SizedBox(height: OpenfinSpacing.extraSmall),
                            MediaDetailVersionSelectorWidget(
                              selector: episode.versionSelector!,
                              isCompact: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (hasMenuActions) ...<Widget>[
                      const SizedBox(width: OpenfinSpacing.extraExtraSmall),
                      GlassAnchoredPopoverTriggerWidget(
                        controller: _popoverController,
                        items: episode.menuActions,
                        triggerBuilder:
                            (
                              BuildContext triggerContext,
                              VoidCallback togglePopover,
                              bool isOpen,
                            ) {
                              return GlassIconActionButtonWidget(
                                key: ValueKey<String>(
                                  'episode_more_options_${episode.episodeKey}',
                                ),
                                icon: Icons.more_vert_rounded,
                                tooltip:
                                    episode.moreActionsTooltip ?? episode.title,
                                isActive: isOpen,
                                isLoading: episode.isActionLoading,
                                onPressed: episode.isActionLoading
                                    ? null
                                    : togglePopover,
                                size: _episodeActionButtonSize,
                                iconSize: _episodeActionIconSize,
                              );
                            },
                      ),
                    ],
                  ],
                ),
                if (hasOverview) ...<Widget>[
                  const SizedBox(height: OpenfinSpacing.small),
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
        );

        if (!hasMenuActions) {
          return cardSurface;
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: _handleCardLongPress,
          child: cardSurface,
        );
      },
    );
  }
}
