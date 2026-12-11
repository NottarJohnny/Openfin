import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/models/settings_category_item.dart';

/// Master pane category list for the Adaptive Master-Detail Settings module.
///
/// Renders Openfin's five canonical Settings categories using zero-blur
/// [GlassNavigationPillTileWidget] entries and applies bottom clearance from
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
    final double bottomDockInset = context.openfinDockBottomInset;

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      itemCount: categories.length,
      separatorBuilder: (BuildContext sepContext, int sepIndex) =>
          const SizedBox(height: OpenfinSpacing.extraSmall),
      itemBuilder: (BuildContext itemContext, int itemIndex) {
        final SettingsCategoryItem category = categories[itemIndex];
        return GlassNavigationPillTileWidget(
          key: ValueKey<String>('settings_category_${category.categoryId}'),
          label: category.title,
          icon: _resolveCategoryIcon(category.categoryId),
          selectedIcon: _resolveCategorySelectedIcon(category.categoryId),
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

  static IconData _resolveCategorySelectedIcon(String categoryId) {
    return switch (categoryId) {
      OpenfinSettingsCategoryIds.appearance => Icons.palette_rounded,
      OpenfinSettingsCategoryIds.modules => Icons.extension_rounded,
      OpenfinSettingsCategoryIds.integrations => Icons.dns_rounded,
      OpenfinSettingsCategoryIds.components => Icons.widgets_rounded,
      OpenfinSettingsCategoryIds.diagnostics => Icons.info_rounded,
      _ => Icons.settings_rounded,
    };
  }
}
