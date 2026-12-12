import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Pure presentation mapper converting [SeerrCatalogueItem] domain entities
/// into pure-UI [MediaCarouselItemData] payloads consumed by injectable
/// `ComponentSlotIds.mediaCarousel` variants (`ClassicPosterRailCarouselWidget`
/// and `SpotlightBackdropCarouselWidget`).
abstract final class CatalogueMediaCarouselItemMapper {
  /// Maps [items] into an unmodifiable list of [MediaCarouselItemData] with
  /// localized subtitles, `2:3` poster URLs, `16:9` backdrop URLs, and live
  /// Seerr availability status badges.
  static List<MediaCarouselItemData> mapList({
    required List<SeerrCatalogueItem> items,
    required FeatureCatalogueLocalizations localizations,
  }) {
    return List<MediaCarouselItemData>.unmodifiable(<MediaCarouselItemData>[
      for (final SeerrCatalogueItem item in items)
        mapItem(item: item, localizations: localizations),
    ]);
  }

  /// Maps a single [SeerrCatalogueItem] into a [MediaCarouselItemData].
  static MediaCarouselItemData mapItem({
    required SeerrCatalogueItem item,
    required FeatureCatalogueLocalizations localizations,
  }) {
    final bool isSeries = item.mediaType == SeerrMediaType.tv;
    final String mediaTypeLabel = isSeries
        ? localizations.catalogueDetailMediaTypeSeries
        : localizations.catalogueDetailMediaTypeMovie;
    final String subtitle = item.releaseYear != null
        ? '${item.releaseYear} • $mediaTypeLabel'
        : mediaTypeLabel;

    final ({String? label, GlassStatusTone tone}) badge = _mapStatusBadge(
      status: item.availabilityStatus,
      localizations: localizations,
    );
    final String? ratingLabel =
        item.voteAverage != null && item.voteAverage! > 0
        ? item.voteAverage!.toStringAsFixed(1)
        : null;

    return MediaCarouselItemData(
      id: item.compositeKey,
      title: item.title,
      subtitle: subtitle,
      ratingLabel: ratingLabel,
      badgeLabel: badge.label,
      badgeTone: badge.tone,
      imageUrl: item.posterUrl,
      backdropImageUrl: item.backdropUrl,
      fallbackIcon: isSeries ? Icons.tv_outlined : Icons.movie_outlined,
    );
  }

  static ({String? label, GlassStatusTone tone}) _mapStatusBadge({
    required SeerrMediaAvailabilityStatus status,
    required FeatureCatalogueLocalizations localizations,
  }) {
    return switch (status) {
      SeerrMediaAvailabilityStatus.available => (
        label: localizations.catalogueStatusAvailable,
        tone: GlassStatusTone.positive,
      ),
      SeerrMediaAvailabilityStatus.partiallyAvailable => (
        label: localizations.catalogueStatusPartiallyAvailable,
        tone: GlassStatusTone.info,
      ),
      SeerrMediaAvailabilityStatus.requested => (
        label: localizations.catalogueStatusProcessing,
        tone: GlassStatusTone.info,
      ),
      SeerrMediaAvailabilityStatus.pending => (
        label: localizations.catalogueStatusPending,
        tone: GlassStatusTone.warning,
      ),
      SeerrMediaAvailabilityStatus.unknown => (
        label: null,
        tone: GlassStatusTone.neutral,
      ),
    };
  }
}
