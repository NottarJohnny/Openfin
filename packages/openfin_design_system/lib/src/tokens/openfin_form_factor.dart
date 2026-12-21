/// UI interaction form-factor class published by `OpenfinLayoutScope` inside
/// `openfin_design_system`.
///
/// Kept strictly decoupled from `openfin_core` so the design system has zero
/// internal Openfin dependencies while allowing shared scaffolds and widgets to
/// adapt focus visibility, media detail presentation, and D-Pad ergonomics
/// cleanly between touch devices and 10-foot televisions.
enum OpenfinFormFactor {
  /// Touch-first smartphone and tablet interaction model (default).
  touch,

  /// 10-foot living-room television interaction model driven by D-Pad remote.
  tv,
}
