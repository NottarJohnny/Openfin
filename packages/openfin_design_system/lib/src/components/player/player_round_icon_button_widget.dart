import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';

/// Reusable circular Liquid Glass icon button shared across every video player
/// HUD action (Back, Lock, PiP, Play/Pause, `-10s`/`+10s`, Quality, Audio,
/// Subtitles, and More `⋮`).
///
/// Uses `GlassSurfaceLevel.subtle` with `enableBlur: false` so mounting 10+
/// round HUD controls never consumes the `<= 2` `BackdropFilter` GPU budget
/// while maintaining crisp specular glass rims and full Reduced Transparency
/// compliance.
final class PlayerRoundIconButtonWidget extends StatelessWidget {
  /// Creates a [PlayerRoundIconButtonWidget].
  const PlayerRoundIconButtonWidget({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isActive = false,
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

  /// Icon displayed centered inside the circular button.
  final IconData icon;

  /// Localized accessibility label and hover/long-press tooltip.
  final String tooltip;

  /// Callback invoked when tapped.
  final VoidCallback? onPressed;

  /// Highlights the button rim and icon with the active primary accent color
  /// when `true` (for example, when its anchored popover is open).
  final bool isActive;

  /// Outer circular button diameter in logical pixels.
  final double diameter;

  /// Icon glyph size in logical pixels.
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color foregroundColor = isActive
        ? colorScheme.primary
        : colorScheme.onSurface;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: GlassSurfaceWidget(
            level: GlassSurfaceLevel.subtle,
            enableBlur: false,
            borderRadius: OpenfinRadius.pill,
            isSelected: isActive,
            tintColor: isActive ? colorScheme.primary : colorScheme.surface,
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
