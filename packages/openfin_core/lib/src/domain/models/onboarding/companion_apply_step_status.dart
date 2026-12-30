/// Live execution status of a single Phone Companion Apply & Connect step.
enum CompanionApplyStepStatus {
  /// Step is queued and has not started yet.
  pending('pending'),

  /// Step is currently running (e.g., handshake verification or sign-in).
  inProgress('in_progress'),

  /// Step succeeded completely (connected and persisted to encrypted vault).
  succeeded('succeeded'),

  /// Server URLs were validated and staged in memory, awaiting user sign-in
  /// (e.g., Jellyfin Quick Connect or Seerr credentials).
  stagedAwaitingSignIn('staged_awaiting_sign_in'),

  /// Step was intentionally skipped (e.g., fail-closed VPN gate blocked auth
  /// because WireGuard handshake failed).
  skipped('skipped'),

  /// Step failed with a structured localized error.
  failed('failed');

  const CompanionApplyStepStatus(this.wireValue);

  /// Stable JSON key serialized into `GET /pair/<TOKEN>/status`.
  final String wireValue;
}
