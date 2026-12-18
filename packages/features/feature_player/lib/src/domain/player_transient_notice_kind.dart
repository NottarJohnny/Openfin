/// Categorized non-fatal transient notices surfaced in the video player HUD
/// during dynamic quality/version switching and remote video casting.
enum PlayerTransientNoticeKind {
  /// A requested quality preset switch failed (network, server `5xx`, or
  /// engine open failure) and playback rolled back to the previous stream.
  qualitySwitchFailedRolledBack,

  /// A requested physical version switch failed and playback rolled back to
  /// the previous stream.
  versionSwitchFailedRolledBack,

  /// Jellyfin rejected transcoding with HTTP `403 Forbidden` (account lacks
  /// transcoding permission) and playback rolled back to the previous stream.
  transcodingNotPermittedRolledBack,

  /// The user switched to a physical version whose native resolution/bitrate
  /// is lower than the previously active manual quality cap, so quality was
  /// automatically reset to `Auto (Original)`.
  qualityResetToAutoForVersion,

  /// Connecting to the selected Cast receiver failed; local playback remains
  /// active.
  castConnectionFailed,

  /// Loading the Jellyfin stream onto the Cast receiver failed; playback
  /// resumed locally.
  castMediaLoadFailed,

  /// Active Cast session disconnected unexpectedly; playback resumed locally at
  /// the last remote position.
  castDisconnectedResumedLocally,

  /// Local network discovery permission was denied by the host OS.
  castPermissionDenied,

  /// `player.feature.cast` was disabled live while casting; Cast disconnected
  /// cleanly and playback resumed locally.
  castDisabledResumedLocally,

  /// User tapped Cast while `VPN (WireGuard)` mode is active; explains why LAN
  /// Chromecast / AirPlay receivers cannot reach device-local private WireGuard
  /// streams.
  castUnavailableInVpnMode,

  /// User switched transport `Web → VPN` while an active Cast session was
  /// running; Cast disconnected cleanly and playback resumed locally.
  castDisconnectedForVpnMode,
}
