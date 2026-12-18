import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable bridge state conveying the active Jellyfin session credentials,
/// startup restoration status, and fail-closed VPN transport gating flags into
/// `feature_library` without introducing a horizontal import on
/// `feature_settings`.
@immutable
final class LibraryJellyfinSessionState {
  /// Creates an immutable [LibraryJellyfinSessionState].
  const LibraryJellyfinSessionState({
    required this.isConfigured,
    this.serverUrl,
    this.userId,
    this.deviceId,
    this.accessToken,
    this.isRestoring = false,
    this.isVpnSetupRequired = false,
    this.isVpnDisconnected = false,
    this.isMissingActiveModeUrl = false,
  });

  /// Default unconfigured Jellyfin session state.
  static const LibraryJellyfinSessionState unconfigured =
      LibraryJellyfinSessionState(isConfigured: false);

  /// Whether a Jellyfin server session is configured in Settings.
  final bool isConfigured;

  /// Canonical wire base URL (`https://...` in Web mode or verified loopback
  /// capability-bridge URL in VPN mode; `null` when gated fail-closed).
  final String? serverUrl;

  /// Authenticated Jellyfin user identifier.
  final String? userId;

  /// Stable per-installation Openfin `DeviceId`.
  final String? deviceId;

  /// Persisted Jellyfin API access token.
  final String? accessToken;

  /// `true` while startup session restoration is still in flight.
  final bool isRestoring;

  /// `true` when VPN mode is active without a configured WireGuard profile.
  final bool isVpnSetupRequired;

  /// `true` when VPN mode is active with a stored profile, but the WireGuard
  /// tunnel is currently disconnected or failed handshake verification.
  final bool isVpnDisconnected;

  /// `true` when Jellyfin credentials exist, but no server URL is configured
  /// for the active transport mode (`Web` or `VPN`).
  final bool isMissingActiveModeUrl;

  /// Returns `true` when [isConfigured] is `true` and all required session
  /// fields ([serverUrl], [userId], [deviceId], [accessToken]) are non-empty.
  bool get hasUsableCredentials =>
      isConfigured &&
      serverUrl != null &&
      serverUrl!.trim().isNotEmpty &&
      userId != null &&
      userId!.trim().isNotEmpty &&
      deviceId != null &&
      deviceId!.trim().isNotEmpty &&
      accessToken != null &&
      accessToken!.trim().isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LibraryJellyfinSessionState &&
        other.isConfigured == isConfigured &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.isRestoring == isRestoring &&
        other.isVpnSetupRequired == isVpnSetupRequired &&
        other.isVpnDisconnected == isVpnDisconnected &&
        other.isMissingActiveModeUrl == isMissingActiveModeUrl;
  }

  @override
  int get hashCode => Object.hash(
    isConfigured,
    serverUrl,
    userId,
    deviceId,
    accessToken,
    isRestoring,
    isVpnSetupRequired,
    isVpnDisconnected,
    isMissingActiveModeUrl,
  );

  @override
  String toString() {
    final String redactedUrl = serverUrl == null
        ? 'null'
        : OpenfinServerUrlValidator.redactLoopbackBridgeToken(serverUrl!);
    return 'LibraryJellyfinSessionState('
        'isConfigured: $isConfigured, '
        'serverUrl: $redactedUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'isRestoring: $isRestoring, '
        'isVpnSetupRequired: $isVpnSetupRequired, '
        'isVpnDisconnected: $isVpnDisconnected, '
        'isMissingActiveModeUrl: $isMissingActiveModeUrl'
        ')';
  }
}
