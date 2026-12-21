import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../focus/glass_focus_frame_widget.dart';
import 'glass_popover_menu_item_data.dart';

/// Reusable interactive row rendered inside `GlassPopoverMenuSurfaceWidget`
/// for Liquid Glass anchored popover menus.
///
/// Enforces a `44dp` minimum touch height, supports optional section headers,
/// leading icons, loading indicators, active checkmarks, and accessible
/// disabled styling.
final class GlassPopoverMenuTileWidget extends StatelessWidget {
  /// Creates a [GlassPopoverMenuTileWidget].
  const GlassPopoverMenuTileWidget({
    required this.item,
    this.onDismissAfterSelect,
    this.autofocus = false,
    super.key,
  });

  /// Selected row subtle accent highlight alpha.
  static const double _selectedFillAlpha = 0.16;

  /// Disabled foreground opacity for non-interactive items.
  static const double _disabledForegroundAlpha = 0.38;

  /// Minimum interactive row height (`44dp`) for accessible touch targets.
  static const double _rowMinHeight = 44.0;

  /// Optical vertical gap (`2dp`) between label and subtitle.
  static const double _subtitleTopGap = 2.0;

  /// Optical icon size (`18dp`) aligned with single-line menu labels.
  static const double _menuIconSize = 18.0;

  /// Stroke width for the compact inline loading indicator.
  static const double _loadingStrokeWidth = 2.0;

  /// Immutable descriptor rendered by this tile.
  final GlassPopoverMenuItemData item;

  /// Optional callback invoked immediately before [item.onSelected] to dismiss
  /// the hosting popover overlay.
  final VoidCallback? onDismissAfterSelect;

  /// Requests focus automatically when the popover opens when `true`.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;

    final bool isInteractive =
        item.isEnabled && !item.isLoading && item.onSelected != null;
    final Color baseForegroundColor = item.isSelected
        ? colorScheme.primary
        : item.tone != null
        ? glassTheme.resolveStatusColor(
            tone: item.tone!,
            colorScheme: colorScheme,
          )
        : colorScheme.onSurface;
    final Color foregroundColor = isInteractive
        ? baseForegroundColor
        : colorScheme.onSurface.withValues(alpha: _disabledForegroundAlpha);

    final String? sectionHeader = item.sectionHeader;
    final String? subtitle = item.subtitle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (sectionHeader != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              OpenfinSpacing.small,
              OpenfinSpacing.extraSmall,
              OpenfinSpacing.small,
              OpenfinSpacing.extraExtraSmall,
            ),
            child: Text(
              sectionHeader,
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Semantics(
          button: true,
          enabled: isInteractive,
          selected: item.isSelected,
          label: item.label,
          child: GlassFocusFrameWidget(
            borderRadius: OpenfinRadius.small,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: ValueKey<String>('glass_popover_item_${item.id}'),
                autofocus: autofocus,
                onTap: isInteractive
                    ? () {
                        onDismissAfterSelect?.call();
                        item.onSelected?.call();
                      }
                    : null,
                borderRadius: OpenfinRadius.small,
                child: Container(
                  constraints: const BoxConstraints(minHeight: _rowMinHeight),
                  padding: const EdgeInsets.symmetric(
                    horizontal: OpenfinSpacing.small,
                    vertical: OpenfinSpacing.extraSmall,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: OpenfinRadius.small,
                    color: item.isSelected
                        ? colorScheme.primary.withValues(
                            alpha: _selectedFillAlpha,
                          )
                        : Colors.transparent,
                  ),
                  child: Row(
                    children: <Widget>[
                      if (item.isLoading)
                        Padding(
                          padding: const EdgeInsets.only(
                            right: OpenfinSpacing.extraSmall,
                          ),
                          child: SizedBox(
                            width: _menuIconSize,
                            height: _menuIconSize,
                            child: CircularProgressIndicator(
                              strokeWidth: _loadingStrokeWidth,
                              color: colorScheme.primary,
                            ),
                          ),
                        )
                      else if (item.icon != null)
                        Padding(
                          padding: const EdgeInsets.only(
                            right: OpenfinSpacing.extraSmall,
                          ),
                          child: Icon(
                            item.icon,
                            size: _menuIconSize,
                            color: foregroundColor,
                          ),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              item.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                color: foregroundColor,
                                fontWeight: item.isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                            if (subtitle != null && subtitle.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: _subtitleTopGap,
                                ),
                                child: Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (item.isSelected)
                        Padding(
                          padding: const EdgeInsets.only(
                            left: OpenfinSpacing.extraSmall,
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: _menuIconSize,
                            color: colorScheme.primary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
