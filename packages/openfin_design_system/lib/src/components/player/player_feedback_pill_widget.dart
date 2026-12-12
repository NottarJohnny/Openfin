import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';
import 'player_hud_feedback_pill_data.dart';

/// Compact Liquid Glass pill displayed during transient player gestures
/// (accumulating `-10s` / `+10s` double-tap seek and pinch-to-zoom fit mode
/// confirmation) without revealing the full HUD.
final class PlayerFeedbackPillWidget extends StatelessWidget {
  /// Creates a [PlayerFeedbackPillWidget].
  const PlayerFeedbackPillWidget({required this.data, super.key});

  /// Immutable feedback pill payload.
  final PlayerHudFeedbackPillData data;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Align(
      alignment: data.alignment,
      child: Padding(
        padding: const EdgeInsets.all(OpenfinSpacing.extraLarge),
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.elevated,
          borderRadius: OpenfinRadius.pill,
          padding: const EdgeInsets.symmetric(
            horizontal: OpenfinSpacing.medium,
            vertical: OpenfinSpacing.small,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                data.icon,
                size: OpenfinSpacing.standardIconSize,
                color: colorScheme.onSurface,
              ),
              const SizedBox(width: OpenfinSpacing.extraSmall),
              Text(
                data.label,
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
