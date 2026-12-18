import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable snapshot of the active Seerr session, user permissions, app
/// locale, and fail-closed VPN transport gating flags bridged into
/// `feature_catalogue` from the host application shell.
@immutable
final class CatalogueSeerrSessionState {
  /// Creates a [CatalogueSeerrSessionState].
  const CatalogueSeerrSessionState({
    required this.isConfigured,
    required this.languageCode,
    this.serverUrl,
    this.sessionCredential,
    this.userId,
    this.userPermissions = 0,
    this.isRestoring = false,
    this.isVpnSetupRequired = false,
    this.isVpnDisconnected = false,
    this.isMissingActiveModeUrl = false,
  });

  /// Default unconfigured session snapshot used before bootstrap overrides.
  static const CatalogueSeerrSessionState unconfigured =
      CatalogueSeerrSessionState(isConfigured: false, languageCode: 'en');

  /// Whether a Seerr server session is configured in Settings.
  final bool isConfigured;

  /// Active BCP-47 / ISO 639-1 app language code forwarded to Seerr (`en`, `fr`).
  final String languageCode;

  /// Canonical wire base URL (`https://...` in Web mode or verified loopback
  /// capability-bridge URL in VPN mode; `null` when gated fail-closed).
  final String? serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value when configured.
  final String? sessionCredential;

  /// Authenticated Seerr numeric user identifier, when known.
  final int? userId;

  /// Authenticated Seerr permission bitmask evaluated via
  /// [SeerrPermissionFlags].
  final int userPermissions;

  /// `true` while the app shell is still restoring encrypted credentials on
  /// startup.
  final bool isRestoring;

  /// `true` when VPN mode is active without a configured WireGuard profile.
  final bool isVpnSetupRequired;

  /// `true` when VPN mode is active with a stored profile, but the WireGuard
  /// tunnel is currently disconnected or failed handshake verification.
  final bool isVpnDisconnected;

  /// `true` when Seerr credentials exist, but no server URL is configured for
  /// the active transport mode (`Web` or `VPN`).
  final bool isMissingActiveModeUrl;

  /// Returns `true` when [isConfigured] is `true` and both [serverUrl] and
  /// [sessionCredential] are non-empty.
  bool get hasUsableCredentials =>
      isConfigured &&
      serverUrl != null &&
      serverUrl!.trim().isNotEmpty &&
      sessionCredential != null &&
      sessionCredential!.trim().isNotEmpty;

  /// Returns `true` when the authenticated user has Admin or Manage Requests
  /// permission and can directly remove media records in Seerr.
  bool get canDirectRemoveMedia =>
      SeerrPermissionFlags.canDirectRemoveMedia(userPermissions);

  /// Returns `true` when the authenticated user can submit 4K requests.
  bool get canRequest4k => SeerrPermissionFlags.canRequest4k(userPermissions);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CatalogueSeerrSessionState &&
        other.isConfigured == isConfigured &&
        other.languageCode == languageCode &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.userId == userId &&
        other.userPermissions == userPermissions &&
        other.isRestoring == isRestoring &&
        other.isVpnSetupRequired == isVpnSetupRequired &&
        other.isVpnDisconnected == isVpnDisconnected &&
        other.isMissingActiveModeUrl == isMissingActiveModeUrl;
  }

  @override
  int get hashCode => Object.hash(
    isConfigured,
    languageCode,
    serverUrl,
    sessionCredential,
    userId,
    userPermissions,
    isRestoring,
    isVpnSetupRequired,
    isVpnDisconnected,
    isMissingActiveModeUrl,
  );
}
