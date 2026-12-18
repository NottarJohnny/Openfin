import 'package:meta/meta.dart';

import '../../results/openfin_error.dart';
import '../components/component_variant_preferences.dart';
import '../feature_flags/feature_flag_state.dart';
import '../network/network_transport_mode.dart';
import '../preferences/media_detail_display_preferences.dart';
import '../preferences/openfin_language_preference.dart';
import '../preferences/openfin_theme_preferences.dart';
import '../preferences/subtitle_appearance_preferences.dart';

/// Immutable snapshot of non-sensitive local preferences hydrated prior to
/// rendering Frame 1.
///
/// Captures the resolved [themePreferences], [languagePreference],
/// [featureFlags], and [componentVariantPreferences] alongside any per-group
/// storage corruption recovery notices ([themeRecoveryError],
/// [languageRecoveryError], [featureFlagsRecoveryError],
/// [componentVariantRecoveryError]) so Riverpod notifiers can seed Frame 1
/// synchronously without losing dismissible recovery warnings.
@immutable
final class StartupPreferencesSnapshot {
  /// Creates an immutable [StartupPreferencesSnapshot].
  StartupPreferencesSnapshot({
    required this.themePreferences,
    required this.languagePreference,
    required Iterable<FeatureFlagState> featureFlags,
    this.componentVariantPreferences = ComponentVariantPreferences.empty,
    this.mediaDetailPreferences = MediaDetailDisplayPreferences.defaults,
    this.subtitlePreferences = SubtitleAppearancePreferences.defaults,
    this.networkTransportMode = NetworkTransportMode.web,
    this.themeRecoveryError,
    this.languageRecoveryError,
    this.featureFlagsRecoveryError,
    this.componentVariantRecoveryError,
    this.mediaDetailPreferencesRecoveryError,
    this.subtitlePreferencesRecoveryError,
    this.networkTransportRecoveryError,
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

  /// Pre-hydrated user-selected UI component variant overrides keyed by slot.
  final ComponentVariantPreferences componentVariantPreferences;

  /// Optional recovery error emitted when persisted component variant
  /// preferences were corrupted and restored to defaults.
  final OpenfinError? componentVariantRecoveryError;

  /// Pre-hydrated visibility preferences for the 10 Media Detail metadata pill
  /// families.
  final MediaDetailDisplayPreferences mediaDetailPreferences;

  /// Optional recovery error emitted when persisted Media Detail display
  /// preferences were corrupted and restored to defaults.
  final OpenfinError? mediaDetailPreferencesRecoveryError;

  /// Pre-hydrated text subtitle appearance preferences (`SRT`/`VTT`).
  final SubtitleAppearancePreferences subtitlePreferences;

  /// Optional recovery error emitted when persisted subtitle appearance
  /// preferences were corrupted and restored to defaults.
  final OpenfinError? subtitlePreferencesRecoveryError;

  /// Pre-hydrated active network transport mode (`web` or `vpn`) arming the
  /// fail-closed VPN gate before Frame 1 renders.
  final NetworkTransportMode networkTransportMode;

  /// Optional recovery error emitted when the persisted network transport mode
  /// preference was corrupted and recovered safely.
  final OpenfinError? networkTransportRecoveryError;

  /// Returns `true` when at least one preference group recovered from corrupted
  /// local storage during pre-first-frame hydration.
  bool get hasRecoveryErrors =>
      themeRecoveryError != null ||
      languageRecoveryError != null ||
      featureFlagsRecoveryError != null ||
      componentVariantRecoveryError != null ||
      mediaDetailPreferencesRecoveryError != null ||
      subtitlePreferencesRecoveryError != null ||
      networkTransportRecoveryError != null;

  /// First non-null recovery error in shell display priority order
  /// (`featureFlags` -> `networkTransport` -> `language` -> `theme` ->
  /// `componentVariants` -> `mediaDetailPreferences` -> `subtitlePreferences`),
  /// or `null` when all groups hydrated cleanly.
  OpenfinError? get primaryRecoveryError =>
      featureFlagsRecoveryError ??
      networkTransportRecoveryError ??
      languageRecoveryError ??
      themeRecoveryError ??
      componentVariantRecoveryError ??
      mediaDetailPreferencesRecoveryError ??
      subtitlePreferencesRecoveryError;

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
        other.componentVariantPreferences != componentVariantPreferences ||
        other.componentVariantRecoveryError != componentVariantRecoveryError ||
        other.mediaDetailPreferences != mediaDetailPreferences ||
        other.mediaDetailPreferencesRecoveryError !=
            mediaDetailPreferencesRecoveryError ||
        other.subtitlePreferences != subtitlePreferences ||
        other.subtitlePreferencesRecoveryError !=
            subtitlePreferencesRecoveryError ||
        other.networkTransportMode != networkTransportMode ||
        other.networkTransportRecoveryError != networkTransportRecoveryError ||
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
    componentVariantPreferences,
    componentVariantRecoveryError,
    mediaDetailPreferences,
    mediaDetailPreferencesRecoveryError,
    subtitlePreferences,
    subtitlePreferencesRecoveryError,
    networkTransportMode,
    networkTransportRecoveryError,
  );

  @override
  String toString() {
    return 'StartupPreferencesSnapshot('
        'themePreferences: $themePreferences, '
        'themeRecoveryError: $themeRecoveryError, '
        'languagePreference: $languagePreference, '
        'languageRecoveryError: $languageRecoveryError, '
        'featureFlagsCount: ${featureFlags.length}, '
        'featureFlagsRecoveryError: $featureFlagsRecoveryError, '
        'componentVariantPreferences: $componentVariantPreferences, '
        'componentVariantRecoveryError: $componentVariantRecoveryError, '
        'mediaDetailPreferences: $mediaDetailPreferences, '
        'mediaDetailPreferencesRecoveryError: '
        '$mediaDetailPreferencesRecoveryError, '
        'subtitlePreferences: $subtitlePreferences, '
        'subtitlePreferencesRecoveryError: $subtitlePreferencesRecoveryError, '
        'networkTransportMode: $networkTransportMode, '
        'networkTransportRecoveryError: $networkTransportRecoveryError'
        ')';
  }
}
