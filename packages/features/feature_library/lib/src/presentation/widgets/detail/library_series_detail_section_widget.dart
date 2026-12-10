import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_library_localizations.dart';
import '../../../l10n/library_series_year_range_formatter.dart';
import 'library_detail_scaffold_widget.dart';

/// Series-specific detail view composed on top of [LibraryDetailScaffoldWidget]
/// for `UiSlotIds.libraryDetail`.
///
/// Supplies series-specific header badges (premiere/end year range,
/// Continuing/Ended broadcast status, community rating, watched or unwatched
/// episodes summary) and the temporary Series preview notice until Issue #13
/// delivers seasons and episodes.
final class LibrarySeriesDetailSectionWidget extends StatelessWidget {
  /// Creates a [LibrarySeriesDetailSectionWidget].
  const LibrarySeriesDetailSectionWidget({required this.series, super.key});

  /// Selected Jellyfin TV series being inspected.
  final JellyfinSeriesItem series;

  @override
  Widget build(BuildContext context) {
    final FeatureLibraryLocalizations l10n = FeatureLibraryLocalizations.of(
      context,
    );
    final String? yearRangeLabel = LibrarySeriesYearRangeFormatter.format(
      premiereYear: series.premiereYear,
      endYear: series.endYear,
      status: series.status,
      localizations: l10n,
    );
    final String? seriesStatusLabel = switch (series.status) {
      JellyfinSeriesStatus.continuing =>
        l10n.libraryDetailSeriesStatusContinuing,
      JellyfinSeriesStatus.ended => l10n.libraryDetailSeriesStatusEnded,
      JellyfinSeriesStatus.unknown => null,
    };
    final bool hasRating =
        series.communityRating != null && series.communityRating! > 0;
    final String ratingLabel = hasRating
        ? series.communityRating!.toStringAsFixed(1)
        : l10n.libraryDetailUnrated;

    final List<Widget> headerBadges = <Widget>[
      if (yearRangeLabel != null) GlassStatusBadgeWidget(label: yearRangeLabel),
      if (seriesStatusLabel != null)
        GlassStatusBadgeWidget(
          label: seriesStatusLabel,
          tone: series.status == JellyfinSeriesStatus.continuing
              ? GlassStatusTone.info
              : GlassStatusTone.neutral,
        ),
      GlassStatusBadgeWidget(
        label: ratingLabel,
        icon: Icons.star_rounded,
        tone: hasRating ? GlassStatusTone.warning : GlassStatusTone.neutral,
      ),
      if (series.isPlayed)
        GlassStatusBadgeWidget(
          label: l10n.libraryDetailStatusWatched,
          icon: Icons.check_circle_outline_rounded,
          tone: GlassStatusTone.positive,
        )
      else if (series.hasUnplayedEpisodes)
        GlassStatusBadgeWidget(
          label: l10n.libraryDetailSeriesUnplayedSummary(
            series.unplayedEpisodeCount,
          ),
          icon: Icons.playlist_play_rounded,
          tone: GlassStatusTone.info,
        ),
    ];

    return LibraryDetailScaffoldWidget(
      itemId: series.id,
      title: series.title,
      posterUrl: series.posterUrl,
      fallbackPosterIcon: Icons.tv_outlined,
      headerBadges: headerBadges,
      genres: series.genres,
      overview: series.overview,
      typeSpecificSection: Column(
        key: ValueKey<String>('library_series_detail_section_${series.id}'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlassNoticeBannerWidget(
            title: l10n.libraryDetailSeriesPreviewTitle,
            icon: Icons.tv_outlined,
            message: l10n.libraryDetailSeriesPreviewNotice,
          ),
        ],
      ),
    );
  }
}
