import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reactive bridge provider exposing live feature-flag states relevant to
/// `feature_catalogue`:
/// - `isModuleEnabled` (`module.catalogue`)
/// - `isFiltersEnabled` (`section.catalogue.filters`)
/// - `isTrendingEnabled` (`section.catalogue.trending`)
///
/// Overridden in the app composition root (`OpenfinMobileBootstrap`).
final Provider<
  ({bool isModuleEnabled, bool isFiltersEnabled, bool isTrendingEnabled})
>
catalogueFeatureFlagsProvider =
    Provider<
      ({bool isModuleEnabled, bool isFiltersEnabled, bool isTrendingEnabled})
    >((Ref ref) {
      return (
        isModuleEnabled: true,
        isFiltersEnabled: true,
        isTrendingEnabled: true,
      );
    });
