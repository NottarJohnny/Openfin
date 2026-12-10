import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mutable Riverpod notifier allowing widget tests to toggle Catalogue feature
/// flags (such as `section.detail.jellyfin_cross_link`) live at runtime.
final class TestCatalogueFlagsNotifier
    extends
        Notifier<
          ({
            bool isModuleEnabled,
            bool isFiltersEnabled,
            bool isTrendingEnabled,
            bool isJellyfinCrossLinkEnabled,
          })
        > {
  @override
  ({
    bool isModuleEnabled,
    bool isFiltersEnabled,
    bool isTrendingEnabled,
    bool isJellyfinCrossLinkEnabled,
  })
  build() {
    return (
      isModuleEnabled: true,
      isFiltersEnabled: true,
      isTrendingEnabled: true,
      isJellyfinCrossLinkEnabled: true,
    );
  }

  /// Toggles `section.detail.jellyfin_cross_link` live.
  void setJellyfinCrossLinkEnabled(bool isEnabled) {
    state = (
      isModuleEnabled: state.isModuleEnabled,
      isFiltersEnabled: state.isFiltersEnabled,
      isTrendingEnabled: state.isTrendingEnabled,
      isJellyfinCrossLinkEnabled: isEnabled,
    );
  }
}
