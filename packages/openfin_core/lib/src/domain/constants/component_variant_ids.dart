/// Typed identifier constants for Openfin's built-in injectable UI component
/// variants.
///
/// Variant identifiers are persisted per component slot inside
/// `ComponentVariantPreferences` and matched against registered
/// `ComponentVariantDescriptor` entries in `ComponentRegistry`.
abstract final class ComponentVariantIds {
  /// Default `2:3` vertical poster rail variant for
  /// `ComponentSlotIds.mediaCarousel`.
  static const String carouselClassicPosterRail =
      'carousel.classic_poster_rail';

  /// Wide `16:9` cinematic spotlight backdrop variant for
  /// `ComponentSlotIds.mediaCarousel`, gated by
  /// `FeatureFlagIds.componentCarouselSpotlightBackdrop`.
  static const String carouselSpotlightBackdrop = 'carousel.spotlight_backdrop';

  /// Default clean `2:3` poster header variant for
  /// `ComponentSlotIds.mediaDetail`.
  static const String detailStandardPoster = 'detail.standard_poster';

  /// Default Liquid Glass fullscreen HUD variant for
  /// `ComponentSlotIds.videoPlayerHud`.
  static const String playerHudLiquidGlass = 'player.hud.liquid_glass';
}
