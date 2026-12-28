import 'package:meta/meta.dart';

import 'feature_flag_lifecycle.dart';
import 'feature_flag_scope.dart';
import 'openfin_app_platform.dart';

/// Immutable metadata descriptor registering a runtime feature flag inside
/// Openfin's modular engine.
///
/// Kept 100% pure Dart and serializable in metadata so future external plugin
/// descriptors can declare flags without coupling to UI code.
@immutable
final class FeatureFlagDefinition {
  /// Creates a [FeatureFlagDefinition].
  ///
  /// [dependsOnFlags] lists parent flag IDs that must all be effectively
  /// enabled for this flag to be active at runtime.
  /// [isCoreRequired] locks the flag ON (used exclusively by `module.settings`)
  /// so users can never lock themselves out of Settings.
  /// [supportedPlatforms] restricts where this flag is visible and evaluable
  /// (defaults to [OpenfinAppPlatform.all]).
  FeatureFlagDefinition({
    required this.id,
    required this.scope,
    required this.lifecycle,
    required this.defaultEnabled,
    required this.titleKey,
    required this.descriptionKey,
    Iterable<String> dependsOnFlags = const <String>[],
    this.isCoreRequired = false,
    Iterable<OpenfinAppPlatform> supportedPlatforms = OpenfinAppPlatform.all,
  }) : dependsOnFlags = List<String>.unmodifiable(dependsOnFlags),
       supportedPlatforms = Set<OpenfinAppPlatform>.unmodifiable(
         supportedPlatforms,
       );

  /// Unique typed flag identifier (see `FeatureFlagIds`).
  final String id;

  /// Granularity of the feature controlled by this flag.
  final FeatureFlagScope scope;

  /// Permanent or experimental lifecycle classification.
  final FeatureFlagLifecycle lifecycle;

  /// Default enabled state applied on first launch or after Reset to Defaults.
  final bool defaultEnabled;

  /// Localization key resolved in Settings for the flag's human-readable title.
  final String titleKey;

  /// Localization key resolved in Settings for the flag's description.
  final String descriptionKey;

  /// Unmodifiable list of parent flag identifiers required for this flag to be
  /// effectively active.
  final List<String> dependsOnFlags;

  /// When `true`, this flag is permanently locked enabled and cannot be turned
  /// off by users or programmatic calls.
  final bool isCoreRequired;

  /// Unmodifiable set of [OpenfinAppPlatform] targets where this flag is
  /// applicable. Flags outside the active platform are hidden in Settings and
  /// always evaluate to `effectiveEnabled == false`.
  final Set<OpenfinAppPlatform> supportedPlatforms;

  /// Returns `true` when this feature flag applies to [platform].
  bool supportsPlatform(OpenfinAppPlatform platform) {
    return supportedPlatforms.contains(platform);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! FeatureFlagDefinition ||
        other.id != id ||
        other.scope != scope ||
        other.lifecycle != lifecycle ||
        other.defaultEnabled != defaultEnabled ||
        other.titleKey != titleKey ||
        other.descriptionKey != descriptionKey ||
        other.isCoreRequired != isCoreRequired ||
        other.dependsOnFlags.length != dependsOnFlags.length ||
        other.supportedPlatforms.length != supportedPlatforms.length) {
      return false;
    }
    for (int index = 0; index < dependsOnFlags.length; index++) {
      if (other.dependsOnFlags[index] != dependsOnFlags[index]) {
        return false;
      }
    }
    if (!other.supportedPlatforms.containsAll(supportedPlatforms)) {
      return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    scope,
    lifecycle,
    defaultEnabled,
    titleKey,
    descriptionKey,
    Object.hashAll(dependsOnFlags),
    isCoreRequired,
    Object.hashAllUnordered(supportedPlatforms),
  );

  @override
  String toString() {
    return 'FeatureFlagDefinition('
        'id: $id, '
        'scope: $scope, '
        'lifecycle: $lifecycle, '
        'defaultEnabled: $defaultEnabled, '
        'isCoreRequired: $isCoreRequired, '
        'supportedPlatforms: $supportedPlatforms'
        ')';
  }
}
