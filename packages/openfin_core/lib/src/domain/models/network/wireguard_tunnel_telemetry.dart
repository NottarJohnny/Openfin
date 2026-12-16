import 'package:meta/meta.dart';

import '../../results/openfin_error.dart';
import '../credentials/openfin_server_url_validator.dart';
import 'vpn_origin_slot.dart';
import 'wireguard_connection_status.dart';

/// Immutable runtime telemetry and connection snapshot emitted by
/// `WireguardTunnelService`.
///
/// ### Security Invariant
/// - [toString] redacts any `/t/<64-hex-token>` capability prefix inside
///   [loopbackBridgeBaseUrl] so diagnostic logs never expose live loopback
///   session tokens.
@immutable
final class WireguardTunnelTelemetry {
  /// Creates an immutable [WireguardTunnelTelemetry] snapshot.
  WireguardTunnelTelemetry({
    required this.status,
    this.profileName,
    this.peerEndpoint,
    Iterable<String> clientTunnelAddresses = const <String>[],
    this.lastHandshakeAtUtc,
    this.rxBytes = 0,
    this.txBytes = 0,
    this.loopbackBridgeBaseUrl,
    Map<VpnOriginSlot, String> registeredOriginsBySlot =
        const <VpnOriginSlot, String>{},
    this.lastError,
  }) : clientTunnelAddresses = List<String>.unmodifiable(clientTunnelAddresses),
       registeredOriginsBySlot = Map<VpnOriginSlot, String>.unmodifiable(
         registeredOriginsBySlot,
       );

  /// Default unconfigured telemetry snapshot before a profile is stored.
  static final WireguardTunnelTelemetry unconfigured = WireguardTunnelTelemetry(
    status: WireguardConnectionStatus.unconfigured,
  );

  /// Current connection lifecycle state of the WireGuard tunnel.
  final WireguardConnectionStatus status;

  /// Display name of the active or configured WireGuard profile, if any.
  final String? profileName;

  /// UDP `host:port` endpoint of the remote WireGuard peer, if configured.
  final String? peerEndpoint;

  /// Configured client tunnel IPv4/IPv6 CIDR addresses (`[Interface] Address`).
  final List<String> clientTunnelAddresses;

  /// UTC timestamp of the latest verified `Noise_IKpsk2` cryptographic
  /// handshake (`null` until a real peer handshake succeeds).
  final DateTime? lastHandshakeAtUtc;

  /// Cumulative bytes received from the WireGuard peer since tunnel start.
  final int rxBytes;

  /// Cumulative bytes transmitted to the WireGuard peer since tunnel start.
  final int txBytes;

  /// Authenticated loopback capability-bridge root URL
  /// (`http://127.0.0.1:<port>/t/<64-hex-token>`) while [status] is
  /// [WireguardConnectionStatus.connected]; `null` otherwise.
  final String? loopbackBridgeBaseUrl;

  /// Canonical upstream `scheme://host[:port]` origins currently allowlisted on
  /// the loopback capability bridge, keyed by [VpnOriginSlot].
  final Map<VpnOriginSlot, String> registeredOriginsBySlot;

  /// Optional structured error recorded when the latest handshake, vault read,
  /// or tunnel operation failed.
  final OpenfinError? lastError;

  /// Returns `true` only when [status] is [WireguardConnectionStatus.connected],
  /// a real peer handshake has been verified ([lastHandshakeAtUtc] is non-null),
  /// and the loopback capability bridge is listening ([loopbackBridgeBaseUrl]
  /// is non-null).
  bool get hasVerifiedConnection =>
      status == WireguardConnectionStatus.connected &&
      lastHandshakeAtUtc != null &&
      loopbackBridgeBaseUrl != null;

  /// Returns a copy of this telemetry snapshot with any provided fields
  /// replaced.
  WireguardTunnelTelemetry copyWith({
    WireguardConnectionStatus? status,
    String? profileName,
    bool clearProfileName = false,
    String? peerEndpoint,
    bool clearPeerEndpoint = false,
    Iterable<String>? clientTunnelAddresses,
    DateTime? lastHandshakeAtUtc,
    bool clearLastHandshake = false,
    int? rxBytes,
    int? txBytes,
    String? loopbackBridgeBaseUrl,
    bool clearLoopbackBridgeBaseUrl = false,
    Map<VpnOriginSlot, String>? registeredOriginsBySlot,
    OpenfinError? lastError,
    bool clearLastError = false,
  }) {
    return WireguardTunnelTelemetry(
      status: status ?? this.status,
      profileName: clearProfileName ? null : (profileName ?? this.profileName),
      peerEndpoint: clearPeerEndpoint
          ? null
          : (peerEndpoint ?? this.peerEndpoint),
      clientTunnelAddresses:
          clientTunnelAddresses ?? this.clientTunnelAddresses,
      lastHandshakeAtUtc: clearLastHandshake
          ? null
          : (lastHandshakeAtUtc ?? this.lastHandshakeAtUtc),
      rxBytes: rxBytes ?? this.rxBytes,
      txBytes: txBytes ?? this.txBytes,
      loopbackBridgeBaseUrl: clearLoopbackBridgeBaseUrl
          ? null
          : (loopbackBridgeBaseUrl ?? this.loopbackBridgeBaseUrl),
      registeredOriginsBySlot:
          registeredOriginsBySlot ?? this.registeredOriginsBySlot,
      lastError: clearLastError ? null : (lastError ?? this.lastError),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! WireguardTunnelTelemetry ||
        other.status != status ||
        other.profileName != profileName ||
        other.peerEndpoint != peerEndpoint ||
        other.lastHandshakeAtUtc != lastHandshakeAtUtc ||
        other.rxBytes != rxBytes ||
        other.txBytes != txBytes ||
        other.loopbackBridgeBaseUrl != loopbackBridgeBaseUrl ||
        other.lastError != lastError ||
        other.clientTunnelAddresses.length != clientTunnelAddresses.length ||
        other.registeredOriginsBySlot.length !=
            registeredOriginsBySlot.length) {
      return false;
    }
    for (int index = 0; index < clientTunnelAddresses.length; index++) {
      if (other.clientTunnelAddresses[index] != clientTunnelAddresses[index]) {
        return false;
      }
    }
    for (final MapEntry<VpnOriginSlot, String> entry
        in registeredOriginsBySlot.entries) {
      if (other.registeredOriginsBySlot[entry.key] != entry.value) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    status,
    profileName,
    peerEndpoint,
    Object.hashAll(clientTunnelAddresses),
    lastHandshakeAtUtc,
    rxBytes,
    txBytes,
    loopbackBridgeBaseUrl,
    Object.hashAll(
      registeredOriginsBySlot.entries.map(
        (MapEntry<VpnOriginSlot, String> entry) =>
            Object.hash(entry.key, entry.value),
      ),
    ),
    lastError,
  );

  @override
  String toString() {
    final String redactedBridgeUrl = loopbackBridgeBaseUrl == null
        ? 'null'
        : OpenfinServerUrlValidator.redactLoopbackBridgeToken(
            loopbackBridgeBaseUrl!,
          );
    return 'WireguardTunnelTelemetry('
        'status: $status, '
        'profileName: $profileName, '
        'peerEndpoint: $peerEndpoint, '
        'clientTunnelAddresses: $clientTunnelAddresses, '
        'lastHandshakeAtUtc: $lastHandshakeAtUtc, '
        'rxBytes: $rxBytes, '
        'txBytes: $txBytes, '
        'loopbackBridgeBaseUrl: $redactedBridgeUrl, '
        'registeredOriginsBySlot: $registeredOriginsBySlot, '
        'lastError: $lastError'
        ')';
  }
}
