/// Typed identifier constants for Openfin's dynamic UI component injection
/// slots.
///
/// Each constant identifies a customizable UI component family (such as media
/// carousels or media detail views) whose active visual variant can be
/// hot-swapped at runtime through `ComponentRegistry` and
/// `ComponentVariantPreferencesService`.
abstract final class ComponentSlotIds {
  /// Injectable media carousel family (e.g., Classic Poster Rail `2:3`,
  /// Spotlight Backdrop Carousel `16:9`).
  static const String mediaCarousel = 'media.carousel';

  /// Reserved injectable media detail family (e.g., Movie & Series detail
  /// layouts introduced in downstream issue #13).
  static const String mediaDetail = 'media.detail';

  /// Injectable fullscreen video player HUD family (defaulting to
  /// `ComponentVariantIds.playerHudLiquidGlass`).
  static const String videoPlayerHud = 'video.player.hud';
}
