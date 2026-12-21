import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable bridge state supplying the active Jellyfin session credentials
/// to `feature_player` without coupling `feature_player` to `feature_settings`.
///
/// ### Security Invariant
/// [toString] always redacts [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder].
@immutable
final class PlayerJellyfinSessionState {
  /// Creates a [PlayerJellyfinSessionState].
  const PlayerJellyfinSessionState({
    required this.isConfigured,
    this.serverUrl,
    this.vpnUpstreamOrigin,
    this.userId,
    this.deviceId,
    this.accessToken,
  });

  /// Default unconfigured session state before Jellyfin is connected.
  static const PlayerJellyfinSessionState unconfigured =
      PlayerJellyfinSessionState(isConfigured: false);

  /// Whether a valid Jellyfin server URL and session credentials are present.
  final bool isConfigured;

  /// Active wire Jellyfin server base URL (canonical `https://` in Web mode or
  /// verified `http://127.0.0.1:<port>/t/<64-hex-token>/jellyfin[...]` in VPN
  /// mode).
  final String? serverUrl;

  /// Canonical upstream Jellyfin origin (`scheme://host[:port]`) dialed inside
  /// `gVisor netstack` when `VPN (WireGuard)` mode is active, used to configure
  /// the embedded LAN Cast relay (`ADR-0015`) without coupling `feature_player`
  /// to `feature_settings`.
  final String? vpnUpstreamOrigin;

  /// Authenticated Jellyfin user identifier.
  final String? userId;

  /// Stable per-installation Openfin `DeviceId`.
  final String? deviceId;

  /// Active Jellyfin API access token.
  final String? accessToken;

  /// Returns `true` when all required session fields are non-empty.
  bool get hasCompleteCredentials =>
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
    return other is PlayerJellyfinSessionState &&
        other.isConfigured == isConfigured &&
        other.serverUrl == serverUrl &&
        other.vpnUpstreamOrigin == vpnUpstreamOrigin &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken;
  }

  @override
  int get hashCode => Object.hash(
    isConfigured,
    serverUrl,
    vpnUpstreamOrigin,
    userId,
    deviceId,
    accessToken,
  );

  @override
  String toString() {
    final String? redactedServerUrl = serverUrl == null
        ? null
        : OpenfinServerUrlValidator.redactCapabilityTokens(serverUrl!);
    return 'PlayerJellyfinSessionState('
        'isConfigured: $isConfigured, '
        'serverUrl: $redactedServerUrl, '
        'vpnUpstreamOrigin: $vpnUpstreamOrigin, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}'
        ')';
  }
}
