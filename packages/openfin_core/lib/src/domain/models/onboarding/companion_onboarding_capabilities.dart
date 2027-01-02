import 'package:meta/meta.dart';

/// Active feature-flag capability gates and initial locale transmitted to the
/// Phone Companion LAN onboarding server when starting a pairing session.
///
/// The LAN HTML renderer dynamically omits sections whose flag is `false`, and
/// `CompanionSubmissionValidator` rejects any raw HTTP payload attempting to
/// configure a disabled integration.
@immutable
final class CompanionOnboardingCapabilities {
  /// Creates a [CompanionOnboardingCapabilities] snapshot.
  const CompanionOnboardingCapabilities({
    required this.isWireguardEnabled,
    required this.isJellyfinEnabled,
    required this.isSeerrEnabled,
    this.initialLocaleCode = 'en',
  });

  /// Whether `capability.vpn.wireguard.enabled` is currently enabled.
  final bool isWireguardEnabled;

  /// Whether `settings.integration.jellyfin` is currently enabled.
  final bool isJellyfinEnabled;

  /// Whether `settings.integration.seerr` is currently enabled.
  final bool isSeerrEnabled;

  /// Initial language tag (`en` or `fr`) matching the TV/host app locale.
  final String initialLocaleCode;

  /// Returns `true` when at least one configurable integration is active.
  bool get hasAnyConfigurableIntegration =>
      isWireguardEnabled || isJellyfinEnabled || isSeerrEnabled;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CompanionOnboardingCapabilities &&
        other.isWireguardEnabled == isWireguardEnabled &&
        other.isJellyfinEnabled == isJellyfinEnabled &&
        other.isSeerrEnabled == isSeerrEnabled &&
        other.initialLocaleCode == initialLocaleCode;
  }

  @override
  int get hashCode => Object.hash(
    isWireguardEnabled,
    isJellyfinEnabled,
    isSeerrEnabled,
    initialLocaleCode,
  );

  @override
  String toString() {
    return 'CompanionOnboardingCapabilities('
        'isWireguardEnabled: $isWireguardEnabled, '
        'isJellyfinEnabled: $isJellyfinEnabled, '
        'isSeerrEnabled: $isSeerrEnabled, '
        'initialLocaleCode: $initialLocaleCode'
        ')';
  }
}
