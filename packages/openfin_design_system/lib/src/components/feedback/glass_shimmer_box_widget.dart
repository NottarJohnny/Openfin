import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_radius.dart';
import 'glass_shimmer_animation_scope.dart';
import 'glass_shimmer_scope_widget.dart';

/// Zero-blur Glass shimmer placeholder box for loading skeletons across grids,
/// rails, and panels.
///
/// ### Accessibility & Performance Invariants
/// - Uses zero `BackdropFilter` layers so dozens of skeleton tiles animate at
///   60/120fps without exhausting Openfin's blur budget.
/// - Subscribes to an enclosing [GlassShimmerScopeWidget] via
///   [GlassShimmerAnimationScope] whenever present, allocating **zero** local
///   `AnimationController`s; falls back lazily to a single local controller
///   only when mounted standalone outside any scope.
/// - Respects `context.isReducedMotionActive`: stops the shimmer animation and
///   renders a calm static placeholder whenever reduced motion is enabled.
/// - Respects `context.isReducedTransparencyActive`: increases contrast subtly
///   so placeholders remain clear on opaque frosted surfaces.
final class GlassShimmerBoxWidget extends StatefulWidget {
  /// Creates a [GlassShimmerBoxWidget].
  const GlassShimmerBoxWidget({
    this.width,
    this.height,
    this.borderRadius = OpenfinRadius.small,
    super.key,
  });

  /// Base placeholder alpha in standard translucent Glass mode.
  static const double _standardBaseAlpha = 0.12;

  /// Peak highlight alpha in standard translucent Glass mode.
  static const double _standardHighlightAlpha = 0.24;

  /// Base placeholder alpha in Reduced Transparency mode.
  static const double _reducedTransparencyBaseAlpha = 0.18;

  /// Peak highlight alpha in Reduced Transparency mode.
  static const double _reducedTransparencyHighlightAlpha = 0.28;

  /// Optional explicit width in logical pixels.
  final double? width;

  /// Optional explicit height in logical pixels.
  final double? height;

  /// Corner radius clipping the shimmer surface.
  final BorderRadius borderRadius;

  @override
  State<GlassShimmerBoxWidget> createState() => _GlassShimmerBoxWidgetState();
}

final class _GlassShimmerBoxWidgetState extends State<GlassShimmerBoxWidget>
    with SingleTickerProviderStateMixin {
  AnimationController? _localShimmerController;
  Animation<double>? _sharedShimmerAnimation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final Animation<double>? sharedAnimation =
        GlassShimmerAnimationScope.maybeOf(context);
    final bool isReducedMotionActive = context.isReducedMotionActive;
    _sharedShimmerAnimation = sharedAnimation;

    // WHY: When a parent `GlassShimmerScopeWidget` supplies a shared animation
    // (or when Reduced Motion is active), dispose any local controller so
    // loading grids never keep dozens of redundant tickers alive.
    if (sharedAnimation != null || isReducedMotionActive) {
      _disposeLocalController();
      return;
    }

    final AnimationController controller = _localShimmerController ??=
        AnimationController(
          vsync: this,
          duration: GlassShimmerScopeWidget.shimmerCycleDuration,
        );
    if (!controller.isAnimating) {
      controller.repeat(reverse: true);
    }
  }

  void _disposeLocalController() {
    _localShimmerController?.dispose();
    _localShimmerController = null;
  }

  @override
  void dispose() {
    _disposeLocalController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isReducedMotionActive = context.isReducedMotionActive;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;
    final double baseAlpha = isReducedTransparencyActive
        ? GlassShimmerBoxWidget._reducedTransparencyBaseAlpha
        : GlassShimmerBoxWidget._standardBaseAlpha;
    final double highlightAlpha = isReducedTransparencyActive
        ? GlassShimmerBoxWidget._reducedTransparencyHighlightAlpha
        : GlassShimmerBoxWidget._standardHighlightAlpha;
    final Animation<double>? activeAnimation =
        _sharedShimmerAnimation ?? _localShimmerController;

    if (isReducedMotionActive || activeAnimation == null) {
      return ExcludeSemantics(
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.onSurface.withValues(alpha: baseAlpha),
              borderRadius: widget.borderRadius,
            ),
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: activeAnimation,
        builder: (BuildContext animatedContext, Widget? child) {
          final double currentAlpha =
              baseAlpha +
              ((highlightAlpha - baseAlpha) * activeAnimation.value);
          return SizedBox(
            width: widget.width,
            height: widget.height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withValues(alpha: currentAlpha),
                borderRadius: widget.borderRadius,
              ),
            ),
          );
        },
      ),
    );
  }
}
