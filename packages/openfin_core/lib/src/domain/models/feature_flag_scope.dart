/// Architectural granularity controlled by a `FeatureFlagDefinition`.
enum FeatureFlagScope {
  /// Level-1 page module contributing a route and optional Floating Glass Dock
  /// destination.
  module,

  /// Level-2 independent UI section injected into a named `UiSlotIds` slot.
  section,

  /// Fine-grained runtime capability not directly bound to a page or slot.
  capability,
}
