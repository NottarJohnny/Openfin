import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../focus/glass_focus_frame_widget.dart';
import '../surfaces/glass_surface_widget.dart';

/// Reusable, zero-blur (`GlassSurfaceLevel.subtle`) selectable list tile for
/// Master navigation lists (such as Settings categories) with an active
/// primary-accent Glass rim and `>= 48dp` touch target.
final class GlassSelectableListTileWidget extends StatelessWidget {
  /// Creates a [GlassSelectableListTileWidget].
  const GlassSelectableListTileWidget({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.showChevron = true,
    super.key,
  });

  /// Circular leading icon medallion diameter inside the tile.
  static const double _iconMedallionSize = 40.0;

  /// Primary localized label of the tile.
  final String title;

  /// Optional secondary localized description shown beneath [title].
  final String? subtitle;

  /// Leading icon representing this destination or category.
  final IconData icon;

  /// Whether this tile is currently selected (highlights the Glass rim and
  /// leading icon medallion with the active primary accent).
  final bool isSelected;

  /// Callback invoked when the user taps the tile.
  final VoidCallback onTap;

  /// Optional custom trailing widget overriding the default chevron.
  final Widget? trailing;

  /// Whether to render a subtle trailing chevron when [trailing] is `null`.
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: title,
      child: GlassFocusFrameWidget(
        borderRadius: OpenfinRadius.large,
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.subtle,
          enableBlur: false,
          isSelected: isSelected,
          tintColor: isSelected ? colorScheme.primary : null,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: OpenfinRadius.large,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: OpenfinSpacing.minimumTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: OpenfinSpacing.medium,
                    vertical: OpenfinSpacing.small,
                  ),
                  child: Row(
                    children: <Widget>[
                      GlassSurfaceWidget(
                        level: GlassSurfaceLevel.subtle,
                        enableBlur: false,
                        borderRadius: OpenfinRadius.medium,
                        tintColor: isSelected ? colorScheme.primary : null,
                        child: SizedBox(
                          width: _iconMedallionSize,
                          height: _iconMedallionSize,
                          child: Icon(
                            icon,
                            size: OpenfinSpacing.standardIconSize,
                            color: isSelected
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: OpenfinSpacing.small),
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
                            if (subtitle != null) ...<Widget>[
                              const SizedBox(
                                height: OpenfinSpacing.extraExtraSmall,
                              ),
                              Text(
                                subtitle!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (trailing != null) ...<Widget>[
                        const SizedBox(width: OpenfinSpacing.extraSmall),
                        trailing!,
                      ] else if (showChevron) ...<Widget>[
                        const SizedBox(width: OpenfinSpacing.extraSmall),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: OpenfinSpacing.standardIconSize,
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ],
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
