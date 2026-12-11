import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/preferences/media_detail_preferences_notifier.dart';
import '../../state/media_detail_preferences_view_state.dart';

/// Reusable reactive list of all 10 live Media Detail metadata pill visibility
/// switches wired to [mediaDetailPreferencesProvider].
///
/// Audio Languages and Subtitle Languages are bound to strictly independent
/// booleans (`showAudioLanguages` and `showSubtitleLanguages`) so toggling one
/// never mutates the other.
final class MediaDetailPillsToggleListWidget extends ConsumerWidget {
  /// Creates a [MediaDetailPillsToggleListWidget].
  const MediaDetailPillsToggleListWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final MediaDetailPreferencesViewState preferencesState = ref.watch(
      mediaDetailPreferencesProvider,
    );
    final MediaDetailPreferencesNotifier preferencesNotifier = ref.read(
      mediaDetailPreferencesProvider.notifier,
    );
    final MediaDetailDisplayPreferences preferences =
        preferencesState.preferences;
    final bool isUpdating = preferencesState.isUpdating;

    return Column(
      key: const ValueKey<String>('media_detail_pills_toggle_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.mediaDetailPillsSectionTitle,
          subtitle: localizations.mediaDetailPillsSectionSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_pill_release_year'),
          icon: Icons.calendar_today_outlined,
          title: localizations.mediaDetailPillReleaseYearTitle,
          subtitle: localizations.mediaDetailPillReleaseYearSubtitle,
          value: preferences.showReleaseYear,
          onChanged: isUpdating
              ? null
              : (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showReleaseYear: isEnabled,
                      ),
                    ),
                  );
                },
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_pill_runtime_or_seasons'),
          icon: Icons.schedule_rounded,
          title: localizations.mediaDetailPillRuntimeOrSeasonsTitle,
          subtitle: localizations.mediaDetailPillRuntimeOrSeasonsSubtitle,
          value: preferences.showRuntimeOrSeasons,
          onChanged: isUpdating
              ? null
              : (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showRuntimeOrSeasons: isEnabled,
                      ),
                    ),
                  );
                },
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_pill_rating'),
          icon: Icons.star_outline_rounded,
          title: localizations.mediaDetailPillRatingTitle,
          subtitle: localizations.mediaDetailPillRatingSubtitle,
          value: preferences.showRating,
          onChanged: isUpdating
              ? null
              : (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showRating: isEnabled,
                      ),
                    ),
                  );
                },
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_pill_content_rating'),
          icon: Icons.verified_user_outlined,
          title: localizations.mediaDetailPillContentRatingTitle,
          subtitle: localizations.mediaDetailPillContentRatingSubtitle,
          value: preferences.showContentRating,
          onChanged: isUpdating
              ? null
              : (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showContentRating: isEnabled,
                      ),
                    ),
                  );
                },
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_pill_status'),
          icon: Icons.info_outline_rounded,
          title: localizations.mediaDetailPillStatusTitle,
          subtitle: localizations.mediaDetailPillStatusSubtitle,
          value: preferences.showStatus,
          onChanged: isUpdating
              ? null
              : (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showStatus: isEnabled,
                      ),
                    ),
                  );
                },
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_pill_genres'),
          icon: Icons.category_outlined,
          title: localizations.mediaDetailPillGenresTitle,
          subtitle: localizations.mediaDetailPillGenresSubtitle,
          value: preferences.showGenres,
          onChanged: isUpdating
              ? null
              : (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showGenres: isEnabled,
                      ),
                    ),
                  );
                },
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_pill_video_quality'),
          icon: Icons.hd_outlined,
          title: localizations.mediaDetailPillVideoQualityTitle,
          subtitle: localizations.mediaDetailPillVideoQualitySubtitle,
          value: preferences.showVideoQuality,
          onChanged: isUpdating
              ? null
              : (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showVideoQuality: isEnabled,
                      ),
                    ),
                  );
                },
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_pill_audio_quality'),
          icon: Icons.surround_sound_outlined,
          title: localizations.mediaDetailPillAudioQualityTitle,
          subtitle: localizations.mediaDetailPillAudioQualitySubtitle,
          value: preferences.showAudioQuality,
          onChanged: isUpdating
              ? null
              : (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showAudioQuality: isEnabled,
                      ),
                    ),
                  );
                },
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_pill_audio_languages'),
          icon: Icons.record_voice_over_outlined,
          title: localizations.mediaDetailPillAudioLanguagesTitle,
          subtitle: localizations.mediaDetailPillAudioLanguagesSubtitle,
          value: preferences.showAudioLanguages,
          onChanged: isUpdating
              ? null
              : (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showAudioLanguages: isEnabled,
                      ),
                    ),
                  );
                },
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_pill_subtitle_languages'),
          icon: Icons.subtitles_outlined,
          title: localizations.mediaDetailPillSubtitleLanguagesTitle,
          subtitle: localizations.mediaDetailPillSubtitleLanguagesSubtitle,
          value: preferences.showSubtitleLanguages,
          onChanged: isUpdating
              ? null
              : (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showSubtitleLanguages: isEnabled,
                      ),
                    ),
                  );
                },
        ),
      ],
    );
  }
}
