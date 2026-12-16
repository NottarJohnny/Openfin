import 'package:meta/meta.dart';

/// Immutable telemetry snapshot returned by `WireguardNativeEngine` via UAPI
/// `IpcGet`.
@immutable
final class WireguardEngineStatsSnapshot {
  /// Creates an immutable [WireguardEngineStatsSnapshot].
  const WireguardEngineStatsSnapshot({
    required this.lastHandshakeEpochSeconds,
    required this.rxBytes,
    required this.txBytes,
  });

  /// Unix epoch timestamp (seconds) of the latest verified `Noise_IKpsk2`
  /// cryptographic peer handshake (`0` when no handshake has completed).
  final int lastHandshakeEpochSeconds;

  /// Cumulative bytes received from the remote WireGuard peer.
  final int rxBytes;

  /// Cumulative bytes transmitted to the remote WireGuard peer.
  final int txBytes;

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
        other.txBytes == txBytes;
  }

  @override
  int get hashCode => Object.hash(lastHandshakeEpochSeconds, rxBytes, txBytes);

  @override
  String toString() {
    return 'WireguardEngineStatsSnapshot('
        'lastHandshakeEpochSeconds: $lastHandshakeEpochSeconds, '
        'rxBytes: $rxBytes, '
        'txBytes: $txBytes'
        ')';
  }
}
