import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../state/feature_flags_view_state.dart';

/// Reusable Settings section rendered inside **Settings → UI Components →
/// Media Detail** exposing the live `detail.feature.background_trailer_autoplay`
/// switch.
///
/// Automatically reflects the parent `capability.detail.trailers` state: when
/// the parent trailer capability is disabled, the switch becomes locked/inactive
/// with an explanatory localized hint so the user immediately understands why
/// ambient autoplay cannot be toggled on.
final class MediaDetailTrailerSettingsSectionWidget extends ConsumerWidget {
  /// Creates a [MediaDetailTrailerSettingsSectionWidget].
  const MediaDetailTrailerSettingsSectionWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final FeatureFlagsViewState flagsState = ref.watch(featureFlagsProvider);
    final FeatureFlagsNotifier flagsNotifier = ref.read(
      featureFlagsProvider.notifier,
    );

    FeatureFlagState? capabilityFlag;
    FeatureFlagState? autoplayFlag;
    for (final FeatureFlagState flagState in flagsState.flags) {
      if (flagState.definition.id == FeatureFlagIds.capabilityDetailTrailers) {
        capabilityFlag = flagState;
      } else if (flagState.definition.id ==
          FeatureFlagIds.detailFeatureBackgroundTrailerAutoplay) {
        autoplayFlag = flagState;
      }
    }

    final bool isTrailersCapabilityEnabled =
        capabilityFlag?.effectiveEnabled ?? true;
    final bool isAutoplayEffectiveEnabled =
        autoplayFlag?.effectiveEnabled ?? isTrailersCapabilityEnabled;
    final bool isInteractive =
        isTrailersCapabilityEnabled && !flagsState.isUpdating;

    return Column(
      key: const ValueKey<String>('settings_media_detail_trailers_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.settingsMediaDetailTrailersSectionTitle,
          subtitle: localizations.settingsMediaDetailTrailersSectionSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassCardWidget(
          padding: EdgeInsets.zero,
          child: GlassSwitchTileWidget(
            key: const ValueKey<String>(
              'settings_media_detail_background_trailer_autoplay_switch',
            ),
            title: localizations.flagDetailBackgroundTrailerAutoplayTitle,
            subtitle: isTrailersCapabilityEnabled
                ? localizations.flagDetailBackgroundTrailerAutoplayDescription
                : localizations
                      .settingsMediaDetailTrailersCapabilityDisabledHint,
            value: isAutoplayEffectiveEnabled,
            onChanged: isInteractive
                ? (bool nextEnabled) {
                    unawaited(
                      flagsNotifier.setFlag(
                        flagId: FeatureFlagIds
                            .detailFeatureBackgroundTrailerAutoplay,
                        isEnabled: nextEnabled,
                      ),
                    );
                  }
                : null,
          ),
        ),
      ],
    );
  }
}
