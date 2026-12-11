import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import 'settings_appearance_accessibility_tab_widget.dart';
import 'settings_appearance_language_tab_widget.dart';
import 'settings_appearance_tab.dart';
import 'settings_appearance_theme_tab_widget.dart';

/// Settings Detail view for **Appearance & Language** organized into three
/// focused Glass pill tabs:
/// - **Theme**: Theme Mode, 3-Role Accent Palette, and scoped theme reset.
/// - **Language**: live `System` / `English` / `Français` selector.
/// - **Accessibility**: Reduced Transparency, OS High Contrast notice, and the
///   extensible `settings.appearance` slot.
final class SettingsAppearanceDetailView extends StatefulWidget {
  /// Creates a [SettingsAppearanceDetailView].
  const SettingsAppearanceDetailView({super.key});

  @override
  State<SettingsAppearanceDetailView> createState() =>
      _SettingsAppearanceDetailViewState();
}

final class _SettingsAppearanceDetailViewState
    extends State<SettingsAppearanceDetailView> {
  SettingsAppearanceTab _selectedTab = SettingsAppearanceTab.theme;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    final Widget activeBody = switch (_selectedTab) {
      SettingsAppearanceTab.theme => const SettingsAppearanceThemeTabWidget(),
      SettingsAppearanceTab.language =>
        const SettingsAppearanceLanguageTabWidget(),
      SettingsAppearanceTab.accessibility =>
        const SettingsAppearanceAccessibilityTabWidget(),
    };

    return GlassTabbedDetailScaffoldWidget<SettingsAppearanceTab>(
      tabBarKey: const ValueKey<String>('settings_appearance_tab_bar'),
      selectedTab: _selectedTab,
      onTabSelected: (SettingsAppearanceTab selectedTab) {
        if (selectedTab == _selectedTab) {
          return;
        }
        setState(() {
          _selectedTab = selectedTab;
        });
      },
      tabs: <GlassSegmentedOption<SettingsAppearanceTab>>[
        GlassSegmentedOption<SettingsAppearanceTab>(
          value: SettingsAppearanceTab.theme,
          label: localizations.settingsAppearanceTabTheme,
          icon: Icons.palette_outlined,
          selectedIcon: Icons.palette_rounded,
          itemKey: const ValueKey<String>('settings_appearance_tab_theme'),
        ),
        GlassSegmentedOption<SettingsAppearanceTab>(
          value: SettingsAppearanceTab.language,
          label: localizations.settingsAppearanceTabLanguage,
          icon: Icons.translate_outlined,
          selectedIcon: Icons.translate_rounded,
          itemKey: const ValueKey<String>('settings_appearance_tab_language'),
        ),
        GlassSegmentedOption<SettingsAppearanceTab>(
          value: SettingsAppearanceTab.accessibility,
          label: localizations.settingsAppearanceTabAccessibility,
          icon: Icons.accessibility_new_outlined,
          selectedIcon: Icons.accessibility_new_rounded,
          itemKey: const ValueKey<String>(
            'settings_appearance_tab_accessibility',
          ),
        ),
      ],
      body: activeBody,
    );
  }
}
