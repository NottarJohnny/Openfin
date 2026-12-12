import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reactive bridge provider exposing the effective live feature-flag states
/// controlling `feature_library` (`module.library`,
/// `section.library.filters`, and `capability.player.enabled`).
///
/// Overridden in the app composition root (`OpenfinMobileBootstrap`) to watch
/// `featureFlagsProvider` so live toggles in Settings immediately update the
/// Library UI, bypass filters when disabled, hide playback actions when the
/// player capability is disabled, and dismiss open filter dialogs without
/// horizontal feature imports.
final Provider<
  ({bool isModuleEnabled, bool isFiltersEnabled, bool isPlayerEnabled})
>
libraryFeatureFlagsProvider =
    Provider<
      ({bool isModuleEnabled, bool isFiltersEnabled, bool isPlayerEnabled})
    >(
      (Ref ref) => (
        isModuleEnabled: true,
        isFiltersEnabled: true,
        isPlayerEnabled: true,
      ),
    );
