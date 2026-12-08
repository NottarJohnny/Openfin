import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../l10n/generated/openfin_mobile_localizations.dart';

/// Maps pure-Dart `DockDestinationDescriptor` metadata from `openfin_core`
/// into Flutter `GlassDockDestination` objects with platform icons and
/// localized labels for `FloatingGlassDockWidget`.
abstract final class MobileDockIconResolver {
  /// Resolves a [GlassDockDestination] for an active [module] that declares a
  /// `DockDestinationDescriptor`.
  static GlassDockDestination resolveDestination({
    required OpenfinModuleDescriptor module,
    required OpenfinMobileLocalizations localizations,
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

  /// Resolves a localized module title from its [labelKey].
  static String resolveLabel({
    required String labelKey,
    required OpenfinMobileLocalizations localizations,
  }) {
    return switch (labelKey) {
      'dockDestinationCatalogue' => localizations.dockDestinationCatalogue,
      'dockDestinationMovies' => localizations.dockDestinationMovies,
      'dockDestinationSeries' => localizations.dockDestinationSeries,
      'dockDestinationSettings' => localizations.dockDestinationSettings,
      _ => labelKey,
    };
  }

  /// Resolves a localized module display name from a [moduleId].
  static String resolveModuleName({
    required String moduleId,
    required OpenfinMobileLocalizations localizations,
  }) {
    return switch (moduleId) {
      ModuleIds.catalogue => localizations.dockDestinationCatalogue,
      ModuleIds.movies => localizations.dockDestinationMovies,
      ModuleIds.series => localizations.dockDestinationSeries,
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
      ModuleIds.movies => (
        icon: Icons.movie_outlined,
        selectedIcon: Icons.movie_rounded,
      ),
      ModuleIds.series => (
        icon: Icons.tv_outlined,
        selectedIcon: Icons.tv_rounded,
      ),
      ModuleIds.settings => (
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
      ),
      _ => (icon: Icons.extension_outlined, selectedIcon: Icons.extension),
    };
  }
}
