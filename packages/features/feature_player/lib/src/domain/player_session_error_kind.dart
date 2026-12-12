/// Categorizes fatal player session errors so `PlayerErrorRecoveryWidget`
/// renders the appropriate localized Glass recovery state and actions.
enum PlayerSessionErrorKind {
  /// No Jellyfin server is configured in Openfin Settings.
  unconfiguredServer,

  /// Persisted Jellyfin session token expired or lacks permission (`401`/`403`).
  sessionExpired,

  /// Jellyfin server is unreachable or timed out over the network.
  networkUnavailable,

  /// Stream negotiation or playback engine decoding failed after automatic HLS
  /// fallback.
  playbackFailed,
}
