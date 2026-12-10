import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mutable Riverpod notifier used by `feature_library` tests to simulate live
/// `module.library` and `section.library.filters` feature-flag toggles.
final class TestLibraryFlagsNotifier
    extends Notifier<({bool isModuleEnabled, bool isFiltersEnabled})> {
  /// Creates a [TestLibraryFlagsNotifier].
  TestLibraryFlagsNotifier({
    this.initialModuleEnabled = true,
    this.initialFiltersEnabled = true,
  });

  /// Initial enabled state for `module.library`.
  final bool initialModuleEnabled;

  /// Initial enabled state for `section.library.filters`.
  final bool initialFiltersEnabled;

  @override
  ({bool isModuleEnabled, bool isFiltersEnabled}) build() {
    return (
      isModuleEnabled: initialModuleEnabled,
      isFiltersEnabled: initialFiltersEnabled,
    );
  }

  /// Toggles `module.library` live.
  void setModuleEnabled(bool value) {
    state = (isModuleEnabled: value, isFiltersEnabled: state.isFiltersEnabled);
  }

  /// Toggles `section.library.filters` live.
  void setFiltersEnabled(bool value) {
    state = (isModuleEnabled: state.isModuleEnabled, isFiltersEnabled: value);
  }
}
