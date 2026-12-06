import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../providers/theme_preferences_notifier.dart';
import '../state/theme_preferences_view_state.dart';
import 'settings_glass_gallery_widget.dart';

/// Settings Detail view hosting the live **Reduced Transparency** toggle,
/// automatic host-OS high-contrast accessibility indicator, and embedded
/// [SettingsGlassGalleryWidget].
final class SettingsGlassAccessibilityDetailView extends ConsumerWidget {
  /// Creates a [SettingsGlassAccessibilityDetailView].
  const SettingsGlassAccessibilityDetailView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final ThemePreferencesViewState themeState = ref.watch(
      themePreferencesProvider,
    );
    final ThemePreferencesNotifier themeNotifier = ref.read(
      themePreferencesProvider.notifier,
    );
    final bool isOsHighContrastActive = context.isOsHighContrastActive;
    final double bottomDockInset = context.openfinDockBottomInset;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        GlassSwitchTileWidget(
          title: localizations.reducedTransparencySwitchTitle,
          subtitle: localizations.reducedTransparencySwitchSubtitle,
          icon: Icons.contrast_rounded,
          value: themeState.preferences.reducedTransparency,
          onChanged: (bool nextValue) {
            unawaited(themeNotifier.updateReducedTransparency(nextValue));
          },
        ),
        if (isOsHighContrastActive) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.small),
          GlassNoticeBannerWidget(
            title: localizations.osHighContrastBannerTitle,
            message: localizations.osHighContrastBannerMessage,
            tone: GlassStatusTone.warning,
            icon: Icons.accessibility_new_rounded,
          ),
        ],
        const SizedBox(height: OpenfinSpacing.extraLarge),
        const SettingsGlassGalleryWidget(),
      ],
    );
  }
}
