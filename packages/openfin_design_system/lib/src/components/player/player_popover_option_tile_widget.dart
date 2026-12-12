import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import 'player_hud_popover_option_data.dart';

/// Reusable selectable option tile rendered inside
/// `PlayerAnchoredPopoverMenuWidget` for Quality, Audio, Subtitles, Aspect
/// Ratio, and Playback Speed menus.
final class PlayerPopoverOptionTileWidget extends StatelessWidget {
  /// Creates a [PlayerPopoverOptionTileWidget].
  const PlayerPopoverOptionTileWidget({required this.option, super.key});

  /// Selected row subtle accent highlight alpha.
  static const double _selectedFillAlpha = 0.16;

  /// Immutable option descriptor rendered by this tile.
  final PlayerHudPopoverOptionData option;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final bool isSelected = option.isSelected;
    final String? sectionHeader = option.sectionHeader;
    final String? subtitle = option.subtitle;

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
        Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: option.onSelected,
            borderRadius: OpenfinRadius.small,
            child: Container(
              constraints: const BoxConstraints(
                minHeight: OpenfinSpacing.minimumTouchTarget - 4.0,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: OpenfinSpacing.small,
                vertical: OpenfinSpacing.extraSmall,
              ),
              decoration: BoxDecoration(
                borderRadius: OpenfinRadius.small,
                color: isSelected
                    ? colorScheme.primary.withValues(alpha: _selectedFillAlpha)
                    : Colors.transparent,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          option.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium?.copyWith(
                            color: isSelected
                                ? colorScheme.primary
                                : colorScheme.onSurface,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                        if (subtitle != null && subtitle.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2.0),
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
                  if (isSelected)
                    Padding(
                      padding: const EdgeInsets.only(
                        left: OpenfinSpacing.extraSmall,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: OpenfinSpacing.compactIconSize + 2.0,
                        color: colorScheme.primary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
