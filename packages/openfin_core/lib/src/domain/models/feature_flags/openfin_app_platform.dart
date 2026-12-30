/// Host application platform families targeted by Openfin composition shells.
///
/// Used by [FeatureFlagDefinition] and [PersistentFeatureFlagService] to scope
/// platform-specific capabilities (such as mobile-only Chromecast/AirPlay flags
/// or TV-only overscan and collapsible navigation rail flags) without leaking
/// Flutter or OS SDK types into `openfin_core`.
enum OpenfinAppPlatform {
  /// Touch-first smartphone and tablet shell (`apps/openfin_mobile`).
  mobile,

  /// 10-foot D-Pad living-room shell (`apps/openfin_tv`).
  tv,

  /// Desktop workstation shell (`apps/openfin_desktop`).
  desktop,

  /// Browser shell (`apps/openfin_web`).
  web;

  /// Platform scope including every Openfin application shell.
  static const Set<OpenfinAppPlatform> all = <OpenfinAppPlatform>{
    OpenfinAppPlatform.mobile,
    OpenfinAppPlatform.tv,
    OpenfinAppPlatform.desktop,
    OpenfinAppPlatform.web,
  };

  /// Platform scope restricted exclusively to `apps/openfin_mobile`.
  static const Set<OpenfinAppPlatform> mobileOnly = <OpenfinAppPlatform>{
    OpenfinAppPlatform.mobile,
  };

  /// Platform scope restricted exclusively to `apps/openfin_tv`.
  static const Set<OpenfinAppPlatform> tvOnly = <OpenfinAppPlatform>{
    OpenfinAppPlatform.tv,
  };

  /// Platform scope covering all native Openfin shells capable of local OS
  /// socket operations (`apps/openfin_mobile`, `apps/openfin_tv`, and
  /// `apps/openfin_desktop`), excluding browser-only `apps/openfin_web`.
  static const Set<OpenfinAppPlatform> nativeOnly = <OpenfinAppPlatform>{
    OpenfinAppPlatform.mobile,
    OpenfinAppPlatform.tv,
    OpenfinAppPlatform.desktop,
  };
}
