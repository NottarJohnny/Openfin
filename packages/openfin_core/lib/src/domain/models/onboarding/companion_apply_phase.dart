/// Overall lifecycle phase reported by the Phone Companion LAN status endpoint
/// (`GET /pair/<TOKEN>/status`).
enum CompanionApplyPhase {
  /// Waiting for the companion phone browser to submit a valid configuration.
  waitingForSubmission('waiting_for_submission'),

  /// Automated WireGuard → Jellyfin → Seerr pipeline is currently running.
  applying('applying'),

  /// Automated pipeline finished (full or partial success); server will shut
  /// down immediately after delivering this snapshot to the phone browser.
  completed('completed'),

  /// Session expired or was revoked before completion.
  expired('expired'),

  /// Pipeline failed fatally.
  failed('failed');

  const CompanionApplyPhase(this.wireValue);

  /// Stable JSON key serialized into `GET /pair/<TOKEN>/status`.
  final String wireValue;
}
