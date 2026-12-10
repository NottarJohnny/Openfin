import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable bridge state conveying the active Jellyfin session credentials
/// and startup restoration status into `feature_library` without introducing a
/// horizontal import on `feature_settings`.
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
  });

  /// Default unconfigured Jellyfin session state.
  static const LibraryJellyfinSessionState unconfigured =
      LibraryJellyfinSessionState(isConfigured: false);

  /// Whether a Jellyfin server session is configured in Settings.
  final bool isConfigured;

  /// Canonical HTTPS Jellyfin server base URL.
  final String? serverUrl;

  /// Authenticated Jellyfin user identifier.
  final String? userId;

  /// Stable per-installation Openfin `DeviceId`.
  final String? deviceId;

  /// Persisted Jellyfin API access token.
  final String? accessToken;

  /// `true` while startup session restoration is still in flight.
  final bool isRestoring;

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
        other.isRestoring == isRestoring;
  }

  @override
  int get hashCode => Object.hash(
    isConfigured,
    serverUrl,
    userId,
    deviceId,
    accessToken,
    isRestoring,
  );

  @override
  String toString() {
    return 'LibraryJellyfinSessionState('
        'isConfigured: $isConfigured, '
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'isRestoring: $isRestoring'
        ')';
  }
}
