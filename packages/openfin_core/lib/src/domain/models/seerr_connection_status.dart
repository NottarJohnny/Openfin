/// Live runtime lifecycle status of the Seerr server integration.
enum SeerrConnectionStatus {
  /// No Seerr server session is currently configured in the credentials vault.
  unconfigured,

  /// A sign-in, startup restoration, or connection test is currently in flight.
  connecting,

  /// An authenticated Seerr session is active and verified against the server.
  connected,

  /// A persisted Seerr session was rejected with `401 Unauthorized` and
  /// requires user re-authentication.
  sessionExpired,

  /// A persisted Seerr session exists, but the server is currently unreachable
  /// (network, DNS, timeout, or TLS failure).
  offline,

  /// Reading or decoding the Seerr entry from the OS encrypted keyring failed
  /// and requires user recovery without cleartext fallback.
  vaultError,
}
