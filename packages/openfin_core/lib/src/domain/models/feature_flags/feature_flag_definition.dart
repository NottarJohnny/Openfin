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
  /// [platformDefaultOverrides] optionally overrides [defaultEnabled] for
  /// specific target platforms (for example enabling Phone Companion QR
  /// onboarding by default on `OpenfinAppPlatform.tv` while keeping it opt-in
  /// `false` on mobile and desktop).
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
    Map<OpenfinAppPlatform, bool> platformDefaultOverrides =
        const <OpenfinAppPlatform, bool>{},
  }) : dependsOnFlags = List<String>.unmodifiable(dependsOnFlags),
       supportedPlatforms = Set<OpenfinAppPlatform>.unmodifiable(
         supportedPlatforms,
       ),
       platformDefaultOverrides = Map<OpenfinAppPlatform, bool>.unmodifiable(
         platformDefaultOverrides,
       );

  /// Unique typed flag identifier (see `FeatureFlagIds`).
  final String id;

  /// Granularity of the feature controlled by this flag.
  final FeatureFlagScope scope;

  /// Permanent or experimental lifecycle classification.
  final FeatureFlagLifecycle lifecycle;

  /// Baseline default enabled state applied on first launch or after Reset to
  /// Defaults when [platformDefaultOverrides] contains no entry for the active
  /// platform.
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

  /// Unmodifiable per-platform default overrides evaluated ahead of
  /// [defaultEnabled] via [resolveDefaultEnabled].
  final Map<OpenfinAppPlatform, bool> platformDefaultOverrides;

  /// Returns `true` when this feature flag applies to [platform].
  bool supportsPlatform(OpenfinAppPlatform platform) {
    return supportedPlatforms.contains(platform);
  }

  /// Resolves the effective default enabled state for [platform].
  ///
  /// Returns `false` when [platform] is outside [supportedPlatforms], `true`
  /// when [isCoreRequired] is `true` on a supported platform, or the
  /// platform-specific entry in [platformDefaultOverrides] falling back to
  /// [defaultEnabled].
  bool resolveDefaultEnabled(OpenfinAppPlatform platform) {
    if (!supportsPlatform(platform)) {
      return false;
    }
    if (isCoreRequired) {
      return true;
    }
    return platformDefaultOverrides[platform] ?? defaultEnabled;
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
        other.supportedPlatforms.length != supportedPlatforms.length ||
        other.platformDefaultOverrides.length !=
            platformDefaultOverrides.length) {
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
    for (final MapEntry<OpenfinAppPlatform, bool> entry
        in platformDefaultOverrides.entries) {
      if (other.platformDefaultOverrides[entry.key] != entry.value) {
        return false;
      }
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
    Object.hashAllUnordered(
      platformDefaultOverrides.entries.map(
        (MapEntry<OpenfinAppPlatform, bool> entry) =>
            Object.hash(entry.key, entry.value),
      ),
    ),
  );

  @override
  String toString() {
    return 'FeatureFlagDefinition('
        'id: $id, '
        'scope: $scope, '
        'lifecycle: $lifecycle, '
        'defaultEnabled: $defaultEnabled, '
        'isCoreRequired: $isCoreRequired, '
        'supportedPlatforms: $supportedPlatforms, '
        'platformDefaultOverrides: $platformDefaultOverrides'
        ')';
  }
}
