import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_series_localizations.dart';
import '../../../l10n/series_year_range_formatter.dart';

/// Temporary Jellyfin TV series Detail preview rendered inside the official
/// `UiSlotIds.seriesDetail` slot until Issue #13 delivers the full Series
/// Detail view with seasons, episodes, cast, and playback actions.
final class SeriesTemporaryDetailPreviewWidget extends StatelessWidget {
  /// Creates a [SeriesTemporaryDetailPreviewWidget].
  const SeriesTemporaryDetailPreviewWidget({required this.series, super.key});

  /// Fixed width of the preview poster thumbnail (`116dp`).
  static const double _previewPosterWidth = 116.0;

  /// Selected Jellyfin TV series to preview.
  final JellyfinSeriesItem series;

  @override
  Widget build(BuildContext context) {
    final FeatureSeriesLocalizations l10n = FeatureSeriesLocalizations.of(
      context,
    );
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final double dockInset = context.openfinDockBottomInset;

    final String? yearRangeLabel = SeriesYearRangeFormatter.format(
      premiereYear: series.premiereYear,
      endYear: series.endYear,
      status: series.status,
      localizations: l10n,
    );
    final String? seriesStatusLabel = switch (series.status) {
      JellyfinSeriesStatus.continuing => l10n.seriesDetailStatusContinuing,
      JellyfinSeriesStatus.ended => l10n.seriesDetailStatusEnded,
      JellyfinSeriesStatus.unknown => null,
    };
    final bool hasRating =
        series.communityRating != null && series.communityRating! > 0;
    final String ratingLabel = hasRating
        ? series.communityRating!.toStringAsFixed(1)
        : l10n.seriesDetailUnrated;
    final String overviewText =
        (series.overview != null && series.overview!.trim().isNotEmpty)
        ? series.overview!.trim()
        : l10n.seriesDetailNoOverview;

    return SingleChildScrollView(
      key: ValueKey<String>('series_detail_preview_${series.id}'),
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.large,
        OpenfinSpacing.small,
        OpenfinSpacing.large,
        dockInset,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: _previewPosterWidth,
                child: AspectRatio(
                  aspectRatio: FullBleedMediaPosterCardWidget.posterAspectRatio,
                  child: MediaArtworkSurfaceWidget(
                    imageUrl: series.posterUrl,
                    fallbackIcon: Icons.tv_outlined,
                    borderRadius: OpenfinRadius.medium,
                  ),
                ),
              ),
              const SizedBox(width: OpenfinSpacing.medium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      series.title,
                      style: textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: OpenfinSpacing.extraSmall),
                    Wrap(
                      spacing: OpenfinSpacing.extraSmall,
                      runSpacing: OpenfinSpacing.extraSmall,
                      children: <Widget>[
                        if (yearRangeLabel != null)
                          GlassStatusBadgeWidget(label: yearRangeLabel),
                        if (seriesStatusLabel != null)
                          GlassStatusBadgeWidget(
                            label: seriesStatusLabel,
                            tone:
                                series.status == JellyfinSeriesStatus.continuing
                                ? GlassStatusTone.info
                                : GlassStatusTone.neutral,
                          ),
                        GlassStatusBadgeWidget(
                          label: ratingLabel,
                          icon: Icons.star_rounded,
                          tone: hasRating
                              ? GlassStatusTone.warning
                              : GlassStatusTone.neutral,
                        ),
                        if (series.isPlayed)
                          GlassStatusBadgeWidget(
                            label: l10n.seriesDetailStatusWatched,
                            icon: Icons.check_circle_outline_rounded,
                            tone: GlassStatusTone.positive,
                          )
                        else if (series.hasUnplayedEpisodes)
                          GlassStatusBadgeWidget(
                            label: l10n.seriesDetailUnplayedEpisodesSummary(
                              series.unplayedEpisodeCount,
                            ),
                            icon: Icons.playlist_play_rounded,
                            tone: GlassStatusTone.info,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (series.genres.isNotEmpty) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            Wrap(
              spacing: OpenfinSpacing.extraSmall,
              runSpacing: OpenfinSpacing.extraSmall,
              children: <Widget>[
                for (final String genreName in series.genres)
                  GlassStatusBadgeWidget(label: genreName),
              ],
            ),
          ],
          const SizedBox(height: OpenfinSpacing.large),
          Text(
            overviewText,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassNoticeBannerWidget(
            title: series.title,
            icon: Icons.auto_awesome_outlined,
            message: l10n.seriesDetailPreviewNotice,
          ),
          const SizedBox(height: OpenfinSpacing.extraSmall),
          Divider(
            color: glassTheme.subtleSurface.resolveBorderColor(
              isReducedTransparencyActive: context.isReducedTransparencyActive,
            ),
          ),
        ],
      ),
    );
  }
}
