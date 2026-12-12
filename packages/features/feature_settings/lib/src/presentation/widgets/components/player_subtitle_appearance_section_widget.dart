import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/preferences/subtitle_preferences_notifier.dart';
import '../../state/subtitle_preferences_view_state.dart';

/// Subtitle appearance customization card hosted inside
/// **Settings → UI Components → Player**.
///
/// Provides:
/// - **Subtitle Background** toggle (On / Off),
/// - **Background Opacity** slider (active when background is enabled),
/// - **Font Size** slider (`14sp`–`40sp`),
/// - **Live Preview** card (`PlayerSubtitleLivePreviewWidget`) updating
///   instantaneously, and
/// - Localized format note explaining that overrides apply to plain-text
///   subtitles (`SRT`/`VTT`) while `ASS`/`PGS` preserve native rendering.
final class PlayerSubtitleAppearanceSectionWidget extends ConsumerWidget {
  /// Creates a [PlayerSubtitleAppearanceSectionWidget].
  const PlayerSubtitleAppearanceSectionWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final SubtitlePreferencesViewState subtitleState = ref.watch(
      subtitlePreferencesProvider,
    );
    final SubtitlePreferencesNotifier subtitleNotifier = ref.read(
      subtitlePreferencesProvider.notifier,
    );
    final SubtitleAppearancePreferences preferences = subtitleState.preferences;
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final int opacityPercent = (preferences.backgroundOpacity * 100).round();
    final int fontSizeValue = preferences.fontSize.round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.settingsPlayerSubtitleSectionTitle,
          subtitle: localizations.settingsPlayerSubtitleSectionSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassCardWidget(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                localizations.settingsPlayerSubtitleLivePreviewTitle,
                style: textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: OpenfinSpacing.extraSmall),
              PlayerSubtitleLivePreviewWidget(
                key: const ValueKey<String>(
                  'settings_player_subtitle_live_preview',
                ),
                sampleText:
                    localizations.settingsPlayerSubtitleLivePreviewSample,
                showBackground: preferences.showBackground,
                backgroundOpacity: preferences.backgroundOpacity,
                fontSize: preferences.fontSize,
              ),
              const SizedBox(height: OpenfinSpacing.medium),
              GlassSwitchTileWidget(
                key: const ValueKey<String>(
                  'settings_player_subtitle_background_switch',
                ),
                title: localizations.settingsPlayerSubtitleBackgroundTitle,
                subtitle:
                    localizations.settingsPlayerSubtitleBackgroundSubtitle,
                value: preferences.showBackground,
                onChanged: subtitleState.isUpdating
                    ? null
                    : (bool nextShowBackground) {
                        unawaited(
                          subtitleNotifier.updatePreferences(
                            UpdateSubtitlePreferencesRequest(
                              showBackground: nextShowBackground,
                            ),
                          ),
                        );
                      },
              ),
              const SizedBox(height: OpenfinSpacing.small),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    localizations.settingsPlayerSubtitleOpacityTitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: preferences.showBackground
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '$opacityPercent%',
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Slider(
                key: const ValueKey<String>(
                  'settings_player_subtitle_opacity_slider',
                ),
                value: preferences.backgroundOpacity.clamp(
                  SubtitleAppearancePreferences.minBackgroundOpacity,
                  SubtitleAppearancePreferences.maxBackgroundOpacity,
                ),
                divisions: 20,
                onChanged: preferences.showBackground
                    ? (double nextOpacity) {
                        unawaited(
                          subtitleNotifier.updatePreferences(
                            UpdateSubtitlePreferencesRequest(
                              backgroundOpacity: nextOpacity,
                            ),
                          ),
                        );
                      }
                    : null,
              ),
              const SizedBox(height: OpenfinSpacing.extraSmall),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    localizations.settingsPlayerSubtitleFontSizeTitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '${fontSizeValue}px',
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Slider(
                key: const ValueKey<String>(
                  'settings_player_subtitle_font_size_slider',
                ),
                value: preferences.fontSize.clamp(
                  SubtitleAppearancePreferences.minFontSize,
                  SubtitleAppearancePreferences.maxFontSize,
                ),
                min: SubtitleAppearancePreferences.minFontSize,
                max: SubtitleAppearancePreferences.maxFontSize,
                divisions: 26,
                onChanged: (double nextFontSize) {
                  unawaited(
                    subtitleNotifier.updatePreferences(
                      UpdateSubtitlePreferencesRequest(
                        fontSize: nextFontSize.roundToDouble(),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: OpenfinSpacing.extraSmall),
              Text(
                localizations.settingsPlayerSubtitleFormatNote,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
