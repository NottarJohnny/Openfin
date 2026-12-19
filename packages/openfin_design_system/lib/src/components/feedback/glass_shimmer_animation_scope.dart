import 'package:material_ui/material_ui.dart';

/// [InheritedWidget] distributing a single shared shimmer [animation] down a
/// skeleton subtree so descendant `GlassShimmerBoxWidget` instances synchronize
/// on one `AnimationController` instead of allocating per-box tickers.
///
/// Consumed internally by `GlassShimmerBoxWidget` and hosted by
/// `GlassShimmerScopeWidget`.
final class GlassShimmerAnimationScope extends InheritedWidget {
  /// Creates a [GlassShimmerAnimationScope] exposing [animation] to [child].
  const GlassShimmerAnimationScope({
    required this.animation,
    required super.child,
    super.key,
  });

  /// Shared normalized (`0.0`–`1.0`) shimmer pulse animation driven by an
  /// enclosing `GlassShimmerScopeWidget`.
  final Animation<double> animation;

  /// Returns the nearest ancestor [GlassShimmerAnimationScope.animation], or
  /// `null` when no enclosing shimmer scope is present.
  static Animation<double>? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<GlassShimmerAnimationScope>()
        ?.animation;
  }

  @override
  bool updateShouldNotify(covariant GlassShimmerAnimationScope oldWidget) {
    return oldWidget.animation != animation;
  }
}
