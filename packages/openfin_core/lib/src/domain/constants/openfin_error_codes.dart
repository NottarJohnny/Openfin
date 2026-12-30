/// Typed, machine-readable error code constants attached to `OpenfinError.code`.
///
/// Centralizing error codes eliminates raw string literals across services,
/// tests, and telemetry layers.
abstract final class OpenfinErrorCodes {
  /// Supplied locale tag was empty or contained only whitespace.
  static const String invalidLocaleCode = 'OPENFIN_INVALID_LOCALE_CODE';

  /// `UpdateThemePreferencesRequest` contained no fields to change.
  static const String emptyThemePreferencesUpdate =
      'OPENFIN_EMPTY_THEME_PREFERENCES_UPDATE';

  /// `UpdateMediaDetailPreferencesRequest` contained no fields to change.
  static const String emptyMediaDetailPreferencesUpdate =
      'OPENFIN_EMPTY_MEDIA_DETAIL_PREFERENCES_UPDATE';

  /// `UpdateSubtitlePreferencesRequest` contained no fields to change.
  static const String emptySubtitlePreferencesUpdate =
      'OPENFIN_EMPTY_SUBTITLE_PREFERENCES_UPDATE';

  /// One or more supplied subtitle appearance preference values were outside
  /// their valid ranges (for example, opacity outside `0.0..1.0` or font size
  /// outside `14.0..40.0`).
  static const String invalidSubtitlePreferences =
      'OPENFIN_INVALID_SUBTITLE_PREFERENCES';

  /// One or more supplied ARGB color values failed opaque 32-bit validation.
  static const String invalidAccentColor = 'OPENFIN_INVALID_ACCENT_COLOR';

  /// Attempted to disable a feature flag belonging to a core-required module
  /// (such as `Settings`).
  static const String coreModuleCannotBeDisabled =
      'OPENFIN_CORE_MODULE_CANNOT_BE_DISABLED';

  /// Requested feature flag identifier is not registered in the active catalog.
  static const String featureFlagNotFound = 'OPENFIN_FEATURE_FLAG_NOT_FOUND';

  /// Attempted to toggle a feature flag that is not supported on the active
  /// host application platform (for example toggling a mobile-only Cast flag on
  /// Android TV or a TV-only flag on mobile).
  static const String featureFlagUnsupportedOnPlatform =
      'OPENFIN_FEATURE_FLAG_UNSUPPORTED_ON_PLATFORM';

  /// Persisted local preferences payload was corrupted or unreadable and had to
  /// be recovered using safe defaults.
  static const String preferencesStorageCorrupted =
      'OPENFIN_PREFERENCES_STORAGE_CORRUPTED';

  /// Persisting updated preferences to local storage failed.
  static const String preferencesStorageWriteFailed =
      'OPENFIN_PREFERENCES_STORAGE_WRITE_FAILED';

  /// Supplied server base URL was blank, lacked an `https` scheme, or
  /// contained disallowed userInfo, query, or fragment components.
  static const String invalidServerUrl = 'OPENFIN_INVALID_SERVER_URL';

  /// Required server session identity or secret token fields were blank.
  static const String invalidServerCredentials =
      'OPENFIN_INVALID_SERVER_CREDENTIALS';

  /// Encrypted credential record could not be decoded or failed schema checks.
  static const String secureCredentialsCorrupted =
      'OPENFIN_SECURE_CREDENTIALS_CORRUPTED';

  /// Reading from the host OS encrypted keyring failed or was locked.
  static const String secureStorageReadFailed =
      'OPENFIN_SECURE_STORAGE_READ_FAILED';

  /// Writing to or deleting from the host OS encrypted keyring failed.
  static const String secureStorageWriteFailed =
      'OPENFIN_SECURE_STORAGE_WRITE_FAILED';

  /// User explicitly entered a cleartext `http://` server URL, which Openfin
  /// blocks to enforce mandatory HTTPS transport (`ADR-0005`).
  static const String insecureHttpUrlRejected =
      'OPENFIN_INSECURE_HTTP_URL_REJECTED';

  /// Target Seerr server reported `initialized: false` during public probing.
  static const String seerrServerNotInitialized =
      'OPENFIN_SEERR_SERVER_NOT_INITIALIZED';

  /// Target Seerr server reported `localLogin: false` while attempting local
  /// account authentication.
  static const String seerrLocalLoginDisabled =
      'OPENFIN_SEERR_LOCAL_LOGIN_DISABLED';

  /// Target Seerr server explicitly reported a non-Jellyfin media server type
  /// (for example Plex or Emby) while attempting Jellyfin account sign-in.
  static const String seerrJellyfinLoginUnavailable =
      'OPENFIN_SEERR_JELLYFIN_LOGIN_UNAVAILABLE';

  /// Seerr rejected the supplied account credentials during sign-in (`401` or
  /// `403`).
  static const String seerrInvalidCredentials =
      'OPENFIN_SEERR_INVALID_CREDENTIALS';

  /// Seerr returned HTTP `200` on sign-in without a usable `connect.sid`
  /// session cookie header.
  static const String seerrMissingSessionCookie =
      'OPENFIN_SEERR_MISSING_SESSION_COOKIE';

  /// Persisted Seerr session cookie was rejected with `401 Unauthorized`.
  static const String seerrSessionExpired = 'OPENFIN_SEERR_SESSION_EXPIRED';

  /// Authenticated Seerr user lacks required permissions (`403 Forbidden`).
  static const String seerrInsufficientPermissions =
      'OPENFIN_SEERR_INSUFFICIENT_PERMISSIONS';

  /// Seerr server could not be reached due to network, DNS, or socket failure.
  static const String seerrServerUnreachable =
      'OPENFIN_SEERR_SERVER_UNREACHABLE';

  /// Seerr HTTP request exceeded the configured connection, send, or receive
  /// timeout.
  static const String seerrServerTimeout = 'OPENFIN_SEERR_SERVER_TIMEOUT';

  /// TLS handshake or server certificate verification failed while connecting
  /// to the Seerr endpoint.
  static const String seerrTlsCertificateError =
      'OPENFIN_SEERR_TLS_CERTIFICATE_ERROR';

  /// Seerr returned a `5xx` status or malformed response payload that could
  /// not be parsed into a valid domain model.
  static const String seerrUnexpectedResponse =
      'OPENFIN_SEERR_UNEXPECTED_RESPONSE';

  /// No concrete [SeerrConnectionService] implementation was wired into the
  /// composition root.
  static const String seerrConnectorNotConfigured =
      'OPENFIN_SEERR_CONNECTOR_NOT_CONFIGURED';

  /// Requested Seerr movie, series, season, or request record was not found
  /// (`404 Not Found`).
  static const String seerrMediaNotFound = 'OPENFIN_SEERR_MEDIA_NOT_FOUND';

  /// Target Jellyfin server reported `StartupWizardCompleted: false` during
  /// public probing and has not completed initial setup.
  static const String jellyfinServerNotInitialized =
      'OPENFIN_JELLYFIN_SERVER_NOT_INITIALIZED';

  /// Jellyfin rejected the supplied username or password during sign-in
  /// (`401 Unauthorized`).
  static const String jellyfinInvalidCredentials =
      'OPENFIN_JELLYFIN_INVALID_CREDENTIALS';

  /// Jellyfin returned HTTP `200` on sign-in without a usable non-empty
  /// `AccessToken`.
  static const String jellyfinMissingAccessToken =
      'OPENFIN_JELLYFIN_MISSING_ACCESS_TOKEN';

  /// Persisted Jellyfin access token was rejected with `401 Unauthorized`.
  static const String jellyfinSessionExpired =
      'OPENFIN_JELLYFIN_SESSION_EXPIRED';

  /// Authenticated Jellyfin user lacks required permissions or account is
  /// disabled (`403 Forbidden`).
  static const String jellyfinInsufficientPermissions =
      'OPENFIN_JELLYFIN_INSUFFICIENT_PERMISSIONS';

  /// Jellyfin server could not be reached due to network, DNS, or socket
  /// failure.
  static const String jellyfinServerUnreachable =
      'OPENFIN_JELLYFIN_SERVER_UNREACHABLE';

  /// Jellyfin HTTP request exceeded the configured connection, send, or
  /// receive timeout.
  static const String jellyfinServerTimeout = 'OPENFIN_JELLYFIN_SERVER_TIMEOUT';

  /// TLS handshake or server certificate verification failed while connecting
  /// to the Jellyfin endpoint.
  static const String jellyfinTlsCertificateError =
      'OPENFIN_JELLYFIN_TLS_CERTIFICATE_ERROR';

  /// Jellyfin returned a `5xx` status or malformed response payload that could
  /// not be parsed into a valid domain model.
  static const String jellyfinUnexpectedResponse =
      'OPENFIN_JELLYFIN_UNEXPECTED_RESPONSE';

  /// No concrete `JellyfinConnectionService` implementation was wired into the
  /// composition root.
  static const String jellyfinConnectorNotConfigured =
      'OPENFIN_JELLYFIN_CONNECTOR_NOT_CONFIGURED';

  /// Requested Jellyfin movie, series, season, or episode item was not found
  /// (`404 Not Found`).
  static const String jellyfinItemNotFound = 'OPENFIN_JELLYFIN_ITEM_NOT_FOUND';

  /// Jellyfin `PlaybackInfo` returned no usable Direct Play, Direct Stream, or
  /// HLS transcoding media source for the requested item.
  static const String jellyfinNoPlayableMediaSource =
      'OPENFIN_JELLYFIN_NO_PLAYABLE_MEDIA_SOURCE';

  /// Jellyfin server reported Quick Connect disabled (`QuickConnect/Enabled`
  /// returned `false` or initiation was rejected with `401`/`403`/`404`).
  static const String jellyfinQuickConnectDisabled =
      'OPENFIN_JELLYFIN_QUICK_CONNECT_DISABLED';

  /// Jellyfin Quick Connect code expired (server returned `404` during polling
  /// or local 5-minute TTL elapsed before approval).
  static const String jellyfinQuickConnectExpired =
      'OPENFIN_JELLYFIN_QUICK_CONNECT_EXPIRED';

  /// Initiating, polling, or exchanging a Jellyfin Quick Connect session failed
  /// with an unexpected protocol or server error.
  static const String jellyfinQuickConnectFailed =
      'OPENFIN_JELLYFIN_QUICK_CONNECT_FAILED';

  /// Ephemeral Phone Companion LAN onboarding server is unsupported on the
  /// active platform (such as browser-only `apps/openfin_web`).
  static const String companionOnboardingUnsupported =
      'OPENFIN_COMPANION_ONBOARDING_UNSUPPORTED';

  /// No active private RFC 1918 Wi-Fi or Ethernet IPv4 interface was available
  /// to bind the Phone Companion LAN onboarding server.
  static const String companionOnboardingNoLocalNetwork =
      'OPENFIN_COMPANION_ONBOARDING_NO_LOCAL_NETWORK';

  /// Binding or initializing the ephemeral Phone Companion LAN HTTP listener
  /// failed at the host socket layer.
  static const String companionOnboardingServerStartFailed =
      'OPENFIN_COMPANION_ONBOARDING_SERVER_START_FAILED';

  /// Phone Companion pairing session timed out after its hard 5-minute TTL or
  /// was revoked after hitting the invalid-attempt lockout limit.
  static const String companionOnboardingSessionExpired =
      'OPENFIN_COMPANION_ONBOARDING_SESSION_EXPIRED';

  /// Host LAN interface or private IPv4 address changed mid-pairing, tearing
  /// down the stale Phone Companion onboarding listener.
  static const String companionOnboardingNetworkChanged =
      'OPENFIN_COMPANION_ONBOARDING_NETWORK_CHANGED';

  /// Phone Companion submission payload was empty, exceeded the 64 KiB cap, or
  /// failed field/URL/WireGuard/capability validation.
  static const String companionOnboardingInvalidPayload =
      'OPENFIN_COMPANION_ONBOARDING_INVALID_PAYLOAD';

  /// No concrete `OpenfinPlayerEngine` implementation was wired into the
  /// active composition root.
  static const String playerEngineNotConfigured =
      'OPENFIN_PLAYER_ENGINE_NOT_CONFIGURED';

  /// The active video playback engine failed to open, decode, or control the
  /// target media stream.
  static const String playerPlaybackFailed = 'OPENFIN_PLAYER_PLAYBACK_FAILED';

  /// Requested playback speed was outside the supported `0.5..2.0` range.
  static const String playerInvalidPlaybackSpeed =
      'OPENFIN_PLAYER_INVALID_PLAYBACK_SPEED';

  /// Requested seek target position was negative or invalid.
  static const String playerInvalidSeekPosition =
      'OPENFIN_PLAYER_INVALID_SEEK_POSITION';

  /// Requested platform device control (for example Picture-in-Picture) is not
  /// supported on the current host platform or OS version.
  static const String playerDeviceControlUnsupported =
      'OPENFIN_PLAYER_DEVICE_CONTROL_UNSUPPORTED';

  /// A platform device control operation (wakelock, brightness, volume, or PiP)
  /// failed at the host OS boundary.
  static const String playerDeviceControlFailed =
      'OPENFIN_PLAYER_DEVICE_CONTROL_FAILED';

  /// Video casting (Chromecast / AirPlay) is not supported on the current host
  /// platform or build configuration.
  static const String playerCastUnsupported = 'OPENFIN_PLAYER_CAST_UNSUPPORTED';

  /// Local network or Cast discovery permission was denied by the host OS.
  static const String playerCastPermissionDenied =
      'OPENFIN_PLAYER_CAST_PERMISSION_DENIED';

  /// Selected Cast receiver device could not be reached or refused connection.
  static const String playerCastDeviceUnreachable =
      'OPENFIN_PLAYER_CAST_DEVICE_UNREACHABLE';

  /// Active Cast receiver failed to load or play the requested media stream.
  static const String playerCastMediaLoadFailed =
      'OPENFIN_PLAYER_CAST_MEDIA_LOAD_FAILED';

  /// Active Cast session disconnected unexpectedly or lost its audio/video
  /// route.
  static const String playerCastSessionLost =
      'OPENFIN_PLAYER_CAST_SESSION_LOST';

  /// Requested Cast receiver volume was outside the valid `0.0..1.0` range.
  static const String playerCastInvalidVolume =
      'OPENFIN_PLAYER_CAST_INVALID_VOLUME';

  /// No private RFC 1918 Wi-Fi or LAN IPv4 address was available on the host
  /// device to bind the session-scoped VPN Cast relay (for example on a
  /// cellular-only connection).
  static const String playerCastVpnRelayNoLocalNetwork =
      'OPENFIN_PLAYER_CAST_VPN_RELAY_NO_LOCAL_NETWORK';

  /// Embedded LAN Cast relay support is unavailable in the current platform
  /// build or loaded native `openfin_wg_netstack` library.
  static const String playerCastVpnRelayUnavailable =
      'OPENFIN_PLAYER_CAST_VPN_RELAY_UNAVAILABLE';

  /// Starting, updating, or maintaining the session-scoped VPN LAN Cast relay
  /// failed.
  static const String playerCastVpnRelayStartFailed =
      'OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED';

  /// Promoting or maintaining the Android Foreground Service required to keep
  /// VPN Cast relaying alive in the background failed.
  static const String playerCastVpnRelayForegroundServiceFailed =
      'OPENFIN_PLAYER_CAST_VPN_RELAY_FOREGROUND_SERVICE_FAILED';

  /// Requested software engine volume was outside the valid `0.0..100.0` range.
  static const String playerInvalidVolume = 'OPENFIN_PLAYER_INVALID_VOLUME';

  /// No concrete `TrailerStreamResolverService` implementation was wired into
  /// the active composition root.
  static const String trailerResolverNotConfigured =
      'OPENFIN_TRAILER_RESOLVER_NOT_CONFIGURED';

  /// Resolving a direct playable stream URL for the requested trailer failed
  /// due to network, upstream format, or timeout errors.
  static const String trailerStreamResolutionFailed =
      'OPENFIN_TRAILER_STREAM_RESOLUTION_FAILED';

  /// The target remote trailer video is unavailable or restricted (for example
  /// age-restricted, geo-blocked, private, or removed).
  static const String trailerStreamRestricted =
      'OPENFIN_TRAILER_STREAM_RESTRICTED';

  /// Launching an external HTTPS URL failed or no host OS handler accepted it.
  static const String externalUrlLaunchFailed =
      'OPENFIN_EXTERNAL_URL_LAUNCH_FAILED';

  /// No concrete `ExternalUrlLauncherService` is configured on the host
  /// platform.
  static const String externalUrlLaunchUnsupported =
      'OPENFIN_EXTERNAL_URL_LAUNCH_UNSUPPORTED';

  /// Supplied component slot identifier was empty or contained only whitespace.
  static const String invalidComponentSlotId =
      'OPENFIN_INVALID_COMPONENT_SLOT_ID';

  /// Supplied component variant identifier was empty or contained only
  /// whitespace.
  static const String invalidComponentVariantId =
      'OPENFIN_INVALID_COMPONENT_VARIANT_ID';

  /// Persisted or requested network transport mode was unrecognized.
  static const String invalidNetworkTransportMode =
      'OPENFIN_INVALID_NETWORK_TRANSPORT_MODE';

  /// WireGuard `.conf` or QR text was blank or lacked valid `[Interface]` and
  /// `[Peer]` sections.
  static const String wireguardInvalidConfigFormat =
      'OPENFIN_WIREGUARD_INVALID_CONFIG_FORMAT';

  /// WireGuard `[Interface] PrivateKey` failed canonical 32-byte Curve25519
  /// base64 validation.
  static const String wireguardInvalidPrivateKey =
      'OPENFIN_WIREGUARD_INVALID_PRIVATE_KEY';

  /// WireGuard `[Peer] PublicKey` failed canonical 32-byte Curve25519 base64
  /// validation.
  static const String wireguardInvalidPublicKey =
      'OPENFIN_WIREGUARD_INVALID_PUBLIC_KEY';

  /// WireGuard `[Peer] PublicKey` matched `[Interface] PrivateKey` or the
  /// client public key derived from `[Interface] PrivateKey`.
  static const String wireguardDuplicateClientAndPeerKey =
      'OPENFIN_WIREGUARD_DUPLICATE_CLIENT_AND_PEER_KEY';

  /// Optional WireGuard `[Peer] PresharedKey` failed canonical 32-byte base64
  /// validation.
  static const String wireguardInvalidPresharedKey =
      'OPENFIN_WIREGUARD_INVALID_PRESHARED_KEY';

  /// WireGuard `[Interface] Address` was empty or contained an invalid IPv4 or
  /// IPv6 CIDR block.
  static const String wireguardInvalidAddressCidr =
      'OPENFIN_WIREGUARD_INVALID_ADDRESS_CIDR';

  /// WireGuard `[Interface] DNS` contained an invalid IPv4 or IPv6 server
  /// literal.
  static const String wireguardInvalidDnsAddress =
      'OPENFIN_WIREGUARD_INVALID_DNS_ADDRESS';

  /// WireGuard `[Interface] MTU` fell outside the supported `1280..1500` byte
  /// range.
  static const String wireguardInvalidMtu = 'OPENFIN_WIREGUARD_INVALID_MTU';

  /// WireGuard `[Peer] Endpoint` lacked a valid `host:port` UDP authority with
  /// port in `1..65535`.
  static const String wireguardInvalidEndpoint =
      'OPENFIN_WIREGUARD_INVALID_ENDPOINT';

  /// WireGuard `[Peer] AllowedIPs` was empty or contained an invalid IPv4 or
  /// IPv6 CIDR block.
  static const String wireguardInvalidAllowedIps =
      'OPENFIN_WIREGUARD_INVALID_ALLOWED_IPS';

  /// WireGuard `[Peer] PersistentKeepalive` fell outside `0..65535` seconds.
  static const String wireguardInvalidKeepalive =
      'OPENFIN_WIREGUARD_INVALID_KEEPALIVE';

  /// VPN transport mode was requested while no WireGuard profile is stored in
  /// the secure vault.
  static const String wireguardProfileNotConfigured =
      'OPENFIN_WIREGUARD_PROFILE_NOT_CONFIGURED';

  /// Outbound server request was blocked by the fail-closed VPN gate because
  /// the WireGuard tunnel is not currently connected.
  static const String wireguardNotConnected = 'OPENFIN_WIREGUARD_NOT_CONNECTED';

  /// WireGuard failed to complete a cryptographic `Noise_IKpsk2` peer handshake
  /// (`lastHandshakeTime > 0`) within the connection timeout.
  static const String wireguardHandshakeTimeout =
      'OPENFIN_WIREGUARD_HANDSHAKE_TIMEOUT';

  /// Prebuilt native userspace `openfin_wg_netstack` FFI shared library could
  /// not be loaded on the current host ABI.
  static const String wireguardNativeEngineUnavailable =
      'OPENFIN_WIREGUARD_NATIVE_ENGINE_UNAVAILABLE';

  /// Starting, reconnecting, or proxying over the userspace WireGuard tunnel
  /// failed.
  static const String wireguardTunnelConnectionFailed =
      'OPENFIN_WIREGUARD_TUNNEL_CONNECTION_FAILED';

  /// Tunnel-internal DNS resolution via `[Interface] DNS` inside `netstack`
  /// failed to resolve the target media server hostname.
  static const String wireguardTunnelDnsResolutionFailed =
      'OPENFIN_WIREGUARD_TUNNEL_DNS_RESOLUTION_FAILED';

  /// Embedded userspace UDP WireGuard tunneling is unsupported on browser-only
  /// Web builds.
  static const String wireguardUnsupportedOnWeb =
      'OPENFIN_WIREGUARD_UNSUPPORTED_ON_WEB';

  /// User dismissed the `.conf` file picker or QR scanner without selecting a
  /// WireGuard configuration.
  static const String wireguardImportCancelled =
      'OPENFIN_WIREGUARD_IMPORT_CANCELLED';

  /// Reading an imported `.conf` file or decoding a scanned QR code failed.
  static const String wireguardImportFailed = 'OPENFIN_WIREGUARD_IMPORT_FAILED';

  /// Host OS camera permission was denied when opening the WireGuard QR code
  /// scanner.
  static const String wireguardCameraPermissionDenied =
      'OPENFIN_WIREGUARD_CAMERA_PERMISSION_DENIED';

  /// WireGuard QR scanning is unavailable on camera-less devices or platforms.
  static const String wireguardQrScannerUnavailable =
      'OPENFIN_WIREGUARD_QR_SCANNER_UNAVAILABLE';

  /// Supplied VPN Mode Server URL targeted a disallowed public cleartext
  /// `http://` endpoint or contained malformed URL components.
  static const String disallowedVpnServerUrl =
      'OPENFIN_DISALLOWED_VPN_SERVER_URL';

  /// Active transport mode is `Web`, but the connector is configured strictly
  /// with a VPN-only endpoint (`useSameUrlForVpn == false` and empty Web URL).
  static const String missingWebModeServerUrl =
      'OPENFIN_MISSING_WEB_MODE_SERVER_URL';

  /// Active transport mode is `VPN`, but the connector has
  /// `useSameUrlForVpn == false` and no configured VPN Server URL.
  static const String missingVpnModeServerUrl =
      'OPENFIN_MISSING_VPN_MODE_SERVER_URL';

  /// Fallback code used when an unexpected internal failure occurs.
  static const String unexpected = 'OPENFIN_UNEXPECTED_ERROR';
}
