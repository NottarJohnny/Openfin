import 'package:meta/meta.dart';

import '../../results/openfin_error.dart';
import '../feature_flags/feature_flag_state.dart';
import '../preferences/openfin_language_preference.dart';
import '../preferences/openfin_theme_preferences.dart';

/// Immutable snapshot of non-sensitive local preferences hydrated prior to
/// rendering Frame 1.
///
/// Captures the resolved [themePreferences], [languagePreference], and
/// [featureFlags] alongside any per-group storage corruption recovery notices
/// ([themeRecoveryError], [languageRecoveryError], [featureFlagsRecoveryError])
/// so Riverpod notifiers can seed Frame 1 synchronously without losing
/// dismissible recovery warnings.
@immutable
final class StartupPreferencesSnapshot {
  /// Creates an immutable [StartupPreferencesSnapshot].
  StartupPreferencesSnapshot({
    required this.themePreferences,
    required this.languagePreference,
    required Iterable<FeatureFlagState> featureFlags,
    this.themeRecoveryError,
    this.languageRecoveryError,
    this.featureFlagsRecoveryError,
  }) : featureFlags = List<FeatureFlagState>.unmodifiable(featureFlags);

  /// Pre-hydrated appearance preferences (theme mode, 3-role accent palette,
  /// and Reduced Transparency).
  final OpenfinThemePreferences themePreferences;

  /// Optional recovery error emitted when persisted theme preferences were
  /// corrupted and restored to safe defaults.
  final OpenfinError? themeRecoveryError;

  /// Pre-hydrated application language preference (`system`, `en`, or `fr`).
  final OpenfinLanguagePreference languagePreference;

  /// Optional recovery error emitted when the persisted language preference was
  /// corrupted and restored to [OpenfinLanguagePreference.system].
  final OpenfinError? languageRecoveryError;

  /// Unmodifiable pre-hydrated runtime feature flag states.
  final List<FeatureFlagState> featureFlags;

  /// Optional recovery error emitted when persisted feature flag overrides were
  /// corrupted or contained tampered core-required entries.
  final OpenfinError? featureFlagsRecoveryError;

  /// Returns `true` when at least one preference group recovered from corrupted
  /// local storage during pre-first-frame hydration.
  bool get hasRecoveryErrors =>
      themeRecoveryError != null ||
      languageRecoveryError != null ||
      featureFlagsRecoveryError != null;

  /// First non-null recovery error in shell display priority order
  /// (`featureFlags` -> `language` -> `theme`), or `null` when all groups
  /// hydrated cleanly.
  OpenfinError? get primaryRecoveryError =>
      featureFlagsRecoveryError ?? languageRecoveryError ?? themeRecoveryError;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! StartupPreferencesSnapshot ||
        other.themePreferences != themePreferences ||
        other.themeRecoveryError != themeRecoveryError ||
        other.languagePreference != languagePreference ||
        other.languageRecoveryError != languageRecoveryError ||
        other.featureFlagsRecoveryError != featureFlagsRecoveryError ||
        other.featureFlags.length != featureFlags.length) {
      return false;
    }
    for (int index = 0; index < featureFlags.length; index++) {
      if (other.featureFlags[index] != featureFlags[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    themePreferences,
    themeRecoveryError,
    languagePreference,
    languageRecoveryError,
    Object.hashAll(featureFlags),
    featureFlagsRecoveryError,
  );

  @override
  String toString() {
    return 'StartupPreferencesSnapshot('
        'themePreferences: $themePreferences, '
        'themeRecoveryError: $themeRecoveryError, '
        'languagePreference: $languagePreference, '
        'languageRecoveryError: $languageRecoveryError, '
        'featureFlagsCount: ${featureFlags.length}, '
        'featureFlagsRecoveryError: $featureFlagsRecoveryError'
        ')';
  }
}
