/// Lifecycle phases for the Jellyfin Quick Connect modal pairing flow.
enum JellyfinQuickConnectPhase {
  /// No Quick Connect session is active.
  idle,

  /// Pre-flight checking server initialization and invoking
  /// `POST QuickConnect/Initiate`.
  initiating,

  /// Displaying the 6-digit pairing code and polling every 3 seconds for
  /// user approval.
  waitingForApproval,

  /// Exchanging the approved Quick Connect secret for passwordless
  /// `JellyfinSessionCredentials` and persisting them to the vault.
  authenticating,

  /// Quick Connect sign-in succeeded and Jellyfin is now connected.
  succeeded,

  /// 5-minute TTL elapsed or Jellyfin returned `404` for the pairing code.
  expired,

  /// Jellyfin reported Quick Connect disabled (`QuickConnect/Enabled == false`
  /// or `401`/`403`/`404` on initiation).
  disabledOnServer,

  /// Initiation, polling, VPN fail-closed gate, or vault write failed.
  error,
}
