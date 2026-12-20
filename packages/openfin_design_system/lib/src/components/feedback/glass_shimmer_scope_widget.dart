import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import 'glass_shimmer_animation_scope.dart';

/// Reusable loading skeleton scope owning a single shared [AnimationController]
/// for all descendant `GlassShimmerBoxWidget` placeholders.
///
/// ### Performance & Accessibility Invariants
/// - Replaces dozens of per-box shimmer tickers (for example 48 in a poster
///   skeleton grid or 23 in a media detail skeleton) with **1** shared ticker
///   and isolates repaints inside a [RepaintBoundary].
/// - Automatically reuses an existing ancestor [GlassShimmerAnimationScope]
///   when nested (for example `MediaDetailSkeletonWidget` containing
///   `MediaDetailEpisodesSkeletonListWidget`), keeping the entire nested tree
///   on a single ticker.
/// - Honors `context.isReducedMotionActive`: stops the shared ticker whenever
///   reduced motion is enabled.
final class GlassShimmerScopeWidget extends StatefulWidget {
  /// Creates a [GlassShimmerScopeWidget] wrapping [child].
  const GlassShimmerScopeWidget({required this.child, super.key});

  /// Canonical duration of one complete shimmer sweep half-cycle.
  static const Duration shimmerCycleDuration = Duration(milliseconds: 1400);

  /// Loading skeleton subtree containing one or more `GlassShimmerBoxWidget`s.
  final Widget child;

  @override
  State<GlassShimmerScopeWidget> createState() =>
      _GlassShimmerScopeWidgetState();
}

final class _GlassShimmerScopeWidgetState extends State<GlassShimmerScopeWidget>
    with SingleTickerProviderStateMixin {
  AnimationController? _shimmerController;
  Animation<double>? _ancestorAnimation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final Animation<double>? ancestorAnimation =
        GlassShimmerAnimationScope.maybeOf(context);
    final bool isReducedMotionActive = context.isReducedMotionActive;
    _ancestorAnimation = ancestorAnimation;

    // WHY: When nested inside another `GlassShimmerScopeWidget`, reuse the
    // ancestor animation instead of allocating a second redundant ticker.
    if (ancestorAnimation != null) {
      _disposeLocalController();
      return;
    }

    if (isReducedMotionActive) {
      _disposeLocalController();
      return;
    }

    final AnimationController controller = _shimmerController ??=
        AnimationController(
          vsync: this,
          duration: GlassShimmerScopeWidget.shimmerCycleDuration,
        );
    if (!controller.isAnimating) {
      controller.repeat(reverse: true);
    }
  }

  void _disposeLocalController() {
    _shimmerController?.dispose();
    _shimmerController = null;
  }

  @override
  void dispose() {
    _disposeLocalController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // When an ancestor shimmer scope already owns the shared ticker, simply
    // pass through the child without adding redundant scope/boundary wrappers.
    if (_ancestorAnimation != null) {
      return widget.child;
    }

    final AnimationController? localController = _shimmerController;
    if (localController == null) {
      return RepaintBoundary(child: widget.child);
    }

    return RepaintBoundary(
      child: GlassShimmerAnimationScope(
        animation: localController,
        child: widget.child,
      ),
    );
  }
}
