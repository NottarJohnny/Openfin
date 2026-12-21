/// Typed persistence key constants used with `LocalKeyValueStore`.
///
/// Prefixing all keys with `openfin.` avoids collisions with third-party
/// packages sharing the same local preferences store.
abstract final class OpenfinStorageKeys {
  /// JSON-encoded map of feature flag overrides (`Map<String, bool>`).
  static const String featureFlags = 'openfin.feature_flags.v1';

  /// Persisted language preference key (`system`, `en`, or `fr`).
  static const String languagePreference = 'openfin.language_preference.v1';

  /// JSON-encoded theme preferences (theme mode, 3-role accent palette, and
  /// reduced transparency flag).
  static const String themePreferences = 'openfin.theme_preferences.v1';

  /// Stable, non-sensitive per-installation Jellyfin `DeviceId` (UUID v4)
  /// reused across reconnects so re-authentication updates the same Jellyfin
  /// device entry instead of creating orphan devices.
  static const String jellyfinDeviceId = 'openfin.jellyfin.device_id.v1';

  /// JSON-encoded map of user-selected UI component variant identifiers keyed
  /// by component slot ID (`Map<String, String>`).
  static const String componentVariants = 'openfin.component_variants.v1';

  /// JSON-encoded visibility preferences for the 10 Media Detail metadata pill
  /// families and 3 Extended Metadata & Credits sections (`showCreditsCrew`,
  /// `showCreditsStudios`, `showCreditsCast`).
  static const String mediaDetailPreferences =
      'openfin.media_detail_preferences.v1';

  /// JSON-encoded subtitle appearance preferences (background visibility,
  /// background opacity, and font size) applied to text subtitles (`SRT`/`VTT`).
  static const String subtitlePreferences = 'openfin.subtitle_preferences.v1';

  /// Persisted active network transport mode (`web` or `vpn`) hydrated prior to
  /// Frame 1 so the fail-closed VPN gate is armed before any session restore.
  static const String networkTransportMode =
      'openfin.network_transport_mode.v1';
}
