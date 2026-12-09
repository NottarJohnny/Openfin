import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reactive bridge provider exposing the effective live feature-flag states
/// controlling `feature_movies` (`module.movies` and `section.movies.filters`).
///
/// Overridden in the app composition root (`OpenfinMobileBootstrap`) to watch
/// `featureFlagsProvider` so live toggles in Settings immediately update the
/// Movies UI and dismiss open filter dialogs without horizontal feature
/// imports.
final Provider<({bool isModuleEnabled, bool isFiltersEnabled})>
moviesFeatureFlagsProvider =
    Provider<({bool isModuleEnabled, bool isFiltersEnabled})>(
      (Ref ref) => (isModuleEnabled: true, isFiltersEnabled: true),
    );
