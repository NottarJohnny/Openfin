import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_error_message_resolver.dart';
import '../../providers/components/component_registry_provider.dart';
import '../../providers/components/component_variant_preferences_notifier.dart';
import '../../state/component_variant_preferences_view_state.dart';
import 'component_slot_family_card_widget.dart';
import 'media_carousel_live_preview_widget.dart';

/// Level-2 Settings section rendered inside `UiSlotIds.settingsComponents`
/// (gated by `FeatureFlagIds.settingsSectionComponentVariants`).
///
/// Lists every registered customizable component family from
/// [componentRegistryProvider] alongside the interactive live preview
/// ([MediaCarouselLivePreviewWidget]). Uses `context.isOpenfinSplitLayout` to
/// arrange the selector and live preview side by side on landscape tablets and
/// desktop (`>= 600dp`), and stacked vertically on compact / portrait viewports.
final class ComponentVariantsSectionWidget extends ConsumerWidget {
  /// Creates a [ComponentVariantsSectionWidget].
  ///
  /// When [slotId] is provided, only that single registered component slot is
  /// rendered (for example, `ComponentSlotIds.mediaCarousel` inside the
  /// **UI Components → General** tab). When omitted, all registered slots are
  /// displayed.
  const ComponentVariantsSectionWidget({
    this.slotId,
    this.showResetButton = true,
    super.key,
  });

  /// Optional `ComponentSlotIds` filter restricting this section to a single
  /// component family.
  final String? slotId;

  /// Forwarded to each [ComponentSlotFamilyCardWidget] to control whether the
  /// inline per-card Reset button is shown.
  final bool showResetButton;

  /// Proportional flex weights balancing the variant selector column against
  /// the live carousel preview column on landscape split viewports.
  static const int _selectorColumnFlex = 46;
  static const int _previewColumnFlex = 54;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ComponentRegistry componentRegistry = ref.watch(
      componentRegistryProvider,
    );
    final ComponentVariantPreferencesViewState preferencesState = ref.watch(
      componentVariantPreferencesProvider,
    );
    final ComponentVariantPreferencesNotifier preferencesNotifier = ref.read(
      componentVariantPreferencesProvider.notifier,
    );
    final bool isSplitLayout = context.isOpenfinSplitLayout;
    final List<ComponentSlotDescriptor> registeredSlots = slotId == null
        ? componentRegistry.registeredSlots
        : <ComponentSlotDescriptor>[?componentRegistry.findSlotById(slotId!)];
    final bool hasMediaCarouselSlot =
        (slotId == null || slotId == ComponentSlotIds.mediaCarousel) &&
        componentRegistry.findSlotById(ComponentSlotIds.mediaCarousel) != null;

    final Widget selectorColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (
          int slotIndex = 0;
          slotIndex < registeredSlots.length;
          slotIndex++
        ) ...<Widget>[
          ComponentSlotFamilyCardWidget(
            slot: registeredSlots[slotIndex],
            showResetButton: showResetButton,
          ),
          if (slotIndex < registeredSlots.length - 1)
            const SizedBox(height: OpenfinSpacing.medium),
        ],
      ],
    );

    return Column(
      key: const ValueKey<String>('component_variants_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.componentVariantsSectionTitle,
          subtitle: localizations.componentVariantsSectionSubtitle,
        ),
        if (preferencesState.lastError != null) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.medium),
          GlassNoticeBannerWidget(
            title: localizations.errorBannerTitle,
            message: SettingsErrorMessageResolver.resolve(
              localizations: localizations,
              error: preferencesState.lastError!,
            ),
            tone: GlassStatusTone.danger,
            icon: Icons.error_outline_rounded,
            dismissLabel: localizations.errorBannerDismissButton,
            onDismiss: preferencesNotifier.dismissError,
          ),
        ],
        const SizedBox(height: OpenfinSpacing.medium),
        if (isSplitLayout && hasMediaCarouselSlot)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(flex: _selectorColumnFlex, child: selectorColumn),
              const SizedBox(width: OpenfinSpacing.medium),
              const Expanded(
                flex: _previewColumnFlex,
                child: MediaCarouselLivePreviewWidget(),
              ),
            ],
          )
        else ...<Widget>[
          selectorColumn,
          if (hasMediaCarouselSlot) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            const MediaCarouselLivePreviewWidget(),
          ],
        ],
      ],
    );
  }
}
