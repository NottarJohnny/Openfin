/// Hierarchical Liquid Glass surface tiers controlling translucency, border
/// luminosity, elevation shadow, and GPU backdrop-blur allocation.
enum GlassSurfaceLevel {
  /// Lightweight zero-blur translucent surface reserved for scrolling cards,
  /// episode rows, inline chips, and nested panels inside an already-blurred
  /// Glass pane (`blurSigma == 0`).
  subtle,

  /// Primary structural Glass layer used for floating Master and Detail panes
  /// (`Layer 1` of the `<= 2` active `BackdropFilter` GPU budget).
  regular,

  /// Prominent Glass layer reserved for modals, sheets, and floating overlays
  /// requiring stronger separation above regular panes.
  elevated,

  /// High-clarity floating pill chrome reserved for the bottom
  /// `FloatingGlassDockWidget` (`Layer 2` of the GPU blur budget).
  dock,
}
