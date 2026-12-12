import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Function signature for fetching recent Jellyfin watch-history / favorite
/// recommendation seeds, bridged at the app composition root without coupling
/// `feature_catalogue` to `feature_library` or `openfin_connector_jellyfin`.
typedef CatalogueJellyfinSeedResolver =
    Future<CollectionResult<JellyfinRecommendationSeed>> Function({int limit});

/// Overridable Riverpod provider supplying the optional Jellyfin recommendation
/// seed resolver.
///
/// Returns `null` when Jellyfin is unconfigured so `CatalogueForYouRailNotifier`
/// seamlessly falls back to Seerr request seeds with zero Jellyfin network
/// calls.
final Provider<CatalogueJellyfinSeedResolver?>
catalogueJellyfinSeedResolverProvider =
    Provider<CatalogueJellyfinSeedResolver?>((Ref ref) {
      return null;
    });
