import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/component_variant_label_resolver.dart';
import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/components/available_component_variants_provider.dart';
import '../../providers/components/component_variant_preferences_notifier.dart';
import '../../providers/components/resolved_component_variant_provider.dart';
import '../../state/component_variant_preferences_view_state.dart';
import 'component_variant_option_tile_widget.dart';

/// Reusable Glass card rendering the variant selector and Reset to Default
/// control for a single registered [ComponentSlotDescriptor].
///
/// Automatically scales to any future registered component family (such as
/// `media.detail` in #13) without hardcoding slot-specific layouts.
final class ComponentSlotFamilyCardWidget extends ConsumerWidget {
  /// Creates a [ComponentSlotFamilyCardWidget] for [slot].
  const ComponentSlotFamilyCardWidget({
    required this.slot,
    this.showResetButton = true,
    super.key,
  });

  /// Registered component slot family rendered by this card.
  final ComponentSlotDescriptor slot;

  /// Whether to render the inline Reset to Default button inside this card.
  ///
  /// Tabbed Settings views set this to `false` when they provide a dedicated,
  /// confirmation-gated tab-level Reset to Defaults action.
  final bool showResetButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ComponentVariantDescriptor activeVariant = ref.watch(
      resolvedComponentVariantProvider(slot.slotId),
    );
    final List<ComponentVariantDescriptor> availableVariants = ref.watch(
      availableComponentVariantsProvider(slot.slotId),
    );
    final ComponentVariantPreferencesViewState preferencesState = ref.watch(
      componentVariantPreferencesProvider,
    );
    final ComponentVariantPreferencesNotifier preferencesNotifier = ref.read(
      componentVariantPreferencesProvider.notifier,
    );

    final String slotTitle = ComponentVariantLabelResolver.resolveSlotTitle(
      localizations: localizations,
      slot: slot,
    );
    final String slotDescription =
        ComponentVariantLabelResolver.resolveSlotDescription(
          localizations: localizations,
          slot: slot,
        );
    final String activeVariantTitle =
        ComponentVariantLabelResolver.resolveVariantTitle(
          localizations: localizations,
          variant: activeVariant,
        );

    final bool canResetToDefault =
        !activeVariant.isDefault && !preferencesState.isUpdating;

    return GlassCardWidget(
      key: ValueKey<String>('component_slot_card_${slot.slotId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GlassSectionHeaderWidget(
            title: slotTitle,
            subtitle: slotDescription,
            trailing: GlassStatusBadgeWidget(
              label: activeVariantTitle,
              tone: GlassStatusTone.primary,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.medium),
          for (
            int variantIndex = 0;
            variantIndex < availableVariants.length;
            variantIndex++
          ) ...<Widget>[
            ComponentVariantOptionTileWidget(
              variantId: availableVariants[variantIndex].variantId,
              title: ComponentVariantLabelResolver.resolveVariantTitle(
                localizations: localizations,
                variant: availableVariants[variantIndex],
              ),
              description:
                  ComponentVariantLabelResolver.resolveVariantDescription(
                    localizations: localizations,
                    variant: availableVariants[variantIndex],
                  ),
              aspectRatioLabel:
                  ComponentVariantLabelResolver.resolveAspectRatioBadge(
                    localizations: localizations,
                    variant: availableVariants[variantIndex],
                  ),
              isSelected:
                  availableVariants[variantIndex].variantId ==
                  activeVariant.variantId,
              isDefault: availableVariants[variantIndex].isDefault,
              activeBadgeLabel: localizations.componentVariantActiveBadge,
              defaultBadgeLabel: localizations.componentVariantDefaultBadge,
              onSelected: preferencesState.isUpdating
                  ? null
                  : () {
                      unawaited(
                        preferencesNotifier.selectVariant(
                          slotId: slot.slotId,
                          variantId: availableVariants[variantIndex].variantId,
                        ),
                      );
                    },
            ),
            if (variantIndex < availableVariants.length - 1)
              const SizedBox(height: OpenfinSpacing.small),
          ],
          if (showResetButton) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassActionButtonWidget(
              key: ValueKey<String>('component_slot_reset_${slot.slotId}'),
              label: localizations.componentVariantResetToDefaultButton,
              icon: Icons.restart_alt_rounded,
              variant: GlassButtonVariant.secondary,
              isExpanded: true,
              onPressed: canResetToDefault
                  ? () {
                      unawaited(preferencesNotifier.resetSlot(slot.slotId));
                    }
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}
