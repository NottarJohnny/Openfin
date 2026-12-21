import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../l10n/generated/openfin_tv_localizations.dart';

/// Maps pure-Dart `OpenfinModuleDescriptor` metadata from `openfin_core` into
/// localized `GlassDockDestination` entries rendered by
/// `GlassNavigationRailWidget` in `apps/openfin_tv`.
abstract final class TvNavigationDestinationResolver {
  /// Resolves a [GlassDockDestination] for an active [module] declaring a
  /// `DockDestinationDescriptor`.
  static GlassDockDestination resolveDestination({
    required OpenfinModuleDescriptor module,
    required OpenfinTvLocalizations localizations,
  }) {
    final DockDestinationDescriptor destination = module.dockDestination!;
    final ({IconData icon, IconData selectedIcon}) iconPair = _resolveIconPair(
      destination.iconKey,
    );
    final String label = resolveLabel(
      labelKey: destination.labelKey,
      localizations: localizations,
    );

    return GlassDockDestination(
      id: module.id,
      icon: iconPair.icon,
      selectedIcon: iconPair.selectedIcon,
      label: label,
      semanticsLabel: localizations.dockDestinationSemantics(label),
    );
  }

  /// Resolves a localized rail destination label from its [labelKey].
  static String resolveLabel({
    required String labelKey,
    required OpenfinTvLocalizations localizations,
  }) {
    return switch (labelKey) {
      'dockDestinationCatalogue' => localizations.dockDestinationCatalogue,
      'dockDestinationLibrary' => localizations.dockDestinationLibrary,
      'dockDestinationSettings' => localizations.dockDestinationSettings,
      _ => labelKey,
    };
  }

  /// Resolves a localized module display name from its [moduleId].
  static String resolveModuleName({
    required String moduleId,
    required OpenfinTvLocalizations localizations,
  }) {
    return switch (moduleId) {
      ModuleIds.catalogue => localizations.dockDestinationCatalogue,
      ModuleIds.library => localizations.dockDestinationLibrary,
      ModuleIds.player => localizations.modulePlayerName,
      ModuleIds.settings => localizations.dockDestinationSettings,
      _ => moduleId,
    };
  }

  static ({IconData icon, IconData selectedIcon}) _resolveIconPair(
    String iconKey,
  ) {
    return switch (iconKey) {
      ModuleIds.catalogue => (
        icon: Icons.explore_outlined,
        selectedIcon: Icons.explore_rounded,
      ),
      ModuleIds.library => (
        icon: Icons.video_library_outlined,
        selectedIcon: Icons.video_library_rounded,
      ),
      ModuleIds.settings => (
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
      ),
      _ => (icon: Icons.extension_outlined, selectedIcon: Icons.extension),
    };
  }
}
