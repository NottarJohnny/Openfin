import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/models/staged_server_endpoints.dart';

/// Immutable UI state exposed by `seerrConnectionProvider` representing the
/// live Seerr server connection lifecycle, cached session metadata, and
/// structured diagnostic errors.
@immutable
final class SeerrConnectionViewState {
  /// Creates a [SeerrConnectionViewState].
  const SeerrConnectionViewState({
    this.status = SeerrConnectionStatus.unconfigured,
    this.credentials,
    this.serverStatus,
    this.userProfile,
    this.stagedEndpoints,
    this.lastError,
    this.isActionInFlight = false,
    this.hasHydrated = false,
  });

  /// Current lifecycle state of the Seerr integration.
  final SeerrConnectionStatus status;

  /// Persisted passwordless Seerr credentials, when configured.
  final SeerrSessionCredentials? credentials;

  /// Most recent Seerr server version and update metadata, when known.
  final SeerrServerStatus? serverStatus;

  /// Most recent verified Seerr user profile, when known.
  final SeerrUserProfile? userProfile;

  /// Optional in-memory validated server URLs staged from Phone Companion
  /// onboarding awaiting sign-in (never persisted as fake credentials).
  final StagedServerEndpoints? stagedEndpoints;

  /// Most recent structured error for inline diagnostic banners, if any.
  final OpenfinError? lastError;

  /// Whether a sign-in, health check, restoration, or sign-out is active.
  final bool isActionInFlight;

  /// Whether initial vault hydration has completed at least once.
  final bool hasHydrated;

  /// Returns `true` when [credentials] are configured but have no server URL
  /// assigned for [mode].
  bool isMissingServerUrlForMode(NetworkTransportMode mode) =>
      credentials != null && credentials!.isMissingUrlForMode(mode);

  /// Resolves the logical display server URL configured for [mode], or `null`
  /// when unconfigured for [mode].
  String? resolveActiveDisplayUrl(NetworkTransportMode mode) =>
      credentials?.resolveLogicalServerUrl(mode);

  /// Resolves the fail-closed wire base URL for Seerr under [effectiveMode] and
  /// [telemetry], returning `null` whenever VPN mode is active without a
  /// verified peer handshake and registered `seerr` origin slot.
  String? resolveWireBaseUrl({
    required NetworkTransportMode effectiveMode,
    required WireguardTunnelTelemetry telemetry,
    Iterable<IpCidrBlock> allowedIpBlocks = const <IpCidrBlock>[],
  }) {
    return NetworkTransportEndpointResolver.resolveWireBaseUrl(
      effectiveMode: effectiveMode,
      slot: VpnOriginSlot.seerr,
      logicalServerUrl: credentials?.resolveLogicalServerUrl(effectiveMode),
      telemetry: telemetry,
      allowedIpBlocks: allowedIpBlocks,
    );
  }

  /// Returns a copy of this state with any supplied fields replaced.
  SeerrConnectionViewState copyWith({
    SeerrConnectionStatus? status,
    SeerrSessionCredentials? credentials,
    bool clearCredentials = false,
    SeerrServerStatus? serverStatus,
    bool clearServerStatus = false,
    SeerrUserProfile? userProfile,
    bool clearUserProfile = false,
    StagedServerEndpoints? stagedEndpoints,
    bool clearStagedEndpoints = false,
    OpenfinError? lastError,
    bool clearError = false,
    bool? isActionInFlight,
    bool? hasHydrated,
  }) {
    return SeerrConnectionViewState(
      status: status ?? this.status,
      credentials: clearCredentials ? null : (credentials ?? this.credentials),
      serverStatus: clearServerStatus
          ? null
          : (serverStatus ?? this.serverStatus),
      userProfile: clearUserProfile ? null : (userProfile ?? this.userProfile),
      stagedEndpoints: clearStagedEndpoints
          ? null
          : (stagedEndpoints ?? this.stagedEndpoints),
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
    return other is SeerrConnectionViewState &&
        other.status == status &&
        other.credentials == credentials &&
        other.serverStatus == serverStatus &&
        other.userProfile == userProfile &&
        other.stagedEndpoints == stagedEndpoints &&
        other.lastError == lastError &&
        other.isActionInFlight == isActionInFlight &&
        other.hasHydrated == hasHydrated;
  }

  @override
  int get hashCode => Object.hash(
    status,
    credentials,
    serverStatus,
    userProfile,
    stagedEndpoints,
    lastError,
    isActionInFlight,
    hasHydrated,
  );
}
