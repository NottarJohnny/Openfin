import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Smoothly fades out and unmounts the fullscreen player launch backdrop once
/// the first video frame is ready, while respecting OS Reduced Motion.
///
/// ### Transition Invariants
/// - When [isVisible] transitions `true -> false`:
///   - Under normal motion, animates opacity from `1.0` to `0.0` over
///     [OpenfinMotion.standard] (`220ms`) with [OpenfinMotion.standardCurve] and
///     unmounts [child] inside `AnimatedOpacity.onEnd`.
///   - Under Reduced Motion (`context.isReducedMotionActive`), unmounts
///     [child] immediately (`0ms`, [OpenfinMotion.instant]) with zero fade
///     animation.
/// - Wraps the fading layer in `IgnorePointer(ignoring: !isVisible)` so taps
///   reach the underlying player gestures/HUD immediately once dismissal
///   starts.
/// - When [isVisible] transitions back `false -> true` (for example on Next /
///   Previous Episode transitions or Retry after a fatal error), remounts
///   [child] immediately at full opacity.
final class PlayerLaunchBackdropTransitionWidget extends StatefulWidget {
  /// Creates a [PlayerLaunchBackdropTransitionWidget].
  const PlayerLaunchBackdropTransitionWidget({
    required this.isVisible,
    required this.child,
    super.key,
  });

  /// Whether the fullscreen launch backdrop overlay should currently be shown.
  final bool isVisible;

  /// Launch backdrop overlay widget rendered while visible or fading out.
  final Widget child;

  @override
  State<PlayerLaunchBackdropTransitionWidget> createState() =>
      _PlayerLaunchBackdropTransitionWidgetState();
}

final class _PlayerLaunchBackdropTransitionWidgetState
    extends State<PlayerLaunchBackdropTransitionWidget> {
  late bool _shouldMountChild;
  bool _isReducedMotionActive = false;

  @override
  void initState() {
    super.initState();
    _shouldMountChild = widget.isVisible;
  }

  @override
  void didUpdateWidget(
    covariant PlayerLaunchBackdropTransitionWidget oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible && !_shouldMountChild) {
      _shouldMountChild = true;
    } else if (!widget.isVisible && _isReducedMotionActive) {
      _shouldMountChild = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isReducedMotionActive = context.isReducedMotionActive;
    if (!widget.isVisible && _isReducedMotionActive) {
      _shouldMountChild = false;
    }
  }

  void _handleFadeCompleted() {
    if (!mounted || widget.isVisible) {
      return;
    }
    setState(() {
      _shouldMountChild = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isReducedMotionActive = context.isReducedMotionActive;
    final bool shouldRenderChild =
        _shouldMountChild && (widget.isVisible || !isReducedMotionActive);

    // WHY: When Reduced Motion is active, dismiss the launch overlay
    // instantaneously (`0ms`) without mounting an AnimatedOpacity fade-out.
    if (!shouldRenderChild) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      ignoring: !widget.isVisible,
      child: AnimatedOpacity(
        opacity: widget.isVisible ? 1.0 : 0.0,
        duration: isReducedMotionActive
            ? OpenfinMotion.instant
            : OpenfinMotion.standard,
        curve: OpenfinMotion.standardCurve,
        onEnd: _handleFadeCompleted,
        child: widget.child,
      ),
    );
  }
}
