/// Typed encrypted persistence key constants used exclusively with
/// `SecureKeyValueStore`.
///
/// These keys must never be passed to cleartext `LocalKeyValueStore` so server
/// access tokens and session credentials remain strictly isolated inside OS
/// encrypted keyrings.
abstract final class OpenfinSecureStorageKeys {
  /// Encrypted JSON record storing passwordless `JellyfinSessionCredentials`.
  static const String jellyfinSessionCredentials =
      'openfin.secure.jellyfin_session.v1';

  /// Encrypted JSON record storing passwordless `SeerrSessionCredentials`.
  static const String seerrSessionCredentials =
      'openfin.secure.seerr_session.v1';

  /// Encrypted JSON record storing `WireguardTunnelProfile` (`PrivateKey`,
  /// optional `PresharedKey`, `[Interface]`, and `[Peer]` parameters).
  static const String wireguardTunnelProfile =
      'openfin.secure.wireguard_profile.v1';
}
