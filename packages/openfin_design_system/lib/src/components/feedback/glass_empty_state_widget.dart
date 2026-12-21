import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_action_button_widget.dart';
import '../surfaces/glass_surface_widget.dart';

/// Reusable, zero-blur Glass empty-state component used for empty libraries,
/// unselected Detail panes, or unconfigured server integrations.
final class GlassEmptyStateWidget extends StatelessWidget {
  /// Creates a [GlassEmptyStateWidget].
  const GlassEmptyStateWidget({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onActionPressed,
    super.key,
  });

  /// Size of the circular Glass icon medallion above the empty-state title.
  static const double _iconMedallionSize = 56.0;

  /// Size of the empty-state glyph inside the medallion.
  static const double _emptyIconSize = 28.0;

  /// Maximum text column width so empty-state messages remain easy to scan on
  /// wide tablet and desktop panes.
  static const double _maxContentWidth = 360.0;

  /// Leading icon illustrating the empty or recovery state.
  final IconData icon;

  /// Localized empty-state heading.
  final String title;

  /// Localized explanatory body copy.
  final String message;

  /// Optional localized primary CTA label (rendered when [onActionPressed] is
  /// also supplied).
  final String? actionLabel;

  /// Optional callback invoked when the user taps the primary recovery action.
  final VoidCallback? onActionPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: Padding(
            padding: const EdgeInsets.all(OpenfinSpacing.large),
            child: GlassSurfaceWidget(
              level: GlassSurfaceLevel.subtle,
              enableBlur: false,
              borderRadius: OpenfinRadius.extraLarge,
              padding: const EdgeInsets.all(OpenfinSpacing.extraLarge),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  GlassSurfaceWidget(
                    level: GlassSurfaceLevel.subtle,
                    enableBlur: false,
                    borderRadius: OpenfinRadius.pill,
                    tintColor: colorScheme.primary,
                    child: SizedBox(
                      width: _iconMedallionSize,
                      height: _iconMedallionSize,
                      child: Icon(
                        icon,
                        size: _emptyIconSize,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: OpenfinSpacing.medium),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: OpenfinSpacing.extraSmall),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (actionLabel != null &&
                      onActionPressed != null) ...<Widget>[
                    const SizedBox(height: OpenfinSpacing.large),
                    GlassActionButtonWidget(
                      label: actionLabel!,
                      onPressed: onActionPressed,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
