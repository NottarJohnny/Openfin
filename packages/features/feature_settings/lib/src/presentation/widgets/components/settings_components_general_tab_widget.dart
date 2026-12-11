import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/components/component_variant_preferences_notifier.dart';
import '../../providers/components/resolved_component_variant_provider.dart';
import '../../providers/feature_flags/settings_slot_entries_provider.dart';
import '../../state/component_variant_preferences_view_state.dart';
import 'component_variants_section_widget.dart';

/// Scrollable **General** tab inside **Settings → UI Components**.
///
/// Hosts the `media.carousel` component family selector and live interactive
/// preview, a confirmation-gated Reset to Defaults action scoped strictly to
/// `ComponentSlotIds.mediaCarousel`, and extensible entries targeting
/// `UiSlotIds.settingsComponentsGeneral` (plus legacy external
/// `UiSlotIds.settingsComponents` entries).
final class SettingsComponentsGeneralTabWidget extends ConsumerWidget {
  /// Creates a [SettingsComponentsGeneralTabWidget].
  const SettingsComponentsGeneralTabWidget({super.key});

  Future<void> _confirmAndResetGeneralComponents({
    required BuildContext context,
    required FeatureSettingsLocalizations localizations,
    required ComponentVariantPreferencesNotifier preferencesNotifier,
  }) async {
    final bool isConfirmed = await GlassConfirmationDialogWidget.show(
      context: context,
      icon: Icons.restart_alt_rounded,
      title: localizations.componentsGeneralResetDialogTitle,
      message: localizations.componentsGeneralResetDialogMessage,
      confirmLabel: localizations.componentsResetDialogConfirm,
      cancelLabel: localizations.componentsResetDialogCancel,
    );
    if (!isConfirmed || !context.mounted) {
      return;
    }
    // WHY: Scoped exclusively to ComponentSlotIds.mediaCarousel so resetting
    // General components never alters Media Detail pills, the media.detail
    // variant, Theme, Modules, or Server Integrations.
    await preferencesNotifier.resetSlot(ComponentSlotIds.mediaCarousel);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ComponentVariantDescriptor activeCarouselVariant = ref.watch(
      resolvedComponentVariantProvider(ComponentSlotIds.mediaCarousel),
    );
    final ComponentVariantPreferencesViewState preferencesState = ref.watch(
      componentVariantPreferencesProvider,
    );
    final ComponentVariantPreferencesNotifier preferencesNotifier = ref.read(
      componentVariantPreferencesProvider.notifier,
    );
    final List<GlassSlotEntry> generalSlotEntries = <GlassSlotEntry>[
      ...ref.watch(
        settingsSlotEntriesProvider(UiSlotIds.settingsComponentsGeneral),
      ),
      ...ref.watch(settingsSlotEntriesProvider(UiSlotIds.settingsComponents)),
    ];
    final double bottomDockInset = context.openfinDockBottomInset;

    final bool canResetGeneral =
        !activeCarouselVariant.isDefault && !preferencesState.isUpdating;

    return ListView(
      key: const ValueKey<String>('settings_components_general_tab_list'),
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.small,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        const ComponentVariantsSectionWidget(
          slotId: ComponentSlotIds.mediaCarousel,
          showResetButton: false,
        ),
        const SizedBox(height: OpenfinSpacing.large),
        GlassActionButtonWidget(
          key: const ValueKey<String>('components_general_reset_button'),
          label: localizations.componentsGeneralResetButton,
          icon: Icons.restart_alt_rounded,
          variant: GlassButtonVariant.secondary,
          isExpanded: true,
          onPressed: canResetGeneral
              ? () {
                  unawaited(
                    _confirmAndResetGeneralComponents(
                      context: context,
                      localizations: localizations,
                      preferencesNotifier: preferencesNotifier,
                    ),
                  );
                }
              : null,
        ),
        if (generalSlotEntries.isNotEmpty) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.extraLarge),
          GlassSlotHostWidget(
            slotId: UiSlotIds.settingsComponentsGeneral,
            entries: generalSlotEntries,
            errorFallbackTitle: localizations.moduleErrorFallbackTitle,
            errorFallbackMessage: localizations.moduleErrorFallbackMessage,
            errorRetryLabel: localizations.moduleErrorRetryButton,
          ),
        ],
      ],
    );
  }
}
