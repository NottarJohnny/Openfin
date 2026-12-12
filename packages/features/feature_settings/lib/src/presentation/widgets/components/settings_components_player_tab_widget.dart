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
import '../../providers/feature_flags/settings_slot_entries_provider.dart';
import '../../providers/preferences/subtitle_preferences_notifier.dart';
import '../../state/component_variant_preferences_view_state.dart';
import '../../state/subtitle_preferences_view_state.dart';
import 'component_slot_family_card_widget.dart';
import 'player_subtitle_appearance_section_widget.dart';

/// Scrollable **Player** tab inside **Settings → UI Components**.
///
/// Hosts:
/// - Non-blocking dismissible error/recovery banners for subtitle appearance
///   and component variant persistence.
/// - The injectable `video.player.hud` component slot selector card.
/// - Text subtitle appearance customization with live preview
///   ([PlayerSubtitleAppearanceSectionWidget]).
/// - A confirmation-gated scoped Reset to Defaults button restoring both
///   subtitle appearance and the `video.player.hud` variant.
/// - Extensible `UiSlotIds.settingsComponentsPlayer` slot entries.
final class SettingsComponentsPlayerTabWidget extends ConsumerWidget {
  /// Creates a [SettingsComponentsPlayerTabWidget].
  const SettingsComponentsPlayerTabWidget({super.key});

  Future<void> _confirmAndResetPlayer({
    required BuildContext context,
    required FeatureSettingsLocalizations localizations,
    required SubtitlePreferencesNotifier subtitleNotifier,
    required ComponentVariantPreferencesNotifier variantNotifier,
    required bool hasPlayerHudSlot,
  }) async {
    final bool isConfirmed = await GlassConfirmationDialogWidget.show(
      context: context,
      icon: Icons.restart_alt_rounded,
      title: localizations.componentsPlayerResetDialogTitle,
      message: localizations.componentsPlayerResetDialogMessage,
      confirmLabel: localizations.componentsResetDialogConfirm,
      cancelLabel: localizations.componentsResetDialogCancel,
    );
    if (!isConfirmed || !context.mounted) {
      return;
    }
    await subtitleNotifier.resetToDefaults();
    if (hasPlayerHudSlot) {
      await variantNotifier.resetSlot(ComponentSlotIds.videoPlayerHud);
    }
  }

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
    final ComponentRegistry componentRegistry = ref.watch(
      componentRegistryProvider,
    );
    final ComponentSlotDescriptor? playerHudSlot = componentRegistry
        .findSlotById(ComponentSlotIds.videoPlayerHud);
    final ComponentVariantPreferencesViewState variantState = ref.watch(
      componentVariantPreferencesProvider,
    );
    final ComponentVariantPreferencesNotifier variantNotifier = ref.read(
      componentVariantPreferencesProvider.notifier,
    );
    final bool isPlayerHudVariantDefault = playerHudSlot == null
        ? true
        : ref
              .watch(
                resolvedComponentVariantProvider(
                  ComponentSlotIds.videoPlayerHud,
                ),
              )
              .isDefault;
    final List<GlassSlotEntry> playerSlotEntries = ref.watch(
      settingsSlotEntriesProvider(UiSlotIds.settingsComponentsPlayer),
    );
    final double bottomDockInset = context.openfinDockBottomInset;

    final bool areAllPlayerDefaults =
        subtitleState.preferences == SubtitleAppearancePreferences.defaults &&
        isPlayerHudVariantDefault;
    final bool canResetPlayer =
        !areAllPlayerDefaults &&
        !subtitleState.isUpdating &&
        !variantState.isUpdating;

    return ListView(
      key: const ValueKey<String>('settings_components_player_tab_list'),
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.small,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        if (subtitleState.lastError != null) ...<Widget>[
          GlassNoticeBannerWidget(
            key: const ValueKey<String>('subtitle_preferences_error_banner'),
            title: localizations.errorBannerTitle,
            message: SettingsErrorMessageResolver.resolve(
              localizations: localizations,
              error: subtitleState.lastError!,
            ),
            tone: GlassStatusTone.danger,
            icon: Icons.error_outline_rounded,
            dismissLabel: localizations.errorBannerDismissButton,
            onDismiss: subtitleNotifier.dismissError,
          ),
          const SizedBox(height: OpenfinSpacing.medium),
        ],
        if (variantState.lastError != null) ...<Widget>[
          GlassNoticeBannerWidget(
            key: const ValueKey<String>(
              'player_hud_variant_preferences_error_banner',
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
        if (playerHudSlot != null) ...<Widget>[
          ComponentSlotFamilyCardWidget(
            slot: playerHudSlot,
            showResetButton: false,
          ),
          const SizedBox(height: OpenfinSpacing.extraLarge),
        ],
        const PlayerSubtitleAppearanceSectionWidget(),
        const SizedBox(height: OpenfinSpacing.large),
        GlassActionButtonWidget(
          key: const ValueKey<String>('components_player_reset_button'),
          label: localizations.componentsPlayerResetButton,
          icon: Icons.restart_alt_rounded,
          variant: GlassButtonVariant.secondary,
          isExpanded: true,
          onPressed: canResetPlayer
              ? () {
                  unawaited(
                    _confirmAndResetPlayer(
                      context: context,
                      localizations: localizations,
                      subtitleNotifier: subtitleNotifier,
                      variantNotifier: variantNotifier,
                      hasPlayerHudSlot: playerHudSlot != null,
                    ),
                  );
                }
              : null,
        ),
        if (playerSlotEntries.isNotEmpty) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.extraLarge),
          GlassSlotHostWidget(
            slotId: UiSlotIds.settingsComponentsPlayer,
            entries: playerSlotEntries,
            errorFallbackTitle: localizations.moduleErrorFallbackTitle,
            errorFallbackMessage: localizations.moduleErrorFallbackMessage,
            errorRetryLabel: localizations.moduleErrorRetryButton,
          ),
        ],
      ],
    );
  }
}
