import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_error_message_resolver.dart';
import '../../providers/components/component_registry_provider.dart';
import '../../providers/components/component_variant_preferences_notifier.dart';
import '../../providers/components/resolved_component_variant_provider.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/feature_flags/settings_slot_entries_provider.dart';
import '../../providers/preferences/media_detail_preferences_notifier.dart';
import '../../state/component_variant_preferences_view_state.dart';
import '../../state/feature_flags_view_state.dart';
import '../../state/media_detail_preferences_view_state.dart';
import 'component_slot_family_card_widget.dart';
import 'media_detail_credits_toggle_list_widget.dart';
import 'media_detail_pills_toggle_list_widget.dart';
import 'media_detail_trailer_settings_section_widget.dart';

/// Scrollable **Media Detail** tab inside **Settings → UI Components**.
///
/// Hosts:
/// - Non-blocking dismissible error/recovery banners for Media Detail pill
///   preferences and component variant persistence.
/// - All 10 live metadata pill visibility switches
///   ([MediaDetailPillsToggleListWidget]).
/// - All 3 live Extended Metadata & Credits visibility switches
///   ([MediaDetailCreditsToggleListWidget]).
/// - The `media.detail` component variant selector card (when registered).
/// - A confirmation-gated Reset to Defaults button that resets all 13
///   Media Detail pill and credits toggles, the ambient trailer autoplay flag,
///   and the `media.detail` variant without touching other tabs or Settings
///   categories.
/// - Extensible `UiSlotIds.settingsComponentsMediaDetail` slot entries.
final class SettingsComponentsMediaDetailTabWidget extends ConsumerWidget {
  /// Creates a [SettingsComponentsMediaDetailTabWidget].
  const SettingsComponentsMediaDetailTabWidget({super.key});

  Future<void> _confirmAndResetMediaDetail({
    required BuildContext context,
    required FeatureSettingsLocalizations localizations,
    required MediaDetailPreferencesNotifier mediaDetailNotifier,
    required ComponentVariantPreferencesNotifier variantNotifier,
    required FeatureFlagsNotifier flagsNotifier,
    required bool shouldResetAutoplayFlag,
    required bool hasMediaDetailSlot,
  }) async {
    final bool isConfirmed = await GlassConfirmationDialogWidget.show(
      context: context,
      icon: Icons.restart_alt_rounded,
      title: localizations.componentsMediaDetailResetDialogTitle,
      message: localizations.componentsMediaDetailResetDialogMessage,
      confirmLabel: localizations.componentsResetDialogConfirm,
      cancelLabel: localizations.componentsResetDialogCancel,
    );
    if (!isConfirmed || !context.mounted) {
      return;
    }
    // WHY: Resetting the Media Detail tab atomically restores all 13 metadata
    // pill and credits switches, the ambient trailer autoplay flag (back to
    // default ON), and the media.detail component variant while leaving other
    // tabs intact.
    await mediaDetailNotifier.resetToDefaults();
    if (shouldResetAutoplayFlag) {
      await flagsNotifier.setFlag(
        flagId: FeatureFlagIds.detailFeatureBackgroundTrailerAutoplay,
        isEnabled: true,
      );
    }
    if (hasMediaDetailSlot) {
      await variantNotifier.resetSlot(ComponentSlotIds.mediaDetail);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final MediaDetailPreferencesViewState mediaDetailState = ref.watch(
      mediaDetailPreferencesProvider,
    );
    final MediaDetailPreferencesNotifier mediaDetailNotifier = ref.read(
      mediaDetailPreferencesProvider.notifier,
    );
    final ComponentRegistry componentRegistry = ref.watch(
      componentRegistryProvider,
    );
    final ComponentSlotDescriptor? mediaDetailSlot = componentRegistry
        .findSlotById(ComponentSlotIds.mediaDetail);
    final ComponentVariantPreferencesViewState variantState = ref.watch(
      componentVariantPreferencesProvider,
    );
    final ComponentVariantPreferencesNotifier variantNotifier = ref.read(
      componentVariantPreferencesProvider.notifier,
    );
    final FeatureFlagsViewState flagsState = ref.watch(featureFlagsProvider);
    final FeatureFlagsNotifier flagsNotifier = ref.read(
      featureFlagsProvider.notifier,
    );
    FeatureFlagState? autoplayFlag;
    for (final FeatureFlagState flagState in flagsState.flags) {
      if (flagState.definition.id ==
          FeatureFlagIds.detailFeatureBackgroundTrailerAutoplay) {
        autoplayFlag = flagState;
        break;
      }
    }
    final bool isAutoplayFlagDefault = autoplayFlag?.storedEnabled ?? true;
    final bool isMediaDetailVariantDefault = mediaDetailSlot == null
        ? true
        : ref
              .watch(
                resolvedComponentVariantProvider(ComponentSlotIds.mediaDetail),
              )
              .isDefault;
    final List<GlassSlotEntry> mediaDetailSlotEntries = ref.watch(
      settingsSlotEntriesProvider(UiSlotIds.settingsComponentsMediaDetail),
    );
    final double bottomDockInset = context.openfinDockBottomInset;

    final bool areAllMediaDetailDefaults =
        mediaDetailState.preferences ==
            MediaDetailDisplayPreferences.defaults &&
        isAutoplayFlagDefault &&
        isMediaDetailVariantDefault;
    final bool canResetMediaDetail =
        !areAllMediaDetailDefaults &&
        !mediaDetailState.isUpdating &&
        !variantState.isUpdating &&
        !flagsState.isUpdating;

    return ListView(
      key: const ValueKey<String>('settings_components_media_detail_tab_list'),
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.small,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        if (mediaDetailState.lastError != null) ...<Widget>[
          GlassNoticeBannerWidget(
            key: const ValueKey<String>(
              'media_detail_preferences_error_banner',
            ),
            title: localizations.errorBannerTitle,
            message: SettingsErrorMessageResolver.resolve(
              localizations: localizations,
              error: mediaDetailState.lastError!,
            ),
            tone: GlassStatusTone.danger,
            icon: Icons.error_outline_rounded,
            dismissLabel: localizations.errorBannerDismissButton,
            onDismiss: mediaDetailNotifier.dismissError,
          ),
          const SizedBox(height: OpenfinSpacing.medium),
        ],
        if (variantState.lastError != null) ...<Widget>[
          GlassNoticeBannerWidget(
            key: const ValueKey<String>(
              'media_detail_variant_preferences_error_banner',
            ),
            title: localizations.errorBannerTitle,
            message: SettingsErrorMessageResolver.resolve(
              localizations: localizations,
              error: variantState.lastError!,
            ),
            tone: GlassStatusTone.danger,
            icon: Icons.error_outline_rounded,
            dismissLabel: localizations.errorBannerDismissButton,
            onDismiss: variantNotifier.dismissError,
          ),
          const SizedBox(height: OpenfinSpacing.medium),
        ],
        const MediaDetailTrailerSettingsSectionWidget(),
        const SizedBox(height: OpenfinSpacing.extraLarge),
        const MediaDetailPillsToggleListWidget(),
        const SizedBox(height: OpenfinSpacing.extraLarge),
        const MediaDetailCreditsToggleListWidget(),
        if (mediaDetailSlot != null) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.extraLarge),
          ComponentSlotFamilyCardWidget(
            slot: mediaDetailSlot,
            showResetButton: false,
          ),
        ],
        const SizedBox(height: OpenfinSpacing.large),
        GlassActionButtonWidget(
          key: const ValueKey<String>('components_media_detail_reset_button'),
          label: localizations.componentsMediaDetailResetButton,
          icon: Icons.restart_alt_rounded,
          variant: GlassButtonVariant.secondary,
          isExpanded: true,
          onPressed: canResetMediaDetail
              ? () {
                  unawaited(
                    _confirmAndResetMediaDetail(
                      context: context,
                      localizations: localizations,
                      mediaDetailNotifier: mediaDetailNotifier,
                      variantNotifier: variantNotifier,
                      flagsNotifier: flagsNotifier,
                      shouldResetAutoplayFlag: !isAutoplayFlagDefault,
                      hasMediaDetailSlot: mediaDetailSlot != null,
                    ),
                  );
                }
              : null,
        ),
        if (mediaDetailSlotEntries.isNotEmpty) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.extraLarge),
          GlassSlotHostWidget(
            slotId: UiSlotIds.settingsComponentsMediaDetail,
            entries: mediaDetailSlotEntries,
            errorFallbackTitle: localizations.moduleErrorFallbackTitle,
            errorFallbackMessage: localizations.moduleErrorFallbackMessage,
            errorRetryLabel: localizations.moduleErrorRetryButton,
          ),
        ],
      ],
    );
  }
}
