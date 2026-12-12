import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/component_variant_label_resolver.dart';
import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/components/component_variant_preferences_notifier.dart';
import '../../providers/components/resolved_component_variant_provider.dart';
import '../../state/media_carousel_preview_mode.dart';
import 'media_carousel_preview_sample_factory.dart';
import 'media_carousel_variant_widget_factory.dart';

/// Interactive live preview Glass card inside Settings → UI Components hosting
/// the real injected `MediaCarousel` component via
/// [ComponentVariantHostWidget].
///
/// Allows users to switch between **Populated**, **Loading**, and **Empty**
/// preview states and tap sample items to verify that both `2:3` and `16:9`
/// variants execute the exact same `MediaCarouselContract` callbacks.
final class MediaCarouselLivePreviewWidget extends ConsumerStatefulWidget {
  /// Creates a [MediaCarouselLivePreviewWidget].
  const MediaCarouselLivePreviewWidget({super.key});

  @override
  ConsumerState<MediaCarouselLivePreviewWidget> createState() =>
      _MediaCarouselLivePreviewWidgetState();
}

final class _MediaCarouselLivePreviewWidgetState
    extends ConsumerState<MediaCarouselLivePreviewWidget> {
  MediaCarouselPreviewMode _previewMode = MediaCarouselPreviewMode.populated;
  String? _lastFeedbackMessage;

  void _handlePreviewModeChanged(MediaCarouselPreviewMode nextMode) {
    setState(() {
      _previewMode = nextMode;
    });
  }

  void _handleItemSelected(
    MediaCarouselItemData item,
    FeatureSettingsLocalizations localizations,
  ) {
    setState(() {
      _lastFeedbackMessage = localizations.componentPreviewItemTappedMessage(
        item.title,
      );
    });
  }

  void _handleSeeAllPressed(FeatureSettingsLocalizations localizations) {
    setState(() {
      _lastFeedbackMessage = localizations.componentPreviewSeeAllTappedMessage;
    });
  }

  void _handleDismissFeedback() {
    setState(() {
      _lastFeedbackMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;

    final ComponentVariantDescriptor activeVariant = ref.watch(
      resolvedComponentVariantProvider(ComponentSlotIds.mediaCarousel),
    );
    final ComponentVariantPreferencesNotifier preferencesNotifier = ref.read(
      componentVariantPreferencesProvider.notifier,
    );

    final List<MediaCarouselItemData> sampleItems =
        _previewMode == MediaCarouselPreviewMode.populated
        ? MediaCarouselPreviewSampleFactory.buildSampleItems(
            localizations: localizations,
            colorScheme: colorScheme,
            glassTheme: glassTheme,
          )
        : const <MediaCarouselItemData>[];

    final MediaCarouselContract carouselContract = MediaCarouselContract(
      sectionTitle: localizations.componentPreviewCarouselTitle,
      sectionSubtitle: localizations.componentPreviewCarouselSubtitle,
      items: sampleItems,
      isLoading: _previewMode == MediaCarouselPreviewMode.loading,
      emptyTitle: localizations.componentPreviewEmptyTitle,
      emptyMessage: localizations.componentPreviewEmptyMessage,
      seeAllLabel: localizations.componentPreviewSeeAllLabel,
      onSeeAllPressed: () => _handleSeeAllPressed(localizations),
      onItemSelected: (MediaCarouselItemData selectedItem) =>
          _handleItemSelected(selectedItem, localizations),
    );

    final String activeVariantTitle =
        ComponentVariantLabelResolver.resolveVariantTitle(
          localizations: localizations,
          variant: activeVariant,
        );

    return GlassCardWidget(
      key: const ValueKey<String>('media_carousel_live_preview_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GlassSectionHeaderWidget(
            title: localizations.componentPreviewTitle,
            subtitle: localizations.componentPreviewSubtitle,
            trailing: GlassStatusBadgeWidget(
              label: ComponentVariantLabelResolver.resolveAspectRatioBadge(
                localizations: localizations,
                variant: activeVariant,
              ),
              tone: GlassStatusTone.info,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.medium),
          GlassSegmentedControlWidget<MediaCarouselPreviewMode>(
            key: const ValueKey<String>('media_carousel_preview_mode_selector'),
            selectedValue: _previewMode,
            isPill: true,
            onValueChanged: _handlePreviewModeChanged,
            options: <GlassSegmentedOption<MediaCarouselPreviewMode>>[
              GlassSegmentedOption<MediaCarouselPreviewMode>(
                value: MediaCarouselPreviewMode.populated,
                label: localizations.componentPreviewModePopulated,
              ),
              GlassSegmentedOption<MediaCarouselPreviewMode>(
                value: MediaCarouselPreviewMode.loading,
                label: localizations.componentPreviewModeLoading,
              ),
              GlassSegmentedOption<MediaCarouselPreviewMode>(
                value: MediaCarouselPreviewMode.empty,
                label: localizations.componentPreviewModeEmpty,
              ),
            ],
          ),
          const SizedBox(height: OpenfinSpacing.medium),
          ComponentVariantHostWidget(
            slotId: ComponentSlotIds.mediaCarousel,
            variantId: activeVariant.variantId,
            componentDisplayName: activeVariantTitle,
            isDefaultVariant: activeVariant.isDefault,
            fallbackTitle: localizations.moduleErrorFallbackTitle,
            fallbackMessage: localizations.moduleErrorFallbackMessage,
            retryLabel: localizations.moduleErrorRetryButton,
            resetToDefaultLabel:
                localizations.componentVariantErrorResetToDefaultButton,
            onResetToDefaultPressed: () {
              unawaited(
                preferencesNotifier.resetSlot(ComponentSlotIds.mediaCarousel),
              );
            },
            builder: (BuildContext _) =>
                MediaCarouselVariantWidgetFactory.create(
                  variantId: activeVariant.variantId,
                  contract: carouselContract,
                ),
          ),
          if (_lastFeedbackMessage != null) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassNoticeBannerWidget(
              key: const ValueKey<String>('media_carousel_preview_feedback'),
              title: activeVariantTitle,
              message: _lastFeedbackMessage!,
              icon: Icons.touch_app_outlined,
              dismissLabel: localizations.errorBannerDismissButton,
              onDismiss: _handleDismissFeedback,
            ),
          ],
        ],
      ),
    );
  }
}
