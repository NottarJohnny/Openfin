import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/preferences/language_preference_notifier.dart';
import '../../state/language_preference_view_state.dart';

/// Scrollable **Language** tab inside **Settings → Appearance & Language**.
///
/// Hosts the live `System` / `English` / `Français` interface language
/// selector so users can switch locales in place without restarting.
final class SettingsAppearanceLanguageTabWidget extends ConsumerWidget {
  /// Creates a [SettingsAppearanceLanguageTabWidget].
  const SettingsAppearanceLanguageTabWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final LanguagePreferenceViewState languageState = ref.watch(
      languagePreferenceProvider,
    );
    final LanguagePreferenceNotifier languageNotifier = ref.read(
      languagePreferenceProvider.notifier,
    );
    final double bottomDockInset = context.openfinDockBottomInset;

    return ListView(
      key: const ValueKey<String>('settings_appearance_language_tab_list'),
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.small,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.languageSectionTitle,
          subtitle: localizations.languageSectionSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSegmentedControlWidget<OpenfinLanguagePreference>(
          key: const ValueKey<String>('language_preference_control'),
          selectedValue: languageState.preference,
          isPill: true,
          onValueChanged: (OpenfinLanguagePreference selectedLanguage) {
            unawaited(
              languageNotifier.updateLanguagePreference(selectedLanguage),
            );
          },
          options: <GlassSegmentedOption<OpenfinLanguagePreference>>[
            GlassSegmentedOption<OpenfinLanguagePreference>(
              value: OpenfinLanguagePreference.system,
              label: localizations.languageOptionSystem,
              icon: Icons.language_rounded,
            ),
            GlassSegmentedOption<OpenfinLanguagePreference>(
              value: OpenfinLanguagePreference.english,
              label: localizations.languageOptionEnglish,
            ),
            GlassSegmentedOption<OpenfinLanguagePreference>(
              value: OpenfinLanguagePreference.french,
              label: localizations.languageOptionFrench,
            ),
          ],
        ),
      ],
    );
  }
}
