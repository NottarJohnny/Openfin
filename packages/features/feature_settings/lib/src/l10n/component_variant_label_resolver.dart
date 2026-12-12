import 'package:openfin_core/openfin_core.dart';

import 'generated/feature_settings_localizations.dart';

/// Resolves localized titles, descriptions, and layout aspect-ratio badges for
/// registered [ComponentSlotDescriptor] and [ComponentVariantDescriptor]
/// instances against [FeatureSettingsLocalizations].
abstract final class ComponentVariantLabelResolver {
  /// Returns the localized title for [slot].
  static String resolveSlotTitle({
    required FeatureSettingsLocalizations localizations,
    required ComponentSlotDescriptor slot,
  }) {
    return switch (slot.titleKey) {
      'componentSlotMediaCarouselTitle' =>
        localizations.componentSlotMediaCarouselTitle,
      'componentSlotMediaDetailTitle' =>
        localizations.componentSlotMediaDetailTitle,
      'componentSlotVideoPlayerHudTitle' =>
        localizations.componentSlotVideoPlayerHudTitle,
      _ => slot.slotId,
    };
  }

  /// Returns the localized description for [slot].
  static String resolveSlotDescription({
    required FeatureSettingsLocalizations localizations,
    required ComponentSlotDescriptor slot,
  }) {
    return switch (slot.descriptionKey) {
      'componentSlotMediaCarouselDescription' =>
        localizations.componentSlotMediaCarouselDescription,
      'componentSlotMediaDetailDescription' =>
        localizations.componentSlotMediaDetailDescription,
      'componentSlotVideoPlayerHudDescription' =>
        localizations.componentSlotVideoPlayerHudDescription,
      _ => slot.descriptionKey,
    };
  }

  /// Returns the localized title for [variant].
  static String resolveVariantTitle({
    required FeatureSettingsLocalizations localizations,
    required ComponentVariantDescriptor variant,
  }) {
    return switch (variant.titleKey) {
      'componentVariantCarouselClassicPosterTitle' =>
        localizations.componentVariantCarouselClassicPosterTitle,
      'componentVariantCarouselSpotlightBackdropTitle' =>
        localizations.componentVariantCarouselSpotlightBackdropTitle,
      'componentVariantDetailStandardPosterTitle' =>
        localizations.componentVariantDetailStandardPosterTitle,
      'componentVariantPlayerHudLiquidGlassTitle' =>
        localizations.componentVariantPlayerHudLiquidGlassTitle,
      _ => variant.variantId,
    };
  }

  /// Returns the localized description for [variant].
  static String resolveVariantDescription({
    required FeatureSettingsLocalizations localizations,
    required ComponentVariantDescriptor variant,
  }) {
    return switch (variant.descriptionKey) {
      'componentVariantCarouselClassicPosterDescription' =>
        localizations.componentVariantCarouselClassicPosterDescription,
      'componentVariantCarouselSpotlightBackdropDescription' =>
        localizations.componentVariantCarouselSpotlightBackdropDescription,
      'componentVariantDetailStandardPosterDescription' =>
        localizations.componentVariantDetailStandardPosterDescription,
      'componentVariantPlayerHudLiquidGlassDescription' =>
        localizations.componentVariantPlayerHudLiquidGlassDescription,
      _ => variant.descriptionKey,
    };
  }

  /// Returns the localized aspect-ratio / layout pill label for [variant].
  static String resolveAspectRatioBadge({
    required FeatureSettingsLocalizations localizations,
    required ComponentVariantDescriptor variant,
  }) {
    return switch (variant.aspectRatioLabelKey) {
      'componentVariantCarouselClassicPosterRatioBadge' =>
        localizations.componentVariantCarouselClassicPosterRatioBadge,
      'componentVariantCarouselSpotlightBackdropRatioBadge' =>
        localizations.componentVariantCarouselSpotlightBackdropRatioBadge,
      'componentVariantDetailStandardPosterRatioBadge' =>
        localizations.componentVariantDetailStandardPosterRatioBadge,
      'componentVariantPlayerHudLiquidGlassRatioBadge' =>
        localizations.componentVariantPlayerHudLiquidGlassRatioBadge,
      _ => variant.aspectRatioLabelKey,
    };
  }
}
