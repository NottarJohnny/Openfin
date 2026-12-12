import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';

/// Compact circular Glass **Mute / Unmute** toggle rendered inside
/// `MediaDetailAmbientHeaderWidget`.
///
/// ### GPU Blur Budget & Accessibility Invariants
/// - Strictly renders with `enableBlur: false` (**0 `BackdropFilter` layers**)
///   over live ambient video so the `<= 2` active blur-layer budget is never
///   exceeded.
/// - Enforces a minimum `44dp × 44dp` touch target (`OpenfinSpacing.minTouchTarget`)
///   and WCAG 2.1 AA contrast in both Dark and Light themes as well as Reduced
///   Transparency mode.
final class MediaDetailMuteToggleWidget extends StatelessWidget {
  /// Creates a [MediaDetailMuteToggleWidget].
  const MediaDetailMuteToggleWidget({
    required this.isMuted,
    required this.muteTooltip,
    required this.unmuteTooltip,
    required this.onPressed,
    super.key,
  });

  /// Whether the ambient trailer preview is currently muted.
  final bool isMuted;

  /// Localized tooltip announced when audio is unmuted (tapping mutes).
  final String muteTooltip;

  /// Localized tooltip announced when audio is muted (tapping unmutes).
  final String unmuteTooltip;

  /// Callback invoked when the user taps the toggle button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;
    final String effectiveTooltip = isMuted ? unmuteTooltip : muteTooltip;

    final Color surfaceFillColor = glassTheme.elevatedSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color effectiveIconColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(
          surfaceFillColor,
        );

    return Semantics(
      button: true,
      toggled: !isMuted,
      label: effectiveTooltip,
      child: Tooltip(
        message: effectiveTooltip,
        child: SizedBox(
          width: OpenfinSpacing.minimumTouchTarget,
          height: OpenfinSpacing.minimumTouchTarget,
          child: GlassSurfaceWidget(
            level: GlassSurfaceLevel.elevated,
            enableBlur: false,
            borderRadius: OpenfinRadius.pill,
            padding: EdgeInsets.zero,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onPressed,
                customBorder: const CircleBorder(),
                child: Center(
                  child: Icon(
                    isMuted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    size: OpenfinSpacing.standardIconSize,
                    color: effectiveIconColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
