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

  /// User tapped Cast while `VPN (WireGuard)` mode is active and
  /// `player.feature.cast_vpn_relay` is disabled.
  castUnavailableInVpnMode,

  /// User switched transport `Web → VPN` while an active Cast session was
  /// running (legacy alias preserved for compatibility).
  castDisconnectedForVpnMode,

  /// `player.feature.cast_vpn_relay` was disabled live while casting over VPN;
  /// Cast disconnected cleanly, LAN relay stopped, and playback resumed locally.
  castVpnRelayDisabledResumedLocally,

  /// User switched network transport (`VPN ↔ Web`) while an active Cast session
  /// was running; Cast disconnected cleanly, relay stopped, and playback
  /// resumed locally.
  castDisconnectedForTransportSwitch,

  /// No private RFC 1918 Wi-Fi/LAN IPv4 address was available on the device
  /// (for example cellular-only connection); local playback continues.
  castVpnRelayNoLocalNetwork,

  /// Embedded LAN Cast relay is unavailable in the current native build;
  /// local playback continues.
  castVpnRelayUnavailable,

  /// Embedded LAN Cast relay failed to start or was interrupted mid-cast;
  /// playback resumed locally.
  castVpnRelayStartFailed,
}
