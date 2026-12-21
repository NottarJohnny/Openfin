import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/preferences/media_detail_preferences_notifier.dart';
import '../../state/feature_flags_view_state.dart';
import '../../state/media_detail_preferences_view_state.dart';

/// Reusable Settings section rendered inside **Settings → UI Components →
/// Media Detail** exposing the 3 live Extended Metadata & Credits visibility
/// switches (`showCreditsCrew`, `showCreditsStudios`, `showCreditsCast`).
///
/// Reactively observes `capability.detail.credits`: when the parent capability
/// is disabled in **Settings → Modules & Feature Flags**, all 3 switches lock
/// to an effective OFF state and display a localized [GlassNoticeBannerWidget]
/// hint without erasing the user's saved preferences.
final class MediaDetailCreditsToggleListWidget extends ConsumerWidget {
  /// Creates a [MediaDetailCreditsToggleListWidget].
  const MediaDetailCreditsToggleListWidget({super.key});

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
    final FeatureFlagsViewState flagsState = ref.watch(featureFlagsProvider);

    FeatureFlagState? creditsCapabilityFlag;
    for (final FeatureFlagState flagState in flagsState.flags) {
      if (flagState.definition.id == FeatureFlagIds.capabilityDetailCredits) {
        creditsCapabilityFlag = flagState;
        break;
      }
    }

    final bool isCreditsCapabilityEnabled =
        creditsCapabilityFlag?.effectiveEnabled ?? true;
    final MediaDetailDisplayPreferences preferences =
        preferencesState.preferences;
    final bool isInteractive =
        isCreditsCapabilityEnabled && !preferencesState.isUpdating;

    // WHY: When `capability.detail.credits` is turned OFF globally, each switch
    // displays an effective OFF value and locks (`onChanged: null`) without
    // writing to `MediaDetailPreferencesService`. Keeping the persisted
    // toggles untouched ensures re-enabling `capability.detail.credits` later
    // immediately restores the user's prior per-section selections.
    return Column(
      key: const ValueKey<String>('media_detail_credits_toggle_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.mediaDetailCreditsSectionTitle,
          subtitle: localizations.mediaDetailCreditsSectionSubtitle,
        ),
        if (!isCreditsCapabilityEnabled) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.small),
          GlassNoticeBannerWidget(
            key: const ValueKey<String>(
              'media_detail_credits_capability_disabled_hint',
            ),
            title: localizations.flagCapabilityDetailCreditsTitle,
            message:
                localizations.settingsMediaDetailCreditsCapabilityDisabledHint,
          ),
        ],
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_credits_crew_switch'),
          icon: Icons.movie_creation_outlined,
          title: localizations.mediaDetailCreditsCrewTitle,
          subtitle: localizations.mediaDetailCreditsCrewSubtitle,
          value: isCreditsCapabilityEnabled && preferences.showCreditsCrew,
          onChanged: isInteractive
              ? (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showCreditsCrew: isEnabled,
                      ),
                    ),
                  );
                }
              : null,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_credits_studios_switch'),
          icon: Icons.apartment_outlined,
          title: localizations.mediaDetailCreditsStudiosTitle,
          subtitle: localizations.mediaDetailCreditsStudiosSubtitle,
          value: isCreditsCapabilityEnabled && preferences.showCreditsStudios,
          onChanged: isInteractive
              ? (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showCreditsStudios: isEnabled,
                      ),
                    ),
                  );
                }
              : null,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassSwitchTileWidget(
          key: const ValueKey<String>('media_detail_credits_cast_switch'),
          icon: Icons.groups_outlined,
          title: localizations.mediaDetailCreditsCastTitle,
          subtitle: localizations.mediaDetailCreditsCastSubtitle,
          value: isCreditsCapabilityEnabled && preferences.showCreditsCast,
          onChanged: isInteractive
              ? (bool isEnabled) {
                  unawaited(
                    preferencesNotifier.updatePreferences(
                      UpdateMediaDetailPreferencesRequest(
                        showCreditsCast: isEnabled,
                      ),
                    ),
                  );
                }
              : null,
        ),
      ],
    );
  }
}
