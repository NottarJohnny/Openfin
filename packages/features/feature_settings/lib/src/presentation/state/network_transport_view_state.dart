import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable presentation state exposed by `networkTransportProvider`
/// representing the active transport mode (`Web` vs `VPN`), encrypted WireGuard
/// profile metadata, verified peer handshake telemetry, and fail-closed wire
/// URL resolution.
@immutable
final class NetworkTransportViewState {
  /// Creates a [NetworkTransportViewState].
  NetworkTransportViewState({
    this.persistedMode = NetworkTransportMode.web,
    this.effectiveMode = NetworkTransportMode.web,
    this.isWireguardCapabilityEnabled = true,
    this.storedProfile,
    WireguardTunnelTelemetry? telemetry,
    this.isActionInFlight = false,
    this.isEditingProfile = false,
    this.isManualFormOpen = false,
    this.hasHydrated = false,
    this.lastError,
  }) : telemetry = telemetry ?? WireguardTunnelTelemetry.unconfigured;

  /// User's persisted transport mode preference (`web` or `vpn`).
  final NetworkTransportMode persistedMode;

  /// Effective runtime transport mode after applying
  /// `capability.vpn.wireguard.enabled` (`web` whenever the capability flag is
  /// disabled).
  final NetworkTransportMode effectiveMode;

  /// Whether `capability.vpn.wireguard.enabled` is currently enabled.
  final bool isWireguardCapabilityEnabled;

  /// Stored encrypted WireGuard tunnel profile, when configured.
  final WireguardTunnelProfile? storedProfile;

  /// Live connection status, handshake timestamp, RX/TX counters, and loopback
  /// capability-bridge snapshot.
  final WireguardTunnelTelemetry telemetry;

  /// Whether an asynchronous connect, reconnect, disconnect, import, or vault
  /// write operation is currently running.
  final bool isActionInFlight;

  /// Whether the structured profile form is open in **Edit Profile** mode.
  final bool isEditingProfile;

  /// Whether the structured profile form is open in first-time **Manual Entry**
  /// mode.
  final bool isManualFormOpen;

  /// Whether initial vault hydration has completed at least once.
  final bool hasHydrated;

  /// Most recent structured diagnostic error, if any.
  final OpenfinError? lastError;

  /// Returns `true` when an encrypted [WireguardTunnelProfile] is configured.
  bool get hasStoredProfile => storedProfile != null;

  /// Returns `true` only when the WireGuard tunnel has verified a real
  /// cryptographic peer handshake and the loopback capability bridge is active.
  bool get isTunnelConnected => telemetry.hasVerifiedConnection;

  /// Returns `true` whenever [effectiveMode] is [NetworkTransportMode.vpn] and
  /// outbound connector/image/player requests must fail closed (`0` direct
  /// network packets).
  bool get isFailClosedGateBlocking =>
      effectiveMode == NetworkTransportMode.vpn && !isTunnelConnected;

  /// Returns `true` when [effectiveMode] is [NetworkTransportMode.vpn] and no
  /// WireGuard profile has been configured yet.
  bool get isVpnSetupRequired =>
      effectiveMode == NetworkTransportMode.vpn &&
      storedProfile == null &&
      telemetry.status != WireguardConnectionStatus.vaultError;

  /// Returns `true` when [effectiveMode] is [NetworkTransportMode.vpn], a
  /// profile is configured (or vault errored), and the tunnel is not connected.
  bool get isVpnDisconnected =>
      effectiveMode == NetworkTransportMode.vpn &&
      !isVpnSetupRequired &&
      !isTunnelConnected;

  /// Parsed `AllowedIPs` CIDR blocks from [storedProfile], or empty when
  /// unconfigured.
  List<IpCidrBlock> get allowedIpBlocks =>
      storedProfile?.parsedAllowedIpBlocks ?? const <IpCidrBlock>[];

  /// Whether [storedProfile] configures at least one tunnel-internal DNS server
  /// under `[Interface] DNS`.
  bool get hasTunnelDns => storedProfile?.hasTunnelDns ?? false;

  /// Resolves the fail-closed wire base URL for [slot] and [logicalServerUrl],
  /// returning `null` whenever VPN mode is active without a verified peer
  /// handshake and registered origin allowlist entry.
  String? resolveWireBaseUrl({
    required VpnOriginSlot slot,
    required String? logicalServerUrl,
  }) {
    return NetworkTransportEndpointResolver.resolveWireBaseUrl(
      effectiveMode: effectiveMode,
      slot: slot,
      logicalServerUrl: logicalServerUrl,
      telemetry: telemetry,
      allowedIpBlocks: allowedIpBlocks,
    );
  }

  /// Returns a copy of this state with any supplied fields replaced.
  NetworkTransportViewState copyWith({
    NetworkTransportMode? persistedMode,
    NetworkTransportMode? effectiveMode,
    bool? isWireguardCapabilityEnabled,
    WireguardTunnelProfile? storedProfile,
    bool clearStoredProfile = false,
    WireguardTunnelTelemetry? telemetry,
    bool? isActionInFlight,
    bool? isEditingProfile,
    bool? isManualFormOpen,
    bool? hasHydrated,
    OpenfinError? lastError,
    bool clearError = false,
  }) {
    return NetworkTransportViewState(
      persistedMode: persistedMode ?? this.persistedMode,
      effectiveMode: effectiveMode ?? this.effectiveMode,
      isWireguardCapabilityEnabled:
          isWireguardCapabilityEnabled ?? this.isWireguardCapabilityEnabled,
      storedProfile: clearStoredProfile
          ? null
          : (storedProfile ?? this.storedProfile),
      telemetry: telemetry ?? this.telemetry,
      isActionInFlight: isActionInFlight ?? this.isActionInFlight,
      isEditingProfile: isEditingProfile ?? this.isEditingProfile,
      isManualFormOpen: isManualFormOpen ?? this.isManualFormOpen,
      hasHydrated: hasHydrated ?? this.hasHydrated,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is NetworkTransportViewState &&
        other.persistedMode == persistedMode &&
        other.effectiveMode == effectiveMode &&
        other.isWireguardCapabilityEnabled == isWireguardCapabilityEnabled &&
        other.storedProfile == storedProfile &&
        other.telemetry == telemetry &&
        other.isActionInFlight == isActionInFlight &&
        other.isEditingProfile == isEditingProfile &&
        other.isManualFormOpen == isManualFormOpen &&
        other.hasHydrated == hasHydrated &&
        other.lastError == lastError;
  }

  @override
  int get hashCode => Object.hash(
    persistedMode,
    effectiveMode,
    isWireguardCapabilityEnabled,
    storedProfile,
    telemetry,
    isActionInFlight,
    isEditingProfile,
    isManualFormOpen,
    hasHydrated,
    lastError,
  );
}
