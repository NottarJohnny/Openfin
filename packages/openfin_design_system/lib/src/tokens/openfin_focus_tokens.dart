/// Centralized 10-foot D-Pad focus elevation, luminous glow, and viewport
/// scroll-visibility tokens shared across all interactive Glass widgets.
abstract final class OpenfinFocusTokens {
  /// Subtle scale elevation (`1.04`) applied to focused media poster and
  /// spotlight cards when Reduced Motion is inactive.
  static const double defaultFocusScale = 1.04;

  /// Restrained scale elevation (`1.02`) available for focused compact controls
  /// that opt into scale feedback.
  static const double subtleFocusScale = 1.02;

  /// Opacity of the soft `colorScheme.primary` outer glow halo rendered around
  /// focused controls when Reduced Transparency is inactive.
  static const double focusGlowAlpha = 0.42;

  /// Blur radius (`14dp`) of the focused outer glow shadow.
  static const double focusGlowBlurRadius = 14.0;

  /// Spread radius (`1dp`) of the focused outer glow shadow.
  static const double focusGlowSpreadRadius = 1.0;

  /// Default viewport alignment (`0.5` — centered) used by
  /// `Scrollable.ensureVisible` when bringing a D-Pad-focused item into view
  /// so focused cards never clip against viewport edges.
  static const double ensureVisibleAlignment = 0.5;

  /// Smooth scroll duration (`180ms`) used by `Scrollable.ensureVisible` on
  /// D-Pad focus changes when Reduced Motion is inactive.
  static const Duration ensureVisibleDuration = Duration(milliseconds: 180);
}
