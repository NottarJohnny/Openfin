import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mutable Riverpod notifier used by `feature_library` detail widget tests to
/// toggle `libraryFeatureFlagsProvider` flags (including
/// `capability.detail.credits`) live at runtime.
final class TestLibraryDetailFlagsNotifier
    extends
        Notifier<
          ({
            bool isModuleEnabled,
            bool isFiltersEnabled,
            bool isPlayerEnabled,
            bool isDetailTrailersEnabled,
            bool isBackgroundTrailerAutoplayEnabled,
            bool isDetailCreditsEnabled,
          })
        > {
  /// Creates a [TestLibraryDetailFlagsNotifier].
  TestLibraryDetailFlagsNotifier({
    this.initialPlayerEnabled = true,
    this.initialDetailCreditsEnabled = true,
  });

  /// Initial enabled state for `capability.player.enabled`.
  final bool initialPlayerEnabled;

  /// Initial enabled state for `capability.detail.credits`.
  final bool initialDetailCreditsEnabled;

  @override
  ({
    bool isModuleEnabled,
    bool isFiltersEnabled,
    bool isPlayerEnabled,
    bool isDetailTrailersEnabled,
    bool isBackgroundTrailerAutoplayEnabled,
    bool isDetailCreditsEnabled,
  })
  build() {
    return (
      isModuleEnabled: true,
      isFiltersEnabled: true,
      isPlayerEnabled: initialPlayerEnabled,
      isDetailTrailersEnabled: true,
      isBackgroundTrailerAutoplayEnabled: true,
      isDetailCreditsEnabled: initialDetailCreditsEnabled,
    );
  }

  /// Toggles `capability.detail.credits` live without mutating other flags.
  void setDetailCreditsEnabled(bool isEnabled) {
    state = (
      isModuleEnabled: state.isModuleEnabled,
      isFiltersEnabled: state.isFiltersEnabled,
      isPlayerEnabled: state.isPlayerEnabled,
      isDetailTrailersEnabled: state.isDetailTrailersEnabled,
      isBackgroundTrailerAutoplayEnabled:
          state.isBackgroundTrailerAutoplayEnabled,
      isDetailCreditsEnabled: isEnabled,
    );
  }
}
