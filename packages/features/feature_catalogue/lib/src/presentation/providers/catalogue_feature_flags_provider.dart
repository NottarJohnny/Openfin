import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/catalogue_feature_flags_state.dart';

/// Reactive bridge provider exposing all live feature-flag states relevant to
/// `feature_catalogue` (module, filters, all 8 `For You` discovery rails, and
/// Jellyfin detail cross-link).
///
/// Overridden in the app composition root (`OpenfinMobileBootstrap`).
final Provider<CatalogueFeatureFlagsState> catalogueFeatureFlagsProvider =
    Provider<CatalogueFeatureFlagsState>((Ref ref) {
      return CatalogueFeatureFlagsState.allEnabled;
    });
