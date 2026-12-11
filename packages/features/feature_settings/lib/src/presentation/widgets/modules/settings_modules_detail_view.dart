import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import 'settings_modules_flags_tab_widget.dart';
import 'settings_modules_tab.dart';
import 'settings_sections_flags_tab_widget.dart';

/// Settings Detail view for **Modules & Feature Flags** organized into two
/// focused Glass pill tabs:
/// - **Modules**: Level-1 Floating Glass Dock page modules.
/// - **Sections**: Level-2 UI sections, capability flags, and the extensible
///   `settings.modules` slot.
final class SettingsModulesDetailView extends StatefulWidget {
  /// Creates a [SettingsModulesDetailView].
  const SettingsModulesDetailView({super.key});

  @override
  State<SettingsModulesDetailView> createState() =>
      _SettingsModulesDetailViewState();
}

final class _SettingsModulesDetailViewState
    extends State<SettingsModulesDetailView> {
  SettingsModulesTab _selectedTab = SettingsModulesTab.modules;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    final Widget activeBody = switch (_selectedTab) {
      SettingsModulesTab.modules => const SettingsModulesFlagsTabWidget(),
      SettingsModulesTab.sections => const SettingsSectionsFlagsTabWidget(),
    };

    return GlassTabbedDetailScaffoldWidget<SettingsModulesTab>(
      tabBarKey: const ValueKey<String>('settings_modules_tab_bar'),
      selectedTab: _selectedTab,
      onTabSelected: (SettingsModulesTab selectedTab) {
        if (selectedTab == _selectedTab) {
          return;
        }
        setState(() {
          _selectedTab = selectedTab;
        });
      },
      tabs: <GlassSegmentedOption<SettingsModulesTab>>[
        GlassSegmentedOption<SettingsModulesTab>(
          value: SettingsModulesTab.modules,
          label: localizations.settingsModulesTabModules,
          icon: Icons.apps_outlined,
          selectedIcon: Icons.apps_rounded,
          itemKey: const ValueKey<String>('settings_modules_tab_modules'),
        ),
        GlassSegmentedOption<SettingsModulesTab>(
          value: SettingsModulesTab.sections,
          label: localizations.settingsModulesTabSections,
          icon: Icons.extension_outlined,
          selectedIcon: Icons.extension_rounded,
          itemKey: const ValueKey<String>('settings_modules_tab_sections'),
        ),
      ],
      body: activeBody,
    );
  }
}
