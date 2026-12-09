import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/feature_flags/settings_slot_entries_provider.dart';
import '../../state/feature_flags_view_state.dart';
import 'feature_flag_tile_widget.dart';

/// Settings Detail view for **Modules & Feature Flags** enabling live runtime
/// toggling of all registered Level-1 page modules and Level-2 UI sections,
/// with core-required lock display, parent-child dependency hints, Reset to
/// Defaults, and extensible `settings.modules` slot hosting.
final class SettingsModulesDetailView extends ConsumerWidget {
  /// Creates a [SettingsModulesDetailView].
  const SettingsModulesDetailView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final FeatureFlagsViewState flagsState = ref.watch(featureFlagsProvider);
    final FeatureFlagsNotifier flagsNotifier = ref.read(
      featureFlagsProvider.notifier,
    );
    final List<GlassSlotEntry> slotEntries = ref.watch(
      settingsSlotEntriesProvider(UiSlotIds.settingsModules),
    );
    final double bottomDockInset = context.openfinDockBottomInset;

    final List<FeatureFlagState> moduleFlags = flagsState.flags
        .where(
          (FeatureFlagState flagState) =>
              flagState.definition.scope == FeatureFlagScope.module,
        )
        .toList(growable: false);
    final List<FeatureFlagState> sectionFlags = flagsState.flags
        .where(
          (FeatureFlagState flagState) =>
              flagState.definition.scope != FeatureFlagScope.module,
        )
        .toList(growable: false);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.modulesSectionHeaderTitle,
          subtitle: localizations.modulesSectionHeaderSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        for (final FeatureFlagState flagState in moduleFlags) ...<Widget>[
          FeatureFlagTileWidget(
            flagState: flagState,
            onToggled: (bool isEnabled) {
              unawaited(
                flagsNotifier.setFlag(
                  flagId: flagState.definition.id,
                  isEnabled: isEnabled,
                ),
              );
            },
          ),
          const SizedBox(height: OpenfinSpacing.small),
        ],
        if (sectionFlags.isNotEmpty) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.large),
          GlassSectionHeaderWidget(
            title: localizations.sectionsSectionHeaderTitle,
            subtitle: localizations.sectionsSectionHeaderSubtitle,
          ),
          const SizedBox(height: OpenfinSpacing.small),
          for (final FeatureFlagState flagState in sectionFlags) ...<Widget>[
            FeatureFlagTileWidget(
              flagState: flagState,
              onToggled: (bool isEnabled) {
                unawaited(
                  flagsNotifier.setFlag(
                    flagId: flagState.definition.id,
                    isEnabled: isEnabled,
                  ),
                );
              },
            ),
            const SizedBox(height: OpenfinSpacing.small),
          ],
        ],
        const SizedBox(height: OpenfinSpacing.medium),
        GlassActionButtonWidget(
          key: const ValueKey<String>('reset_feature_flags_button'),
          label: localizations.featureFlagsResetButton,
          icon: Icons.restart_alt_rounded,
          variant: GlassButtonVariant.secondary,
          isExpanded: true,
          onPressed: flagsState.areAllDefaults
              ? null
              : () {
                  unawaited(flagsNotifier.resetToDefaults());
                },
        ),
        if (slotEntries.isNotEmpty) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.extraLarge),
          GlassSlotHostWidget(
            slotId: UiSlotIds.settingsModules,
            entries: slotEntries,
            errorFallbackTitle: localizations.moduleErrorFallbackTitle,
            errorFallbackMessage: localizations.moduleErrorFallbackMessage,
            errorRetryLabel: localizations.moduleErrorRetryButton,
          ),
        ],
      ],
    );
  }
}
