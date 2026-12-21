import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_action_button_widget.dart';
import '../focus/glass_focus_frame_widget.dart';
import 'media_detail_action_data.dart';
import 'media_detail_season_data.dart';

/// Horizontal scrollable rail of zero-blur Glass season pills with optional
/// watched checkmark indicators (Jellyfin), availability status dots (Seerr),
/// and an optional selected-season quick CTA (such as Seerr *"Request Season
/// X"*).
final class MediaDetailSeasonPillRailWidget extends StatelessWidget {
  /// Creates a [MediaDetailSeasonPillRailWidget].
  const MediaDetailSeasonPillRailWidget({
    required this.seasons,
    this.selectedSeasonQuickAction,
    super.key,
  });

  /// Diameter of the Seerr availability indicator dot (`8dp`).
  static const double _availabilityDotSize = 8.0;

  /// Minimum interactive height of each season pill (`44dp`).
  static const double _seasonPillMinHeight = 44.0;

  /// Ordered list of season pills (`Specials` placed last).
  final List<MediaDetailSeasonData> seasons;

  /// Optional quick CTA displayed below the rail for the currently selected
  /// season (for example Seerr *"Request Season 2"*).
  final MediaDetailActionData? selectedSeasonQuickAction;

  @override
  Widget build(BuildContext context) {
    if (seasons.isEmpty) {
      return const SizedBox.shrink();
    }

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;

    final Color unselectedFillColor = glassTheme.subtleSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color unselectedBorderColor = glassTheme.subtleSurface
        .resolveBorderColor(
          isReducedTransparencyActive: isReducedTransparencyActive,
        );
    final Color selectedForegroundColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(
          colorScheme.primary,
        );

    final MediaDetailActionData? quickAction = selectedSeasonQuickAction;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              for (
                int seasonIndex = 0;
                seasonIndex < seasons.length;
                seasonIndex += 1
              ) ...<Widget>[
                if (seasonIndex > 0)
                  const SizedBox(width: OpenfinSpacing.extraSmall),
                Semantics(
                  button: true,
                  selected: seasons[seasonIndex].isSelected,
                  label: seasons[seasonIndex].label,
                  child: GlassFocusFrameWidget(
                    borderRadius: OpenfinRadius.pill,
                    child: Material(
                      color: seasons[seasonIndex].isSelected
                          ? colorScheme.primary
                          : unselectedFillColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: OpenfinRadius.pill,
                        side: BorderSide(
                          color: seasons[seasonIndex].isSelected
                              ? colorScheme.primary
                              : unselectedBorderColor,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: seasons[seasonIndex].onSelected,
                        borderRadius: OpenfinRadius.pill,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: _seasonPillMinHeight,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: OpenfinSpacing.medium,
                              vertical: OpenfinSpacing.extraSmall,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                if (seasons[seasonIndex].availabilityDotTone !=
                                    null) ...<Widget>[
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: seasons[seasonIndex].isSelected
                                          ? selectedForegroundColor
                                          : glassTheme.resolveStatusColor(
                                              tone: seasons[seasonIndex]
                                                  .availabilityDotTone!,
                                              colorScheme: colorScheme,
                                            ),
                                    ),
                                    child: const SizedBox(
                                      width: _availabilityDotSize,
                                      height: _availabilityDotSize,
                                    ),
                                  ),
                                  const SizedBox(
                                    width: OpenfinSpacing.extraSmall,
                                  ),
                                ],
                                Text(
                                  seasons[seasonIndex].label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelLarge?.copyWith(
                                    color: seasons[seasonIndex].isSelected
                                        ? selectedForegroundColor
                                        : colorScheme.onSurface,
                                    fontWeight: seasons[seasonIndex].isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                                if (seasons[seasonIndex].isWatched) ...<Widget>[
                                  const SizedBox(
                                    width: OpenfinSpacing.extraExtraSmall,
                                  ),
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: OpenfinSpacing.compactIconSize,
                                    color: seasons[seasonIndex].isSelected
                                        ? selectedForegroundColor
                                        : glassTheme.resolveStatusColor(
                                            tone: GlassStatusTone.positive,
                                            colorScheme: colorScheme,
                                          ),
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
              ],
            ],
          ),
        ),
        if (quickAction != null) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.small),
          GlassActionButtonWidget(
            label: quickAction.label,
            icon: quickAction.isLoading
                ? Icons.hourglass_top_rounded
                : quickAction.icon,
            variant: quickAction.variant,
            onPressed: (quickAction.isEnabled && !quickAction.isLoading)
                ? quickAction.onPressed
                : null,
          ),
        ],
      ],
    );
  }
}
