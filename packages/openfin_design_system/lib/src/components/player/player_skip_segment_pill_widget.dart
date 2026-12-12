import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';

/// Floating Liquid Glass pill allowing one-tap skipping of active Jellyfin
/// `MediaSegments` (`Skip Intro`, `Skip Outro`, `Skip Recap`).
final class PlayerSkipSegmentPillWidget extends StatelessWidget {
  /// Creates a [PlayerSkipSegmentPillWidget].
  const PlayerSkipSegmentPillWidget({
    required this.label,
    required this.onPressed,
    super.key,
  });

  /// Localized skip action label (for example *"Skip Intro"*).
  final String label;

  /// Invoked when the user taps the skip pill.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return GlassSurfaceWidget(
      level: GlassSurfaceLevel.elevated,
      borderRadius: OpenfinRadius.pill,
      tintColor: colorScheme.primary,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          borderRadius: OpenfinRadius.pill,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OpenfinSpacing.medium,
              vertical: OpenfinSpacing.small,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.skip_next_rounded,
                  size: OpenfinSpacing.standardIconSize,
                  color: colorScheme.onSurface,
                ),
                const SizedBox(width: OpenfinSpacing.extraSmall),
                Text(
                  label,
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
