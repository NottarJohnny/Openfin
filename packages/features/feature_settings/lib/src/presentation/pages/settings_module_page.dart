import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../domain/models/settings_category_item.dart';
import '../../l10n/generated/feature_settings_localizations.dart';
import '../widgets/navigation/settings_category_detail_pane_widget.dart';
import '../widgets/navigation/settings_category_list_widget.dart';

/// Adaptive Master-Detail root page for Openfin's core-required **Settings**
/// module (`feature_settings`).
///
/// ### Adaptive Behavior & Deep Linking
/// - Supports deep-linking directly to a specific category via
///   [initialCategoryId] (for example, `/settings/integrations` from an
///   unconfigured server placeholder). When [initialCategoryId] is supplied,
///   compact viewports automatically open that category's Detail pane while
///   landscape `medium`/`expanded` viewports select it in the split view.
/// - Preserves the selected category seamlessly across portrait ↔ landscape
///   rotations and live EN ↔ FR language switches.
final class SettingsModulePage extends StatefulWidget {
  /// Creates a [SettingsModulePage].
  const SettingsModulePage({
    required this.requestedLocaleTag,
    this.initialCategoryId,
    super.key,
  });

  /// Originally requested OS or overridden locale tag forwarded to the
  /// Runtime Diagnostics section.
  final String requestedLocaleTag;

  /// Optional deep-linked Settings category identifier (see
  /// `OpenfinSettingsCategoryIds`).
  final String? initialCategoryId;

  @override
  State<SettingsModulePage> createState() => _SettingsModulePageState();
}

final class _SettingsModulePageState extends State<SettingsModulePage> {
  static const Set<String> _validCategoryIds = <String>{
    OpenfinSettingsCategoryIds.appearance,
    OpenfinSettingsCategoryIds.modules,
    OpenfinSettingsCategoryIds.integrations,
    OpenfinSettingsCategoryIds.components,
    OpenfinSettingsCategoryIds.diagnostics,
  };

  late String _selectedCategoryId;
  late bool _isCompactDetailOpen;

  @override
  void initState() {
    super.initState();
    final String? deepLinkedCategory = _normalizeCategoryId(
      widget.initialCategoryId,
    );
    _selectedCategoryId =
        deepLinkedCategory ?? OpenfinSettingsCategoryIds.appearance;
    // Open the Detail pane directly on compact viewports when arriving via a
    // deep link (such as `/settings/integrations`).
    _isCompactDetailOpen = deepLinkedCategory != null;
  }

  @override
  void didUpdateWidget(covariant SettingsModulePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategoryId != oldWidget.initialCategoryId) {
      final String? deepLinkedCategory = _normalizeCategoryId(
        widget.initialCategoryId,
      );
      if (deepLinkedCategory != null) {
        setState(() {
          _selectedCategoryId = deepLinkedCategory;
          _isCompactDetailOpen = true;
        });
      }
    }
  }

  void _selectCategory(String categoryId) {
    setState(() {
      _selectedCategoryId = categoryId;
      _isCompactDetailOpen = true;
    });
  }

  void _closeCompactDetail() {
    setState(() {
      _isCompactDetailOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    final List<SettingsCategoryItem> categories = <SettingsCategoryItem>[
      SettingsCategoryItem(
        categoryId: OpenfinSettingsCategoryIds.appearance,
        title: localizations.settingsCategoryAppearanceTitle,
        subtitle: localizations.settingsCategoryAppearanceSubtitle,
      ),
      SettingsCategoryItem(
        categoryId: OpenfinSettingsCategoryIds.modules,
        title: localizations.settingsCategoryModulesTitle,
        subtitle: localizations.settingsCategoryModulesSubtitle,
      ),
      SettingsCategoryItem(
        categoryId: OpenfinSettingsCategoryIds.integrations,
        title: localizations.settingsCategoryIntegrationsTitle,
        subtitle: localizations.settingsCategoryIntegrationsSubtitle,
      ),
      SettingsCategoryItem(
        categoryId: OpenfinSettingsCategoryIds.components,
        title: localizations.settingsCategoryComponentsTitle,
        subtitle: localizations.settingsCategoryComponentsSubtitle,
      ),
      SettingsCategoryItem(
        categoryId: OpenfinSettingsCategoryIds.diagnostics,
        title: localizations.settingsCategoryDiagnosticsTitle,
        subtitle: localizations.settingsCategoryDiagnosticsSubtitle,
      ),
    ];

    final SettingsCategoryItem activeCategory = categories.firstWhere(
      (SettingsCategoryItem item) => item.categoryId == _selectedCategoryId,
      orElse: () => categories.first,
    );

    return AdaptiveMasterDetailScaffold(
      isDetailOpenOnCompact: _isCompactDetailOpen,
      onCompactDetailClosed: _closeCompactDetail,
      compactBackLabel: localizations.compactDetailBackLabel,
      compactBackTooltip: localizations.compactDetailBackTooltip,
      compactDetailTitle: activeCategory.title,
      master: SettingsCategoryListWidget(
        categories: categories,
        selectedCategoryId: _selectedCategoryId,
        onCategorySelected: _selectCategory,
      ),
      detail: SettingsCategoryDetailPaneWidget(
        categoryId: _selectedCategoryId,
        requestedLocaleTag: widget.requestedLocaleTag,
        onNavigateToCategory: _selectCategory,
      ),
      emptyDetail: GlassEmptyStateWidget(
        icon: Icons.settings_outlined,
        title: localizations.emptyDetailFallbackTitle,
        message: localizations.emptyDetailFallbackMessage,
      ),
    );
  }

  static String? _normalizeCategoryId(String? rawCategoryId) {
    if (rawCategoryId == null) {
      return null;
    }
    final String trimmed = rawCategoryId.trim().toLowerCase();
    return _validCategoryIds.contains(trimmed) ? trimmed : null;
  }
}
