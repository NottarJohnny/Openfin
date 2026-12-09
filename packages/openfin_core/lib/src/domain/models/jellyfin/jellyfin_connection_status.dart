/// Live runtime lifecycle status of Openfin's Jellyfin server integration.
enum JellyfinConnectionStatus {
  /// No Jellyfin session is currently persisted in the encrypted vault.
  unconfigured,

  /// Openfin is probing, authenticating, or restoring a persisted Jellyfin
  /// session.
  connecting,

  /// Active Jellyfin session has been verified and is ready for media library
  /// operations.
  connected,

  /// Persisted Jellyfin access token was rejected with `401 Unauthorized` and
  /// requires user re-authentication.
  sessionExpired,

  /// Jellyfin server could not be reached due to network, DNS, timeout, or TLS
  /// certificate failure; persisted credentials remain intact for retry.
  offline,

  /// Host OS encrypted keyring could not be read/written or the stored
  /// Jellyfin record is corrupted.
  vaultError,
}
