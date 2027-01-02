import 'package:meta/meta.dart';

import 'feature_flag_definition.dart';

/// Immutable resolved runtime state of a single registered feature flag.
///
/// Separates [storedEnabled] (the user's persisted preference or default) from
/// [effectiveEnabled] (the final runtime status after evaluating
/// `isCoreRequired` and parent `dependsOnFlags`), so disabling a parent module
/// hides child sections without destroying the child's saved preference.
@immutable
final class FeatureFlagState {
  /// Creates a [FeatureFlagState].
  FeatureFlagState({
    required this.definition,
    required this.storedEnabled,
    required this.effectiveEnabled,
    Iterable<String> disabledByParentFlagIds = const <String>[],
    this.isSupportedOnActivePlatform = true,
    bool? defaultEnabledOnActivePlatform,
  }) : disabledByParentFlagIds = List<String>.unmodifiable(
         disabledByParentFlagIds,
       ),
       defaultEnabledOnActivePlatform =
           defaultEnabledOnActivePlatform ??
           (isSupportedOnActivePlatform
               ? (definition.isCoreRequired || definition.defaultEnabled)
               : false);

  /// Registered metadata definition for this feature flag.
  final FeatureFlagDefinition definition;

  /// Persisted (or default) boolean preference before parent dependency
  /// cascading is applied. Always `false` when [isSupportedOnActivePlatform]
  /// is `false`.
  final bool storedEnabled;

  /// Effective runtime boolean state evaluated by the shell, router, and UI
  /// slots (`true` only when [isSupportedOnActivePlatform] is `true`, enabled,
  /// AND all parent flags are effectively enabled, or when
  /// `definition.isCoreRequired` is `true` on a supported platform).
  final bool effectiveEnabled;

  /// Unmodifiable list of parent flag IDs that are currently disabling this
  /// flag via `dependsOnFlags`.
  final List<String> disabledByParentFlagIds;

  /// Whether this flag is applicable to the currently running
  /// `OpenfinAppPlatform` (`false` hides it from Settings and forces
  /// `effectiveEnabled == false`).
  final bool isSupportedOnActivePlatform;

  /// Resolved default enabled value for the currently active
  /// `OpenfinAppPlatform` after applying
  /// `definition.platformDefaultOverrides`.
  ///
  /// Used by Settings ("Reset to Defaults" dirty detection) so platform-aware
  /// defaults (such as `capability.onboarding.phone_companion` defaulting to
  /// `true` on TV and `false` on mobile) never appear modified on first launch.
  final bool defaultEnabledOnActivePlatform;

  /// Returns `true` when this flag is locked inactive because at least one
  /// parent flag in `definition.dependsOnFlags` is effectively disabled.
  bool get isLockedByParentDependency => disabledByParentFlagIds.isNotEmpty;

  /// Returns `true` when this flag can be toggled by the user in Settings.
  bool get canToggle =>
      isSupportedOnActivePlatform &&
      !definition.isCoreRequired &&
      !isLockedByParentDependency;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! FeatureFlagState ||
        other.definition != definition ||
        other.storedEnabled != storedEnabled ||
        other.effectiveEnabled != effectiveEnabled ||
        other.isSupportedOnActivePlatform != isSupportedOnActivePlatform ||
        other.defaultEnabledOnActivePlatform !=
            defaultEnabledOnActivePlatform ||
        other.disabledByParentFlagIds.length !=
            disabledByParentFlagIds.length) {
      return false;
    }
    for (int index = 0; index < disabledByParentFlagIds.length; index++) {
      if (other.disabledByParentFlagIds[index] !=
          disabledByParentFlagIds[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    definition,
    storedEnabled,
    effectiveEnabled,
    Object.hashAll(disabledByParentFlagIds),
    isSupportedOnActivePlatform,
    defaultEnabledOnActivePlatform,
  );

  @override
  String toString() {
    return 'FeatureFlagState('
        'id: ${definition.id}, '
        'storedEnabled: $storedEnabled, '
        'effectiveEnabled: $effectiveEnabled, '
        'isSupportedOnActivePlatform: $isSupportedOnActivePlatform, '
        'defaultEnabledOnActivePlatform: $defaultEnabledOnActivePlatform, '
        'disabledByParentFlagIds: $disabledByParentFlagIds'
        ')';
  }
}
