import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/models/settings_category_item.dart';
import '../../../l10n/generated/feature_settings_localizations.dart';

/// Master pane category list for the Adaptive Master-Detail Settings module.
///
/// Renders Openfin's five canonical Settings categories using zero-blur
/// [GlassSelectableListTileWidget] entries and applies bottom clearance from
/// `context.openfinDockBottomInset` so the Floating Glass Dock never occludes
/// the final category.
final class SettingsCategoryListWidget extends StatelessWidget {
  /// Creates a [SettingsCategoryListWidget].
  const SettingsCategoryListWidget({
    required this.categories,
    required this.selectedCategoryId,
    required this.onCategorySelected,
    super.key,
  });

  /// Ordered list of localized Settings categories.
  final List<SettingsCategoryItem> categories;

  /// Currently selected category identifier.
  final String selectedCategoryId;

  /// Callback invoked when the user selects a category.
  final ValueChanged<String> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final double bottomDockInset = context.openfinDockBottomInset;

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      itemCount: categories.length + 1,
      separatorBuilder: (BuildContext sepContext, int sepIndex) =>
          const SizedBox(height: OpenfinSpacing.small),
      itemBuilder: (BuildContext itemContext, int itemIndex) {
        if (itemIndex == 0) {
          return GlassSectionHeaderWidget(
            title: localizations.settingsHeaderTitle,
            subtitle: localizations.settingsHeaderSubtitle,
          );
        }

        final SettingsCategoryItem category = categories[itemIndex - 1];
        return GlassSelectableListTileWidget(
          key: ValueKey<String>('settings_category_${category.categoryId}'),
          title: category.title,
          subtitle: category.subtitle,
          icon: _resolveCategoryIcon(category.categoryId),
          isSelected: category.categoryId == selectedCategoryId,
          onTap: () => onCategorySelected(category.categoryId),
        );
      },
    );
  }

  static IconData _resolveCategoryIcon(String categoryId) {
    return switch (categoryId) {
      OpenfinSettingsCategoryIds.appearance => Icons.palette_outlined,
      OpenfinSettingsCategoryIds.modules => Icons.extension_outlined,
      OpenfinSettingsCategoryIds.integrations => Icons.dns_outlined,
      OpenfinSettingsCategoryIds.components => Icons.widgets_outlined,
      OpenfinSettingsCategoryIds.diagnostics => Icons.info_outline_rounded,
      _ => Icons.settings_outlined,
    };
  }
}
