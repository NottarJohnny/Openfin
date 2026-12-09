import 'package:meta/meta.dart';

import '../constants/openfin_route_paths.dart';
import '../models/feature_flags/feature_flag_definition.dart';
import '../models/modules/openfin_module_descriptor.dart';
import '../models/modules/openfin_section_descriptor.dart';

/// Immutable pure-Dart central registry indexing all registered Level-1
/// [OpenfinModuleDescriptor]s, Level-2 [OpenfinSectionDescriptor]s, and their
/// [FeatureFlagDefinition]s.
///
/// App shells construct a [ModuleRegistry] at composition time and query it
/// with the current effective feature flag map to derive:
/// - Active Floating Glass Dock destinations in canonical `displayOrder`,
/// - Active Level-2 UI sections per `UiSlotIds` in ascending `priority`,
/// - Route availability and graceful fallback routes when a module is disabled.
@immutable
final class ModuleRegistry {
  /// Creates a [ModuleRegistry] from [modules].
  ///
  /// Throws an [ArgumentError] if two modules declare the same `id`, or if
  /// duplicate feature flag IDs or duplicate section IDs are detected so
  /// misconfigured plugin registrations fail fast during app composition.
  ModuleRegistry({required Iterable<OpenfinModuleDescriptor> modules})
    : _modules = List<OpenfinModuleDescriptor>.unmodifiable(modules),
      _modulesById = _indexModulesById(modules),
      _featureFlagDefinitions = _collectFeatureFlags(modules),
      _sectionsBySlot = _indexSectionsBySlot(modules);

  final List<OpenfinModuleDescriptor> _modules;
  final Map<String, OpenfinModuleDescriptor> _modulesById;
  final List<FeatureFlagDefinition> _featureFlagDefinitions;
  final Map<String, List<OpenfinSectionDescriptor>> _sectionsBySlot;

  /// All registered Level-1 modules in registration order.
  List<OpenfinModuleDescriptor> get registeredModules => _modules;

  /// All registered feature flag definitions aggregated across all modules.
  List<FeatureFlagDefinition> get registeredFeatureFlags =>
      _featureFlagDefinitions;

  /// Looks up a registered module by its [moduleId], or returns `null`.
  OpenfinModuleDescriptor? findModuleById(String moduleId) {
    return _modulesById[moduleId];
  }

  /// Resolves all enabled Level-1 modules that declare a
  /// `DockDestinationDescriptor`, sorted by ascending `displayOrder` (with
  /// stable tie-breaking on `id`).
  ///
  /// Core-required modules (`isCoreRequired: true`) are always included even if
  /// omitted from [effectiveFlags].
  List<OpenfinModuleDescriptor> resolveActiveDockModules({
    required Map<String, bool> effectiveFlags,
  }) {
    final List<OpenfinModuleDescriptor> activeDockModules =
        _modules
            .where((OpenfinModuleDescriptor module) {
              if (module.dockDestination == null) {
                return false;
              }
              return _isModuleEnabled(
                module: module,
                effectiveFlags: effectiveFlags,
              );
            })
            .toList(growable: false)
          ..sort((
            OpenfinModuleDescriptor firstModule,
            OpenfinModuleDescriptor secondModule,
          ) {
            final int orderComparison = firstModule
                .dockDestination!
                .displayOrder
                .compareTo(secondModule.dockDestination!.displayOrder);
            if (orderComparison != 0) {
              return orderComparison;
            }
            return firstModule.id.compareTo(secondModule.id);
          });

    return List<OpenfinModuleDescriptor>.unmodifiable(activeDockModules);
  }

  /// Resolves all enabled Level-2 sections registered for [slotId], sorted in
  /// ascending `priority` order (with stable tie-breaking on `id`).
  List<OpenfinSectionDescriptor> resolveActiveSectionsForSlot({
    required String slotId,
    required Map<String, bool> effectiveFlags,
  }) {
    final List<OpenfinSectionDescriptor>? slotSections =
        _sectionsBySlot[slotId];
    if (slotSections == null || slotSections.isEmpty) {
      return const <OpenfinSectionDescriptor>[];
    }

    final List<OpenfinSectionDescriptor> activeSections = slotSections
        .where(
          (OpenfinSectionDescriptor section) =>
              effectiveFlags[section.featureFlagId] ?? false,
        )
        .toList(growable: false);

    return List<OpenfinSectionDescriptor>.unmodifiable(activeSections);
  }

  /// Returns `true` when [routeLocation] matches an enabled registered module
  /// (including nested sub-paths such as `/settings/integrations`).
  bool isRouteLocationEnabled({
    required String routeLocation,
    required Map<String, bool> effectiveFlags,
  }) {
    final OpenfinModuleDescriptor? matchedModule = findModuleForRouteLocation(
      routeLocation,
    );
    if (matchedModule == null) {
      return false;
    }
    return _isModuleEnabled(
      module: matchedModule,
      effectiveFlags: effectiveFlags,
    );
  }

  /// Finds the registered module owning [routeLocation], or `null` if no module
  /// matches.
  OpenfinModuleDescriptor? findModuleForRouteLocation(String routeLocation) {
    final String normalizedPath = _normalizeRoutePath(routeLocation);
    for (final OpenfinModuleDescriptor module in _modules) {
      final String modulePath = _normalizeRoutePath(module.routePath);
      if (normalizedPath == modulePath ||
          normalizedPath.startsWith('$modulePath/')) {
        return module;
      }
    }
    return null;
  }

  /// Resolves the canonical fallback route path whenever the user is on a
  /// disabled or unknown route:
  /// 1. First active dock module in canonical `displayOrder`.
  /// 2. Otherwise the first registered `isCoreRequired` module.
  /// 3. Final safety net: [OpenfinRoutePaths.settings].
  String resolveFallbackRoutePath({required Map<String, bool> effectiveFlags}) {
    final List<OpenfinModuleDescriptor> activeDockModules =
        resolveActiveDockModules(effectiveFlags: effectiveFlags);
    if (activeDockModules.isNotEmpty) {
      return activeDockModules.first.routePath;
    }

    for (final OpenfinModuleDescriptor module in _modules) {
      if (module.isCoreRequired) {
        return module.routePath;
      }
    }
    return OpenfinRoutePaths.settings;
  }

  bool _isModuleEnabled({
    required OpenfinModuleDescriptor module,
    required Map<String, bool> effectiveFlags,
  }) {
    if (module.isCoreRequired) {
      return true;
    }
    return effectiveFlags[module.featureFlagId] ?? false;
  }

  static String _normalizeRoutePath(String rawLocation) {
    final String pathOnly = rawLocation.split('?').first.split('#').first;
    if (pathOnly.length > 1 && pathOnly.endsWith('/')) {
      return pathOnly.substring(0, pathOnly.length - 1);
    }
    return pathOnly;
  }

  static Map<String, OpenfinModuleDescriptor> _indexModulesById(
    Iterable<OpenfinModuleDescriptor> modules,
  ) {
    final Map<String, OpenfinModuleDescriptor> indexedModules =
        <String, OpenfinModuleDescriptor>{};
    for (final OpenfinModuleDescriptor module in modules) {
      if (indexedModules.containsKey(module.id)) {
        throw ArgumentError.value(
          module.id,
          'modules',
          'Duplicate OpenfinModuleDescriptor id "${module.id}" registered.',
        );
      }
      indexedModules[module.id] = module;
    }
    return Map<String, OpenfinModuleDescriptor>.unmodifiable(indexedModules);
  }

  static List<FeatureFlagDefinition> _collectFeatureFlags(
    Iterable<OpenfinModuleDescriptor> modules,
  ) {
    final Map<String, FeatureFlagDefinition> flagsById =
        <String, FeatureFlagDefinition>{};
    for (final OpenfinModuleDescriptor module in modules) {
      for (final FeatureFlagDefinition flagDefinition in module.featureFlags) {
        if (flagsById.containsKey(flagDefinition.id)) {
          throw ArgumentError.value(
            flagDefinition.id,
            'modules',
            'Duplicate FeatureFlagDefinition id "${flagDefinition.id}" '
                'registered.',
          );
        }
        flagsById[flagDefinition.id] = flagDefinition;
      }
    }
    return List<FeatureFlagDefinition>.unmodifiable(flagsById.values);
  }

  static Map<String, List<OpenfinSectionDescriptor>> _indexSectionsBySlot(
    Iterable<OpenfinModuleDescriptor> modules,
  ) {
    final Set<String> seenSectionIds = <String>{};
    final Map<String, List<OpenfinSectionDescriptor>> sectionsBySlot =
        <String, List<OpenfinSectionDescriptor>>{};

    for (final OpenfinModuleDescriptor module in modules) {
      for (final OpenfinSectionDescriptor section in module.sections) {
        if (!seenSectionIds.add(section.id)) {
          throw ArgumentError.value(
            section.id,
            'modules',
            'Duplicate OpenfinSectionDescriptor id "${section.id}" registered.',
          );
        }
        sectionsBySlot
            .putIfAbsent(section.slotId, () => <OpenfinSectionDescriptor>[])
            .add(section);
      }
    }

    // Pre-sort every slot's sections by ascending priority (and id for stable
    // determinism) so runtime reads are allocation-minimal and predictable.
    final Map<String, List<OpenfinSectionDescriptor>> sortedImmutableSlots =
        <String, List<OpenfinSectionDescriptor>>{};
    for (final MapEntry<String, List<OpenfinSectionDescriptor>> slotEntry
        in sectionsBySlot.entries) {
      slotEntry.value.sort((
        OpenfinSectionDescriptor firstSection,
        OpenfinSectionDescriptor secondSection,
      ) {
        final int priorityComparison = firstSection.priority.compareTo(
          secondSection.priority,
        );
        if (priorityComparison != 0) {
          return priorityComparison;
        }
        return firstSection.id.compareTo(secondSection.id);
      });
      sortedImmutableSlots[slotEntry.key] =
          List<OpenfinSectionDescriptor>.unmodifiable(slotEntry.value);
    }

    return Map<String, List<OpenfinSectionDescriptor>>.unmodifiable(
      sortedImmutableSlots,
    );
  }
}
