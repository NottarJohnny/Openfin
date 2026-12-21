import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reactive bridge provider exposing the effective live feature-flag states
/// controlling `feature_library` (`module.library`, `section.library.filters`,
/// `capability.player.enabled`, `capability.detail.trailers`,
/// `detail.feature.background_trailer_autoplay`, and
/// `capability.detail.credits`).
///
/// Overridden in the app composition root (`OpenfinMobileBootstrap`) to watch
/// `featureFlagsProvider` so live toggles in Settings immediately update the
/// Library UI, bypass filters when disabled, hide playback, trailer, or
/// credits sections when capabilities are disabled, and dismiss open filter
/// dialogs without horizontal feature imports.
final Provider<
  ({
    bool isModuleEnabled,
    bool isFiltersEnabled,
    bool isPlayerEnabled,
    bool isDetailTrailersEnabled,
    bool isBackgroundTrailerAutoplayEnabled,
    bool isDetailCreditsEnabled,
  })
>
libraryFeatureFlagsProvider =
    Provider<
      ({
        bool isModuleEnabled,
        bool isFiltersEnabled,
        bool isPlayerEnabled,
        bool isDetailTrailersEnabled,
        bool isBackgroundTrailerAutoplayEnabled,
        bool isDetailCreditsEnabled,
      })
    >(
      (Ref ref) => (
        isModuleEnabled: true,
        isFiltersEnabled: true,
        isPlayerEnabled: true,
        isDetailTrailersEnabled: true,
        isBackgroundTrailerAutoplayEnabled: true,
        isDetailCreditsEnabled: true,
      ),
    );
