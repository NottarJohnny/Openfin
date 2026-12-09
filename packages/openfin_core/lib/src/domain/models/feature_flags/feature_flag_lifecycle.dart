/// Lifecycle classification of a `FeatureFlagDefinition` displayed in
/// Settings → Modules & Feature Flags.
enum FeatureFlagLifecycle {
  /// User-facing permanent module or section toggle intended to remain
  /// configurable long-term.
  permanent,

  /// Opt-in experimental or preview capability subject to review or graduation.
  experimental,
}
