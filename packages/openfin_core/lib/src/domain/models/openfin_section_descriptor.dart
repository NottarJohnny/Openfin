import 'package:meta/meta.dart';

import 'integration_type.dart';

/// Pure-Dart, serializable metadata descriptor for a Level-2 independent UI
/// section contributed into a named `UiSlotIds` slot.
@immutable
final class OpenfinSectionDescriptor {
  /// Creates an [OpenfinSectionDescriptor].
  OpenfinSectionDescriptor({
    required this.id,
    required this.slotId,
    required this.featureFlagId,
    required this.priority,
    required this.titleKey,
    Iterable<IntegrationType> requiredIntegrations = const <IntegrationType>[],
  }) : requiredIntegrations = Set<IntegrationType>.unmodifiable(
         requiredIntegrations,
       );

  /// Unique section identifier across the application.
  final String id;

  /// Target named UI slot identifier (see `UiSlotIds`).
  final String slotId;

  /// Feature flag controlling whether this section is rendered at runtime.
  final String featureFlagId;

  /// Ascending display priority inside [slotId] (lower values render first).
  final int priority;

  /// Localization key identifying this section in Settings and error fallback
  /// cards.
  final String titleKey;

  /// Unmodifiable set of server integrations required by this section.
  final Set<IntegrationType> requiredIntegrations;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OpenfinSectionDescriptor &&
        other.id == id &&
        other.slotId == slotId &&
        other.featureFlagId == featureFlagId &&
        other.priority == priority &&
        other.titleKey == titleKey &&
        other.requiredIntegrations.length == requiredIntegrations.length &&
        other.requiredIntegrations.containsAll(requiredIntegrations);
  }

  @override
  int get hashCode => Object.hash(
    id,
    slotId,
    featureFlagId,
    priority,
    titleKey,
    Object.hashAllUnordered(requiredIntegrations),
  );

  @override
  String toString() {
    return 'OpenfinSectionDescriptor('
        'id: $id, '
        'slotId: $slotId, '
        'featureFlagId: $featureFlagId, '
        'priority: $priority'
        ')';
  }
}
