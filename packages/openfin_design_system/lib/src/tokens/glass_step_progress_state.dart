/// Semantic execution states for a step row rendered inside
/// `GlassStepProgressRowWidget`.
enum GlassStepProgressState {
  /// Step is queued and has not started yet.
  pending,

  /// Step is actively running and displays an inline progress spinner.
  inProgress,

  /// Step completed successfully.
  success,

  /// Step finished with a non-fatal follow-up action required (for example,
  /// URL staged awaiting Quick Connect sign-in).
  warning,

  /// Step failed with an actionable error.
  error,

  /// Step was skipped intentionally (for example, fail-closed VPN gate).
  skipped,
}
