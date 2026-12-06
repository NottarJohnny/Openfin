import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../showcase/showcase_catalog_resolver.dart';
import '../../showcase/showcase_destination_id.dart';
import '../../showcase/showcase_settings_category_id.dart';
import '../../showcase/showcase_settings_category_item.dart';
import '../providers/showcase_shell_notifier.dart';
import '../state/showcase_shell_state.dart';
import 'settings_appearance_detail_view.dart';
import 'settings_diagnostics_detail_view.dart';
import 'settings_glass_accessibility_detail_view.dart';
import 'showcase_settings_master_list_widget.dart';

/// Hosts [AdaptiveMasterDetailScaffold] for the `Settings` destination,
/// routing between **Appearance**, **Glass & Accessibility**, and **About &
/// Diagnostics**.
final class ShowcaseSettingsTabView extends ConsumerWidget {
  /// Creates a [ShowcaseSettingsTabView].
  const ShowcaseSettingsTabView({required this.requestedLocaleTag, super.key});

  /// Originally requested OS or overridden locale tag evaluated by
  /// `openfin_core` inside the Diagnostics category.
  final String requestedLocaleTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final ShowcaseShellState shellState = ref.watch(showcaseShellProvider);
    final ShowcaseShellNotifier shellNotifier = ref.read(
      showcaseShellProvider.notifier,
    );
    final OpenfinBreakpoint activeBreakpoint = context.openfinBreakpoint;
    final List<ShowcaseSettingsCategoryItem> categories =
        ShowcaseCatalogResolver.resolveSettingsCategories(localizations);
    final ShowcaseSettingsCategoryId selectedCategory =
        shellState.selectedSettingsCategory;

    final String activeCategoryTitle = _resolveCategoryTitle(
      categories: categories,
      categoryId: selectedCategory,
    );

    final Widget detailWidget = switch (selectedCategory) {
      ShowcaseSettingsCategoryId.appearance =>
        const SettingsAppearanceDetailView(),
      ShowcaseSettingsCategoryId.glassAndAccessibility =>
        const SettingsGlassAccessibilityDetailView(),
      ShowcaseSettingsCategoryId.aboutAndDiagnostics =>
        SettingsDiagnosticsDetailView(requestedLocaleTag: requestedLocaleTag),
    };

    return AdaptiveMasterDetailScaffold(
      isDetailOpenOnCompact: shellState.isCompactDetailOpen(
        ShowcaseDestinationId.settings,
      ),
      onCompactDetailClosed: () =>
          shellNotifier.closeCompactDetail(ShowcaseDestinationId.settings),
      compactBackLabel: localizations.compactDetailBackLabel,
      compactBackTooltip: localizations.compactDetailBackTooltip,
      compactDetailTitle: activeCategoryTitle,
      master: ShowcaseSettingsMasterListWidget(
        categories: categories,
        selectedCategoryId: selectedCategory,
        onCategorySelected: (ShowcaseSettingsCategoryId category) {
          shellNotifier.selectSettingsCategory(
            category: category,
            openCompactDetail: !activeBreakpoint.isSplitLayout,
          );
        },
      ),
      detail: detailWidget,
    );
  }

  String _resolveCategoryTitle({
    required List<ShowcaseSettingsCategoryItem> categories,
    required ShowcaseSettingsCategoryId categoryId,
  }) {
    for (final ShowcaseSettingsCategoryItem category in categories) {
      if (category.id == categoryId) {
        return category.title;
      }
    }
    return categories.first.title;
  }
}
