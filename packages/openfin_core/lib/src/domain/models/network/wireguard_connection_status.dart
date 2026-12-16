/// Lifecycle connection state of Openfin's isolated userspace WireGuard tunnel.
enum WireguardConnectionStatus {
  /// No WireGuard profile is currently saved in `SecureKeyValueStore`.
  unconfigured,

  /// A valid WireGuard profile exists in the vault, but the tunnel is stopped.
  disconnected,

  /// Userspace `wireguard-go` + `gVisor netstack` is initializing and awaiting
  /// verification of a cryptographic `Noise_IKpsk2` peer handshake.
  connecting,

  /// Active tunnel is rebinding its UDP socket and re-verifying the peer
  /// handshake following app resume or Wi-Fi/cellular roaming.
  reconnecting,

  /// Cryptographic `Noise_IKpsk2` handshake (`lastHandshakeTime > 0`) succeeded
  /// and the `127.0.0.1` loopback capability bridge is ready for server traffic.
  connected,

  /// Local interface initialized, but the peer failed to complete a
  /// `Noise_IKpsk2` handshake within the bounded connection timeout.
  handshakeFailed,

  /// Reading or decoding the encrypted WireGuard profile from
  /// `SecureKeyValueStore` failed (locked OS keyring or corrupted ciphertext).
  vaultError;

  /// Returns `true` only when a verified peer handshake has completed and
  /// tunnel traffic may flow.
  bool get isConnected => this == WireguardConnectionStatus.connected;

  /// Returns `true` while an asynchronous connect or reconnect handshake check
  /// is in progress.
  bool get isConnectingOrReconnecting =>
      this == WireguardConnectionStatus.connecting ||
      this == WireguardConnectionStatus.reconnecting;
}
