/// Categorized non-fatal transient notices surfaced in the video player HUD
/// during dynamic quality or physical version switching.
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
}
