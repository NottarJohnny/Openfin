import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../showcase/showcase_episode_item.dart';

/// Interactive, zero-blur Glass episode list rendered inside the `Series`
/// showcase Detail pane.
final class ShowcaseEpisodeListWidget extends StatelessWidget {
  /// Creates a [ShowcaseEpisodeListWidget].
  const ShowcaseEpisodeListWidget({
    required this.episodes,
    required this.onEpisodePressed,
    super.key,
  });

  /// Ordered curated episodes for the selected showcase series.
  final List<ShowcaseEpisodeItem> episodes;

  /// Callback invoked when the user taps an episode row.
  final ValueChanged<ShowcaseEpisodeItem> onEpisodePressed;

  @override
  Widget build(BuildContext context) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GlassSectionHeaderWidget(title: localizations.showcaseEpisodesHeader),
        const SizedBox(height: OpenfinSpacing.small),
        for (final ShowcaseEpisodeItem episode in episodes) ...<Widget>[
          GlassCardWidget(
            onTap: () => onEpisodePressed(episode),
            semanticsLabel: '${episode.episodeCode} ${episode.title}',
            padding: const EdgeInsets.all(OpenfinSpacing.small),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    GlassStatusBadgeWidget(
                      label: episode.episodeCode,
                      tone: GlassStatusTone.secondary,
                    ),
                    const SizedBox(width: OpenfinSpacing.extraSmall),
                    Expanded(
                      child: Text(
                        episode.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: OpenfinSpacing.extraSmall),
                    Text(
                      episode.durationLabel,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: OpenfinSpacing.extraExtraSmall),
                    Icon(
                      Icons.play_arrow_rounded,
                      size: OpenfinSpacing.standardIconSize,
                      color: colorScheme.primary,
                    ),
                  ],
                ),
                if (episode.watchProgress > 0.0) ...<Widget>[
                  const SizedBox(height: OpenfinSpacing.extraSmall),
                  GlassProgressBarWidget(
                    progress: episode.watchProgress,
                    semanticsLabel: localizations.showcaseWatchProgressLabel(
                      (episode.watchProgress * 100).round(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: OpenfinSpacing.extraSmall),
        ],
      ],
    );
  }
}
