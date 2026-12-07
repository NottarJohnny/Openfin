import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../showcase/showcase_settings_category_id.dart';
import '../../showcase/showcase_settings_category_item.dart';

/// Scrollable Master category list for the `Settings` destination using
/// lightweight, zero-blur [GlassCardWidget] rows.
final class ShowcaseSettingsMasterListWidget extends StatelessWidget {
  /// Creates a [ShowcaseSettingsMasterListWidget].
  const ShowcaseSettingsMasterListWidget({
    required this.categories,
    required this.selectedCategoryId,
    required this.onCategorySelected,
    super.key,
  });

  /// Ordered Settings categories rendered in the Master list.
  final List<ShowcaseSettingsCategoryItem> categories;

  /// Currently selected category highlighted in split viewports.
  final ShowcaseSettingsCategoryId selectedCategoryId;

  /// Callback invoked when the user selects a category.
  final ValueChanged<ShowcaseSettingsCategoryId> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final double bottomDockInset = context.openfinDockBottomInset;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.dockDestinationSettings,
          subtitle: localizations.showcaseSettingsSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        for (final ShowcaseSettingsCategoryItem category
            in categories) ...<Widget>[
          GlassCardWidget(
            isSelected: category.id == selectedCategoryId,
            semanticsLabel: '${category.title}, ${category.subtitle}',
            onTap: () => onCategorySelected(category.id),
            child: Row(
              children: <Widget>[
                Icon(
                  category.icon,
                  size: OpenfinSpacing.standardIconSize,
                  color: category.id == selectedCategoryId
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: OpenfinSpacing.small),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        category.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                      Text(
                        category.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: OpenfinSpacing.extraExtraSmall),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
          const SizedBox(height: OpenfinSpacing.small),
        ],
      ],
    );
  }
}
