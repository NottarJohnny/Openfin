import 'package:material_ui/material_ui.dart';

import '../theme/openfin_theme_context_extension.dart';
import '../tokens/openfin_motion.dart';
import '../tokens/openfin_spacing.dart';

/// Animated TV overscan safe-area wrapper applying a 5% viewport inset
/// (`48dp` horizontal × `27dp` vertical on canonical `960×540dp` TV screens)
/// when [isOverscanEnabled] is `true`, and collapsing cleanly to `EdgeInsets.zero`
/// when toggled off live in Settings.
///
/// Automatically snaps instantly when OS Reduced Motion is active.
final class GlassTvOverscanFrameWidget extends StatelessWidget {
  /// Creates a [GlassTvOverscanFrameWidget].
  const GlassTvOverscanFrameWidget({
    required this.isOverscanEnabled,
    required this.child,
    this.horizontalInset = OpenfinSpacing.tvOverscanHorizontal,
    this.verticalInset = OpenfinSpacing.tvOverscanVertical,
    super.key,
  });

  /// Whether the TV overscan safe margin is currently applied.
  final bool isOverscanEnabled;

  /// Subtree wrapped inside the animated overscan safe area.
  final Widget child;

  /// Horizontal inset applied on both left and right edges when
  /// [isOverscanEnabled] is `true` (default `48dp`).
  final double horizontalInset;

  /// Vertical inset applied on both top and bottom edges when
  /// [isOverscanEnabled] is `true` (default `27dp`).
  final double verticalInset;

  @override
  Widget build(BuildContext context) {
    final Duration transitionDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.navigationRailTransition;

    return AnimatedPadding(
      duration: transitionDuration,
      curve: OpenfinMotion.standardCurve,
      padding: isOverscanEnabled
          ? EdgeInsets.symmetric(
              horizontal: horizontalInset,
              vertical: verticalInset,
            )
          : EdgeInsets.zero,
      child: child,
    );
  }
}
