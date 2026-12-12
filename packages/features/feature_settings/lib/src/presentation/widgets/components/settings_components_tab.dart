/// Theme tabs displayed inside **Settings → UI Components**.
enum SettingsComponentsTab {
  /// Shared cross-app component variants such as the Media Carousel and its
  /// live preview, plus the extensible `settings.components.general` slot.
  general,

  /// Catalogue-specific component customization slot and empty state.
  catalogue,

  /// Library-specific component customization slot and empty state.
  library,

  /// Media Detail metadata pill visibility toggles (all 10 families),
  /// `media.detail` variant selector, scoped reset, and extensible slot.
  mediaDetail,

  /// Video Player HUD variant selector, text subtitle appearance customization
  /// with live preview, scoped reset, and extensible slot.
  player,
}
