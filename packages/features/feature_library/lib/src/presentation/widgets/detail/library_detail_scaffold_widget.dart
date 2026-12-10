import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_library_localizations.dart';

/// Shared base Glass detail scaffold rendered inside `UiSlotIds.libraryDetail`
/// for both Movies and TV Series.
///
/// Centralizes the common poster thumbnail, title, header metadata badges,
/// genre chips, overview, dock bottom inset, and a composable
/// [typeSpecificSection] slot where [LibraryMovieDetailSectionWidget] or
/// [LibrarySeriesDetailSectionWidget] injects media-type-specific content.
final class LibraryDetailScaffoldWidget extends StatelessWidget {
  /// Creates a [LibraryDetailScaffoldWidget].
  const LibraryDetailScaffoldWidget({
    required this.itemId,
    required this.title,
    required this.posterUrl,
    required this.headerBadges,
    required this.genres,
    required this.overview,
    required this.typeSpecificSection,
    this.fallbackPosterIcon = Icons.movie_outlined,
    super.key,
  });

  /// Fixed width of the preview poster thumbnail (`116dp`).
  static const double _previewPosterWidth = 116.0;

  /// Unique Jellyfin item identifier used to key the scroll view cleanly.
  final String itemId;

  /// Title of the selected Movie or Series.
  final String title;

  /// Optional HTTPS poster image URL.
  final String? posterUrl;

  /// Fallback icon shown when [posterUrl] is absent or fails to load.
  final IconData fallbackPosterIcon;

  /// Ordered metadata badges displayed beneath the title (year/range, runtime
  /// or broadcast status, community rating, watch status).
  final List<Widget> headerBadges;

  /// Genre labels displayed as compact Glass badges.
  final List<String> genres;

  /// Optional overview/synopsis from Jellyfin.
  final String? overview;

  /// Media-type-specific section widget rendered below the shared metadata
  /// block.
  final Widget typeSpecificSection;

  @override
  Widget build(BuildContext context) {
    final FeatureLibraryLocalizations l10n = FeatureLibraryLocalizations.of(
      context,
    );
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final double dockInset = context.openfinDockBottomInset;

    final String overviewText =
        (overview != null && overview!.trim().isNotEmpty)
        ? overview!.trim()
        : l10n.libraryDetailNoOverview;

    return SingleChildScrollView(
      key: ValueKey<String>('library_detail_scaffold_$itemId'),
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
                    imageUrl: posterUrl,
                    fallbackIcon: fallbackPosterIcon,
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
                      title,
                      style: textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    if (headerBadges.isNotEmpty) ...<Widget>[
                      const SizedBox(height: OpenfinSpacing.extraSmall),
                      Wrap(
                        spacing: OpenfinSpacing.extraSmall,
                        runSpacing: OpenfinSpacing.extraSmall,
                        children: headerBadges,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (genres.isNotEmpty) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            Wrap(
              spacing: OpenfinSpacing.extraSmall,
              runSpacing: OpenfinSpacing.extraSmall,
              children: <Widget>[
                for (final String genreName in genres)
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
          typeSpecificSection,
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
