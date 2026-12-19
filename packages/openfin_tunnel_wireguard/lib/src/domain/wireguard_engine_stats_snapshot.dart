import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable telemetry snapshot returned by `WireguardNativeEngine` via UAPI
/// `IpcGet`.
@immutable
final class WireguardEngineStatsSnapshot {
  /// Creates an immutable [WireguardEngineStatsSnapshot].
  const WireguardEngineStatsSnapshot({
    required this.lastHandshakeEpochSeconds,
    required this.rxBytes,
    required this.txBytes,
    this.nativeLoopbackBridgeBaseUrl,
  });

  /// Unix epoch timestamp (seconds) of the latest verified `Noise_IKpsk2`
  /// cryptographic peer handshake (`0` when no handshake has completed).
  final int lastHandshakeEpochSeconds;

  /// Cumulative bytes received from the remote WireGuard peer.
  final int rxBytes;

  /// Cumulative bytes transmitted to the remote WireGuard peer.
  final int txBytes;

  /// Optional capability-authenticated loopback base URL
  /// (`http://127.0.0.1:<port>/t/<64-hex-token>`) hosted directly by the native
  /// Go `openfin_wg_netstack` bridge when `supportsNativeLoopbackBridge` is
  /// `true`.
  final String? nativeLoopbackBridgeBaseUrl;

  /// Returns `true` only when a real cryptographic `Noise_IKpsk2` peer
  /// handshake has completed (`lastHandshakeEpochSeconds > 0`).
  bool get hasVerifiedHandshake => lastHandshakeEpochSeconds > 0;

  /// Converts [lastHandshakeEpochSeconds] into a UTC [DateTime], or `null` when
  /// no handshake has completed yet.
  DateTime? get lastHandshakeAtUtc => lastHandshakeEpochSeconds > 0
      ? DateTime.fromMillisecondsSinceEpoch(
          lastHandshakeEpochSeconds * 1000,
          isUtc: true,
        )
      : null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is WireguardEngineStatsSnapshot &&
        other.lastHandshakeEpochSeconds == lastHandshakeEpochSeconds &&
        other.rxBytes == rxBytes &&
        other.txBytes == txBytes &&
        other.nativeLoopbackBridgeBaseUrl == nativeLoopbackBridgeBaseUrl;
  }

  @override
  int get hashCode => Object.hash(
    lastHandshakeEpochSeconds,
    rxBytes,
    txBytes,
    nativeLoopbackBridgeBaseUrl,
  );

  @override
  String toString() {
    final String? redactedBridgeUrl = nativeLoopbackBridgeBaseUrl == null
        ? null
        : OpenfinServerUrlValidator.redactLoopbackBridgeToken(
            nativeLoopbackBridgeBaseUrl!,
          );
    return 'WireguardEngineStatsSnapshot('
        'lastHandshakeEpochSeconds: $lastHandshakeEpochSeconds, '
        'rxBytes: $rxBytes, '
        'txBytes: $txBytes, '
        'nativeLoopbackBridgeBaseUrl: $redactedBridgeUrl'
        ')';
  }
}
