import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import 'generated/feature_catalogue_localizations.dart';

/// Resolves a [SeerrMediaAvailabilityStatus] into its localized badge label
/// and semantic [GlassStatusTone].
abstract final class CatalogueAvailabilityBadgeResolver {
  /// Returns `(label, tone)` for [status], or `null` when [status] is
  /// [SeerrMediaAvailabilityStatus.unknown] (no badge should be rendered).
  static ({String label, GlassStatusTone tone})? resolve({
    required SeerrMediaAvailabilityStatus status,
    required FeatureCatalogueLocalizations localizations,
  }) {
    return switch (status) {
      SeerrMediaAvailabilityStatus.unknown => null,
      SeerrMediaAvailabilityStatus.available => (
        label: localizations.catalogueStatusAvailable,
        tone: GlassStatusTone.positive,
      ),
      SeerrMediaAvailabilityStatus.partiallyAvailable => (
        label: localizations.catalogueStatusPartiallyAvailable,
        tone: GlassStatusTone.info,
      ),
      SeerrMediaAvailabilityStatus.requested => (
        label: localizations.catalogueStatusRequested,
        tone: GlassStatusTone.primary,
      ),
      SeerrMediaAvailabilityStatus.pending => (
        label: localizations.catalogueStatusPending,
        tone: GlassStatusTone.warning,
      ),
    };
  }
}
