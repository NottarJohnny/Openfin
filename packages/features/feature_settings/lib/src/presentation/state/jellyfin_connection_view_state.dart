import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable UI state exposed by `jellyfinConnectionProvider` representing the
/// live Jellyfin server connection lifecycle, cached session metadata, and
/// structured diagnostic errors.
@immutable
final class JellyfinConnectionViewState {
  /// Creates a [JellyfinConnectionViewState].
  const JellyfinConnectionViewState({
    this.status = JellyfinConnectionStatus.unconfigured,
    this.credentials,
    this.serverInfo,
    this.userProfile,
    this.lastError,
    this.isActionInFlight = false,
    this.hasHydrated = false,
  });

  /// Current lifecycle state of the Jellyfin integration.
  final JellyfinConnectionStatus status;

  /// Persisted passwordless Jellyfin credentials, when configured.
  final JellyfinSessionCredentials? credentials;

  /// Most recent Jellyfin public server info (name, version, ID), when known.
  final JellyfinPublicSystemInfo? serverInfo;

  /// Most recent verified Jellyfin user profile, when known.
  final JellyfinUserProfile? userProfile;

  /// Most recent structured error for inline diagnostic banners, if any.
  final OpenfinError? lastError;

  /// Whether a sign-in, health check, restoration, or sign-out is active.
  final bool isActionInFlight;

  /// Whether initial vault hydration has completed at least once.
  final bool hasHydrated;

  /// Returns a copy of this state with any supplied fields replaced.
  JellyfinConnectionViewState copyWith({
    JellyfinConnectionStatus? status,
    JellyfinSessionCredentials? credentials,
    bool clearCredentials = false,
    JellyfinPublicSystemInfo? serverInfo,
    bool clearServerInfo = false,
    JellyfinUserProfile? userProfile,
    bool clearUserProfile = false,
    OpenfinError? lastError,
    bool clearError = false,
    bool? isActionInFlight,
    bool? hasHydrated,
  }) {
    return JellyfinConnectionViewState(
      status: status ?? this.status,
      credentials: clearCredentials ? null : (credentials ?? this.credentials),
      serverInfo: clearServerInfo ? null : (serverInfo ?? this.serverInfo),
      userProfile: clearUserProfile ? null : (userProfile ?? this.userProfile),
      lastError: clearError ? null : (lastError ?? this.lastError),
      isActionInFlight: isActionInFlight ?? this.isActionInFlight,
      hasHydrated: hasHydrated ?? this.hasHydrated,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinConnectionViewState &&
        other.status == status &&
        other.credentials == credentials &&
        other.serverInfo == serverInfo &&
        other.userProfile == userProfile &&
        other.lastError == lastError &&
        other.isActionInFlight == isActionInFlight &&
        other.hasHydrated == hasHydrated;
  }

  @override
  int get hashCode => Object.hash(
    status,
    credentials,
    serverInfo,
    userProfile,
    lastError,
    isActionInFlight,
    hasHydrated,
  );
}
