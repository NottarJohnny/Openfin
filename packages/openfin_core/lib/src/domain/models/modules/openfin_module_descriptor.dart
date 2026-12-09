import 'package:meta/meta.dart';

import '../feature_flags/feature_flag_definition.dart';
import 'dock_destination_descriptor.dart';
import 'integration_type.dart';
import 'openfin_section_descriptor.dart';

/// Pure-Dart, serializable metadata descriptor for a Level-1 Openfin page
/// module registered inside `ModuleRegistry`.
///
/// Captures identity, semantic version, route path, core-required protection,
/// required integrations, optional Floating Glass Dock metadata, contributed
/// feature flag definitions, and Level-2 UI sections.
@immutable
final class OpenfinModuleDescriptor {
  /// Creates an [OpenfinModuleDescriptor].
  OpenfinModuleDescriptor({
    required this.id,
    required this.version,
    required this.featureFlagId,
    required this.routePath,
    this.isCoreRequired = false,
    Iterable<IntegrationType> requiredIntegrations = const <IntegrationType>[],
    this.dockDestination,
    Iterable<FeatureFlagDefinition> featureFlags =
        const <FeatureFlagDefinition>[],
    Iterable<OpenfinSectionDescriptor> sections =
        const <OpenfinSectionDescriptor>[],
  }) : requiredIntegrations = Set<IntegrationType>.unmodifiable(
         requiredIntegrations,
       ),
       featureFlags = List<FeatureFlagDefinition>.unmodifiable(featureFlags),
       sections = List<OpenfinSectionDescriptor>.unmodifiable(sections);

  /// Unique module identifier (see `ModuleIds`).
  final String id;

  /// Semantic version string of the module (for example, `0.1.0`).
  final String version;

  /// Feature flag identifier controlling whether this module is enabled.
  final String featureFlagId;

  /// Canonical top-level GoRouter path served by this module.
  final String routePath;

  /// Whether this module is core-required and cannot be disabled (`true` only
  /// for `settings`).
  final bool isCoreRequired;

  /// Unmodifiable set of external server integrations required by this module.
  final Set<IntegrationType> requiredIntegrations;

  /// Optional Floating Glass Dock destination metadata (`null` for headless or
  /// non-dock modules).
  final DockDestinationDescriptor? dockDestination;

  /// Unmodifiable list of feature flag definitions declared by this module
  /// (including its own Level-1 flag and any Level-2 section flags).
  final List<FeatureFlagDefinition> featureFlags;

  /// Unmodifiable list of Level-2 UI sections contributed by this module.
  final List<OpenfinSectionDescriptor> sections;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! OpenfinModuleDescriptor ||
        other.id != id ||
        other.version != version ||
        other.featureFlagId != featureFlagId ||
        other.routePath != routePath ||
        other.isCoreRequired != isCoreRequired ||
        other.dockDestination != dockDestination ||
        other.requiredIntegrations.length != requiredIntegrations.length ||
        !other.requiredIntegrations.containsAll(requiredIntegrations) ||
        other.featureFlags.length != featureFlags.length ||
        other.sections.length != sections.length) {
      return false;
    }
    for (int index = 0; index < featureFlags.length; index++) {
      if (other.featureFlags[index] != featureFlags[index]) {
        return false;
      }
    }
    for (int index = 0; index < sections.length; index++) {
      if (other.sections[index] != sections[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    version,
    featureFlagId,
    routePath,
    isCoreRequired,
    Object.hashAllUnordered(requiredIntegrations),
    dockDestination,
    Object.hashAll(featureFlags),
    Object.hashAll(sections),
  );

  @override
  String toString() {
    return 'OpenfinModuleDescriptor('
        'id: $id, '
        'version: $version, '
        'routePath: $routePath, '
        'isCoreRequired: $isCoreRequired'
        ')';
  }
}
