import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';

/// Reusable circular Liquid Glass icon button shared across every video player
/// HUD action (Back, Lock, PiP, Play/Pause, `-10s`/`+10s`, Quality, Audio,
/// Subtitles, and More `⋮`) as well as modal sheets such as the Cast picker.
///
/// ### GPU Blur Budget Invariant
/// Defaults [enableBlur] to `false` so secondary HUD buttons and nested sheet
/// close controls render lightweight translucent Liquid Glass surfaces without
/// multiplying `BackdropFilter` layers. Pass `enableBlur: true` strictly on the
/// single primary hero Play/Pause button so the full HUD stays within Openfin's
/// `<= 2` active `BackdropFilter` budget (1 hero button + at most 1 open
/// anchored popover).
final class PlayerRoundIconButtonWidget extends StatelessWidget {
  /// Creates a [PlayerRoundIconButtonWidget].
  const PlayerRoundIconButtonWidget({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isActive = false,
    this.enableBlur = false,
    this.diameter = OpenfinSpacing.minimumTouchTarget,
    this.iconSize = OpenfinSpacing.standardIconSize,
    super.key,
  });

  /// Large optical diameter (`68dp`) for the primary centered Play/Pause
  /// button.
  static const double primaryCenterDiameter = 68.0;

  /// Large optical icon size (`34dp`) for the primary centered Play/Pause
  /// button.
  static const double primaryCenterIconSize = 34.0;

  /// Medium optical diameter (`52dp`) for the flanking `-10s` / `+10s` seek
  /// buttons.
  static const double seekControlDiameter = 52.0;

  /// Medium optical icon size (`26dp`) for the flanking `-10s` / `+10s` seek
  /// buttons.
  static const double seekControlIconSize = 26.0;

  /// Disabled icon foreground opacity when [onPressed] is `null`.
  static const double _disabledForegroundAlpha = 0.38;

  /// Icon displayed centered inside the circular button.
  final IconData icon;

  /// Localized accessibility label and hover/long-press tooltip.
  final String tooltip;

  /// Callback invoked when tapped.
  final VoidCallback? onPressed;

  /// Highlights the button rim and icon with the active primary accent color
  /// when `true` (for example, when its anchored popover is open).
  final bool isActive;

  /// Whether to apply a `BackdropFilter` blur layer behind this circular
  /// surface. Defaults to `false` to preserve Openfin's `<= 2` GPU blur budget.
  final bool enableBlur;

  /// Outer circular button diameter in logical pixels.
  final double diameter;

  /// Icon glyph size in logical pixels.
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isEnabled = onPressed != null;
    final Color foregroundColor = !isEnabled
        ? colorScheme.onSurface.withValues(alpha: _disabledForegroundAlpha)
        : isActive
        ? colorScheme.primary
        : colorScheme.onSurface;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: isEnabled,
        label: tooltip,
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: GlassSurfaceWidget(
            enableBlur: enableBlur,
            borderRadius: OpenfinRadius.pill,
            isSelected: isEnabled && isActive,
            tintColor: isEnabled && isActive
                ? colorScheme.primary
                : colorScheme.surface,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onPressed,
                customBorder: const CircleBorder(),
                child: Center(
                  child: Icon(icon, size: iconSize, color: foregroundColor),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
