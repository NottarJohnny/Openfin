import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_focus_tokens.dart';
import '../../tokens/openfin_motion.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';

/// Single source of truth for Openfin's zero-blur 10-foot D-Pad and keyboard
/// focus indicator across all interactive Glass buttons, tiles, chips, cards,
/// pills, and navigation rail destinations.
///
/// ### Design, Performance & Accessibility Invariants
/// - **Zero `BackdropFilter`**: renders only a lightweight foreground
///   `colorScheme.primary` luminous ring (`OpenfinSpacing.focusRingWidth`) and
///   an optional outer glow shadow, consuming zero GPU blur budget.
/// - **Zero duplicate focus stops**: observes descendant focus state via
///   `Focus(canRequestFocus: false, skipTraversal: true)` so the wrapped
///   `InkWell` or interactive control remains the single focus stop.
/// - **Reduced Motion**: suppresses scale elevation (`scale == 1.0`) and snaps
///   transitions to `OpenfinMotion.instant` while preserving the crisp focus
///   ring.
/// - **Reduced Transparency**: omits the translucent outer glow shadow while
///   keeping a high-contrast opaque `colorScheme.primary` border.
/// - **Mobile Touch Safety**: guards `Scrollable.ensureVisible` and focus ring
///   visibility so finger taps on mobile touch screens never trigger scroll
///   jumps or leave lingering D-Pad focus rings, while TV (`isTvFormFactor`)
///   and Bluetooth keyboards (`FocusHighlightMode.traditional`) always display
///   full focus feedback.
final class GlassFocusFrameWidget extends StatefulWidget {
  /// Creates a [GlassFocusFrameWidget].
  const GlassFocusFrameWidget({
    required this.child,
    this.borderRadius = OpenfinRadius.medium,
    this.shape = BoxShape.rectangle,
    this.enableScale = false,
    this.focusScale = OpenfinFocusTokens.defaultFocusScale,
    this.ensureVisibleOnFocus = true,
    this.ensureVisibleAlignment = OpenfinFocusTokens.ensureVisibleAlignment,
    this.focusColorOverride,
    this.onFocusChange,
    super.key,
  });

  /// Interactive child subtree (typically containing an `InkWell` or `Focus`).
  final Widget child;

  /// Corner radius of the luminous focus border when [shape] is
  /// [BoxShape.rectangle].
  final BorderRadius borderRadius;

  /// Geometry of the focus border (`rectangle` for cards/tiles/pills, `circle`
  /// for circular icon buttons).
  final BoxShape shape;

  /// Enables subtle focus scale lift when `true` and OS Reduced Motion is off.
  final bool enableScale;

  /// Scale multiplier applied when focused and [enableScale] is `true`.
  final double focusScale;

  /// Scrolls ancestor [Scrollable] viewports smoothly to keep this control
  /// visible when focused via D-Pad or keyboard navigation.
  final bool ensureVisibleOnFocus;

  /// Target viewport alignment (`0.0..1.0`) passed to
  /// `Scrollable.ensureVisible`.
  final double ensureVisibleAlignment;

  /// Optional custom ring/glow color overriding `colorScheme.primary`.
  final Color? focusColorOverride;

  /// Optional callback notified whenever descendant focus state changes.
  final ValueChanged<bool>? onFocusChange;

  @override
  State<GlassFocusFrameWidget> createState() => _GlassFocusFrameWidgetState();
}

final class _GlassFocusFrameWidgetState extends State<GlassFocusFrameWidget> {
  bool _hasFocus = false;
  late FocusHighlightMode _highlightMode;

  @override
  void initState() {
    super.initState();
    _highlightMode = FocusManager.instance.highlightMode;
    FocusManager.instance.addHighlightModeListener(_handleHighlightModeChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(
      _handleHighlightModeChanged,
    );
    super.dispose();
  }

  void _handleHighlightModeChanged(FocusHighlightMode nextMode) {
    if (!mounted || _highlightMode == nextMode) {
      return;
    }
    setState(() {
      _highlightMode = nextMode;
    });
  }

  void _handleFocusChange(bool isFocused) {
    if (_hasFocus != isFocused) {
      setState(() {
        _hasFocus = isFocused;
      });
    }
    widget.onFocusChange?.call(isFocused);

    // WHY: Guard `Scrollable.ensureVisible` to TV form factor or traditional
    // keyboard/D-Pad highlight mode so mobile touch taps never trigger sudden
    // list recentering jumps.
    final bool shouldEnsureVisible =
        isFocused &&
        widget.ensureVisibleOnFocus &&
        (context.isTvFormFactor ||
            _highlightMode == FocusHighlightMode.traditional);
    if (!shouldEnsureVisible) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_hasFocus) {
        return;
      }
      if (Scrollable.maybeOf(context) == null) {
        return;
      }
      final Duration scrollDuration = context.isReducedMotionActive
          ? OpenfinMotion.instant
          : OpenfinFocusTokens.ensureVisibleDuration;
      unawaited(
        Scrollable.ensureVisible(
          context,
          alignment: widget.ensureVisibleAlignment,
          duration: scrollDuration,
          curve: OpenfinMotion.standardCurve,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isReducedMotionActive = context.isReducedMotionActive;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;
    final bool isFocusVisualVisible =
        _hasFocus &&
        (context.isTvFormFactor ||
            _highlightMode == FocusHighlightMode.traditional);

    final Color focusColor = widget.focusColorOverride ?? colorScheme.primary;
    final Duration transitionDuration = isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.focusTransition;

    // WHY: Reduced Motion suppresses scale lift while preserving the crisp
    // primary luminous focus ring so keyboard and D-Pad position stays
    // unmistakable for motion-sensitive users.
    final double targetScale =
        isFocusVisualVisible && widget.enableScale && !isReducedMotionActive
        ? widget.focusScale
        : 1.0;

    final BorderRadius? effectiveBorderRadius = widget.shape == BoxShape.circle
        ? null
        : widget.borderRadius;

    final BoxDecoration backgroundGlowDecoration = BoxDecoration(
      shape: widget.shape,
      borderRadius: effectiveBorderRadius,
      boxShadow: isFocusVisualVisible && !isReducedTransparencyActive
          ? <BoxShadow>[
              BoxShadow(
                color: focusColor.withValues(
                  alpha: OpenfinFocusTokens.focusGlowAlpha,
                ),
                blurRadius: OpenfinFocusTokens.focusGlowBlurRadius,
                spreadRadius: OpenfinFocusTokens.focusGlowSpreadRadius,
              ),
            ]
          : null,
    );

    final BoxDecoration foregroundRingDecoration = BoxDecoration(
      shape: widget.shape,
      borderRadius: effectiveBorderRadius,
      border: isFocusVisualVisible
          ? Border.all(color: focusColor, width: OpenfinSpacing.focusRingWidth)
          : null,
    );

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: _handleFocusChange,
      child: AnimatedScale(
        scale: targetScale,
        duration: transitionDuration,
        curve: OpenfinMotion.standardCurve,
        child: DecoratedBox(
          decoration: backgroundGlowDecoration,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: foregroundRingDecoration,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
