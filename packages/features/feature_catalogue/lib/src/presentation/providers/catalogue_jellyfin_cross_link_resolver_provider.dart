import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Function signature for cross-module Jellyfin lookup by external TMDB/IMDb
/// identifiers, bridged by the app shell composition root without coupling
/// `feature_catalogue` to `feature_library` or `openfin_connector_jellyfin`.
typedef CatalogueJellyfinCrossLinkResolver =
    Future<ObjectResult<JellyfinCrossLinkMatch?>> Function({
      required SeerrMediaType mediaType,
      required int tmdbId,
      String? imdbId,
    });

/// Overridable Riverpod provider supplying the optional Jellyfin cross-link
/// lookup callback.
///
/// Returns `null` when Jellyfin is unconfigured or when
/// `FeatureFlagIds.sectionDetailJellyfinCrossLink` is disabled, ensuring zero
/// Jellyfin network calls occur.
final Provider<CatalogueJellyfinCrossLinkResolver?>
catalogueJellyfinCrossLinkResolverProvider =
    Provider<CatalogueJellyfinCrossLinkResolver?>((Ref ref) {
      return null;
    });
