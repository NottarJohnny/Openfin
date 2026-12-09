import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_radius.dart';

/// Zero-blur Glass shimmer placeholder box for loading skeletons across grids,
/// rails, and panels.
///
/// ### Accessibility & Performance Invariants
/// - Uses zero `BackdropFilter` layers so dozens of skeleton tiles animate at
///   60/120fps without exhausting Openfin's blur budget.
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

  /// Duration of one complete shimmer sweep cycle.
  static const Duration _shimmerCycleDuration = Duration(milliseconds: 1400);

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
  late final AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: GlassShimmerBoxWidget._shimmerCycleDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool isReducedMotionActive = context.isReducedMotionActive;
    if (isReducedMotionActive) {
      if (_shimmerController.isAnimating) {
        _shimmerController.stop();
      }
    } else if (!_shimmerController.isAnimating) {
      _shimmerController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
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

    if (isReducedMotionActive) {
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
        animation: _shimmerController,
        builder: (BuildContext animatedContext, Widget? child) {
          final double currentAlpha =
              baseAlpha +
              ((highlightAlpha - baseAlpha) * _shimmerController.value);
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
