import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Zero-blur preview card illustrating one [GlassSurfaceLevel] tier inside
/// `GlassSurfaceGallerySectionWidget`.
///
/// Explicitly sets `enableBlur: false` so nested previews inside the already
/// blurred Settings Detail pane never exceed Openfin's `<= 2` active
/// `BackdropFilter` budget.
final class GlassTierPreviewCardWidget extends StatelessWidget {
  /// Creates a [GlassTierPreviewCardWidget].
  const GlassTierPreviewCardWidget({
    required this.level,
    required this.title,
    required this.description,
    required this.badgeLabel,
    required this.tone,
    super.key,
  });

  /// Surface level whose tint, border, and corner styling is demonstrated.
  final GlassSurfaceLevel level;

  /// Localized tier heading.
  final String title;

  /// Localized concise description of the tier's usage and blur specification.
  final String description;

  /// Localized short badge label.
  final String badgeLabel;

  /// Semantic status tone applied to the badge.
  final GlassStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return GlassSurfaceWidget(
      level: level,
      enableBlur: false,
      borderRadius: level == GlassSurfaceLevel.dock
          ? OpenfinRadius.dock
          : OpenfinRadius.large,
      padding: const EdgeInsets.all(OpenfinSpacing.medium),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                Text(
                  description,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: OpenfinSpacing.extraSmall),
          GlassStatusBadgeWidget(label: badgeLabel, tone: tone),
        ],
      ),
    );
  }
}
