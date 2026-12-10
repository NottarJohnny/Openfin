import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reactive bridge provider exposing the effective live feature-flag states
/// controlling `feature_library` (`module.library` and
/// `section.library.filters`).
///
/// Overridden in the app composition root (`OpenfinMobileBootstrap`) to watch
/// `featureFlagsProvider` so live toggles in Settings immediately update the
/// Library UI, bypass filters when disabled, and dismiss open filter dialogs
/// without horizontal feature imports.
final Provider<({bool isModuleEnabled, bool isFiltersEnabled})>
libraryFeatureFlagsProvider =
    Provider<({bool isModuleEnabled, bool isFiltersEnabled})>(
      (Ref ref) => (isModuleEnabled: true, isFiltersEnabled: true),
    );
