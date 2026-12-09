import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/catalogue_availability_badge_resolver.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Temporary Detail preview rendered inside the official
/// `UiSlotIds.catalogueDetail` container until Issue #13 injects the full
/// Movie/Series detail and Seerr request experience.
final class CatalogueTemporaryDetailPreviewWidget extends StatelessWidget {
  /// Creates a [CatalogueTemporaryDetailPreviewWidget].
  const CatalogueTemporaryDetailPreviewWidget({required this.item, super.key});

  /// Fixed width of the preview poster thumbnail (`116dp`).
  static const double _previewPosterWidth = 116.0;

  /// Selected Seerr catalogue item to preview.
  final SeerrCatalogueItem item;

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final double dockInset = context.openfinDockBottomInset;

    final ({String label, GlassStatusTone tone})? availabilityBadge =
        CatalogueAvailabilityBadgeResolver.resolve(
          status: item.availabilityStatus,
          localizations: l10n,
        );
    final String mediaTypeLabel = item.mediaType == SeerrMediaType.tv
        ? l10n.catalogueDetailMediaTypeSeries
        : l10n.catalogueDetailMediaTypeMovie;
    final String ratingLabel =
        (item.voteAverage != null && item.voteAverage! > 0)
        ? item.voteAverage!.toStringAsFixed(1)
        : l10n.catalogueDetailUnrated;
    final String overviewText =
        (item.overview != null && item.overview!.trim().isNotEmpty)
        ? item.overview!.trim()
        : l10n.catalogueDetailNoOverview;

    return SingleChildScrollView(
      key: ValueKey<String>('catalogue_detail_preview_${item.compositeKey}'),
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
                    imageUrl: item.posterUrl,
                    fallbackIcon: item.mediaType == SeerrMediaType.tv
                        ? Icons.tv_outlined
                        : Icons.movie_outlined,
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
                      item.title,
                      style: textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: OpenfinSpacing.extraSmall),
                    Wrap(
                      spacing: OpenfinSpacing.extraSmall,
                      runSpacing: OpenfinSpacing.extraSmall,
                      children: <Widget>[
                        GlassStatusBadgeWidget(label: mediaTypeLabel),
                        if (item.releaseYear != null)
                          GlassStatusBadgeWidget(label: '${item.releaseYear}'),
                        GlassStatusBadgeWidget(
                          label: ratingLabel,
                          icon: Icons.star_rounded,
                          tone:
                              (item.voteAverage != null &&
                                  item.voteAverage! > 0)
                              ? GlassStatusTone.warning
                              : GlassStatusTone.neutral,
                        ),
                        if (availabilityBadge != null)
                          GlassStatusBadgeWidget(
                            label: availabilityBadge.label,
                            tone: availabilityBadge.tone,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: OpenfinSpacing.large),
          Text(
            overviewText,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassNoticeBannerWidget(
            title: item.title,
            icon: Icons.auto_awesome_outlined,
            message: l10n.catalogueDetailPreviewNotice,
          ),
          const SizedBox(height: OpenfinSpacing.extraSmall),
          // Retain reference to glassTheme so subtle divider tint matches tokens.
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
