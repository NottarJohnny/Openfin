/// Typed localization key constants attached to `OpenfinError.localizationKey`.
///
/// UI packages resolve these keys against their localized ARB bundles so core
/// services never embed untranslated or hardcoded end-user copy.
abstract final class OpenfinErrorLocalizationKeys {
  /// Localization key for blank or malformed locale tags.
  static const String invalidLocaleCode = 'errorInvalidLocaleCode';

  /// Localization key for theme preference updates with no changes specified.
  static const String emptyThemePreferencesUpdate =
      'errorEmptyThemePreferencesUpdate';

  /// Localization key for media detail preference updates with no changes
  /// specified.
  static const String emptyMediaDetailPreferencesUpdate =
      'errorEmptyMediaDetailPreferencesUpdate';

  /// Localization key for subtitle preference updates with no changes
  /// specified.
  static const String emptySubtitlePreferencesUpdate =
      'errorEmptySubtitlePreferencesUpdate';

  /// Localization key for out-of-range subtitle appearance preference values.
  static const String invalidSubtitlePreferences =
      'errorInvalidSubtitlePreferences';

  /// Localization key for invalid or non-opaque accent color values.
  static const String invalidAccentColor = 'errorInvalidAccentColor';

  /// Localization key for attempts to disable a core-required module flag.
  static const String coreModuleCannotBeDisabled =
      'errorCoreModuleCannotBeDisabled';

  /// Localization key for unknown or unregistered feature flag lookups.
  static const String featureFlagNotFound = 'errorFeatureFlagNotFound';

  /// Localization key for attempts to mutate a feature flag outside its
  /// declared [OpenfinAppPlatform] scope.
  static const String featureFlagUnsupportedOnPlatform =
      'errorFeatureFlagUnsupportedOnPlatform';

  /// Localization key for corrupted local preferences recovered with defaults.
  static const String preferencesStorageCorrupted =
      'errorPreferencesStorageCorrupted';

  /// Localization key for failed local preference writes.
  static const String preferencesStorageWriteFailed =
      'errorPreferencesStorageWriteFailed';

  /// Localization key for blank or non-HTTPS server base URLs.
  static const String invalidServerUrl = 'errorInvalidServerUrl';

  /// Localization key for incomplete server session identity or token fields.
  static const String invalidServerCredentials =
      'errorInvalidServerCredentials';

  /// Localization key for corrupted encrypted server session records.
  static const String secureCredentialsCorrupted =
      'errorSecureCredentialsCorrupted';

  /// Localization key for locked or unreadable OS encrypted keyring reads.
  static const String secureStorageReadFailed = 'errorSecureStorageReadFailed';

  /// Localization key for failed OS encrypted keyring writes or deletions.
  static const String secureStorageWriteFailed =
      'errorSecureStorageWriteFailed';

  /// Localization key for explicit cleartext `http://` URLs rejected by Openfin.
  static const String insecureHttpUrlRejected = 'errorInsecureHttpUrlRejected';

  /// Localization key for uninitialized Seerr servers (`initialized: false`).
  static const String seerrServerNotInitialized =
      'errorSeerrServerNotInitialized';

  /// Localization key when local login is disabled on the Seerr server.
  static const String seerrLocalLoginDisabled = 'errorSeerrLocalLoginDisabled';

  /// Localization key when Jellyfin login is unavailable on the Seerr server.
  static const String seerrJellyfinLoginUnavailable =
      'errorSeerrJellyfinLoginUnavailable';

  /// Localization key for invalid Seerr sign-in credentials.
  static const String seerrInvalidCredentials = 'errorSeerrInvalidCredentials';

  /// Localization key when Seerr sign-in omits a usable `connect.sid` cookie.
  static const String seerrMissingSessionCookie =
      'errorSeerrMissingSessionCookie';

  /// Localization key when a persisted Seerr session expires (`401`).
  static const String seerrSessionExpired = 'errorSeerrSessionExpired';

  /// Localization key when an authenticated Seerr user receives `403`.
  static const String seerrInsufficientPermissions =
      'errorSeerrInsufficientPermissions';

  /// Localization key when the Seerr server cannot be reached over the network.
  static const String seerrServerUnreachable = 'errorSeerrServerUnreachable';

  /// Localization key when a Seerr HTTP request times out.
  static const String seerrServerTimeout = 'errorSeerrServerTimeout';

  /// Localization key when TLS certificate verification fails for Seerr.
  static const String seerrTlsCertificateError =
      'errorSeerrTlsCertificateError';

  /// Localization key when Seerr returns a `5xx` or malformed payload.
  static const String seerrUnexpectedResponse = 'errorSeerrUnexpectedResponse';

  /// Localization key when no Seerr connector implementation is wired.
  static const String seerrConnectorNotConfigured =
      'errorSeerrConnectorNotConfigured';

  /// Localization key when a requested Seerr media record was not found.
  static const String seerrMediaNotFound = 'errorSeerrMediaNotFound';

  /// Localization key for uninitialized Jellyfin servers
  /// (`StartupWizardCompleted: false`).
  static const String jellyfinServerNotInitialized =
      'errorJellyfinServerNotInitialized';

  /// Localization key for invalid Jellyfin sign-in credentials.
  static const String jellyfinInvalidCredentials =
      'errorJellyfinInvalidCredentials';

  /// Localization key when Jellyfin sign-in omits a usable `AccessToken`.
  static const String jellyfinMissingAccessToken =
      'errorJellyfinMissingAccessToken';

  /// Localization key when a persisted Jellyfin session expires (`401`).
  static const String jellyfinSessionExpired = 'errorJellyfinSessionExpired';

  /// Localization key when an authenticated Jellyfin user receives `403`.
  static const String jellyfinInsufficientPermissions =
      'errorJellyfinInsufficientPermissions';

  /// Localization key when the Jellyfin server cannot be reached over the
  /// network.
  static const String jellyfinServerUnreachable =
      'errorJellyfinServerUnreachable';

  /// Localization key when a Jellyfin HTTP request times out.
  static const String jellyfinServerTimeout = 'errorJellyfinServerTimeout';

  /// Localization key when TLS certificate verification fails for Jellyfin.
  static const String jellyfinTlsCertificateError =
      'errorJellyfinTlsCertificateError';

  /// Localization key when Jellyfin returns a `5xx` or malformed payload.
  static const String jellyfinUnexpectedResponse =
      'errorJellyfinUnexpectedResponse';

  /// Localization key when no Jellyfin connector implementation is wired.
  static const String jellyfinConnectorNotConfigured =
      'errorJellyfinConnectorNotConfigured';

  /// Localization key when a requested Jellyfin item was not found.
  static const String jellyfinItemNotFound = 'errorJellyfinItemNotFound';

  /// Localization key when Jellyfin returned no playable media source for the
  /// requested item.
  static const String jellyfinNoPlayableMediaSource =
      'errorJellyfinNoPlayableMediaSource';

  /// Localization key when Quick Connect is disabled on the Jellyfin server.
  static const String jellyfinQuickConnectDisabled =
      'errorJellyfinQuickConnectDisabled';

  /// Localization key when a Jellyfin Quick Connect code expires before
  /// approval.
  static const String jellyfinQuickConnectExpired =
      'errorJellyfinQuickConnectExpired';

  /// Localization key when Jellyfin Quick Connect fails unexpectedly.
  static const String jellyfinQuickConnectFailed =
      'errorJellyfinQuickConnectFailed';

  /// Localization key when Phone Companion LAN onboarding is unsupported on
  /// the current platform.
  static const String companionOnboardingUnsupported =
      'errorCompanionOnboardingUnsupported';

  /// Localization key when no private RFC 1918 Wi-Fi/Ethernet LAN IPv4 address
  /// is available for Phone Companion pairing.
  static const String companionOnboardingNoLocalNetwork =
      'errorCompanionOnboardingNoLocalNetwork';

  /// Localization key when starting the Phone Companion LAN HTTP listener
  /// fails.
  static const String companionOnboardingServerStartFailed =
      'errorCompanionOnboardingServerStartFailed';

  /// Localization key when a Phone Companion pairing session expires.
  static const String companionOnboardingSessionExpired =
      'errorCompanionOnboardingSessionExpired';

  /// Localization key when the TV's local network changes during Phone
  /// Companion pairing.
  static const String companionOnboardingNetworkChanged =
      'errorCompanionOnboardingNetworkChanged';

  /// Localization key when a Phone Companion submission payload is invalid.
  static const String companionOnboardingInvalidPayload =
      'errorCompanionOnboardingInvalidPayload';

  /// Localization key when no video playback engine is wired in the composition
  /// root.
  static const String playerEngineNotConfigured =
      'errorPlayerEngineNotConfigured';

  /// Localization key when the active video playback engine fails during
  /// stream loading or playback.
  static const String playerPlaybackFailed = 'errorPlayerPlaybackFailed';

  /// Localization key when a requested playback speed is out of range.
  static const String playerInvalidPlaybackSpeed =
      'errorPlayerInvalidPlaybackSpeed';

  /// Localization key when a requested seek target position is invalid.
  static const String playerInvalidSeekPosition =
      'errorPlayerInvalidSeekPosition';

  /// Localization key when a device control (such as PiP) is unsupported on
  /// the host platform.
  static const String playerDeviceControlUnsupported =
      'errorPlayerDeviceControlUnsupported';

  /// Localization key when a host platform device control operation fails.
  static const String playerDeviceControlFailed =
      'errorPlayerDeviceControlFailed';

  /// Localization key when video casting is not supported on the host platform.
  static const String playerCastUnsupported = 'errorPlayerCastUnsupported';

  /// Localization key when local network / Cast discovery permission is denied.
  static const String playerCastPermissionDenied =
      'errorPlayerCastPermissionDenied';

  /// Localization key when the selected Cast receiver cannot be reached.
  static const String playerCastDeviceUnreachable =
      'errorPlayerCastDeviceUnreachable';

  /// Localization key when the Cast receiver fails to load the media stream.
  static const String playerCastMediaLoadFailed =
      'errorPlayerCastMediaLoadFailed';

  /// Localization key when an active Cast session is lost unexpectedly.
  static const String playerCastSessionLost = 'errorPlayerCastSessionLost';

  /// Localization key when a requested Cast receiver volume is out of range.
  static const String playerCastInvalidVolume = 'errorPlayerCastInvalidVolume';

  /// Localization key when no private RFC 1918 Wi-Fi/LAN IPv4 address is
  /// available to bind the VPN Cast relay.
  static const String playerCastVpnRelayNoLocalNetwork =
      'errorPlayerCastVpnRelayNoLocalNetwork';

  /// Localization key when the native VPN Cast relay is unavailable in the
  /// current build.
  static const String playerCastVpnRelayUnavailable =
      'errorPlayerCastVpnRelayUnavailable';

  /// Localization key when starting or maintaining the local VPN Cast relay
  /// fails.
  static const String playerCastVpnRelayStartFailed =
      'errorPlayerCastVpnRelayStartFailed';

  /// Localization key when the Android foreground keep-alive service for VPN
  /// casting fails to start.
  static const String playerCastVpnRelayForegroundServiceFailed =
      'errorPlayerCastVpnRelayForegroundServiceFailed';

  /// Localization key when a requested engine volume is outside `0.0..100.0`.
  static const String playerInvalidVolume = 'errorPlayerInvalidVolume';

  /// Localization key when no trailer stream resolver is configured in the
  /// composition root.
  static const String trailerResolverNotConfigured =
      'errorTrailerResolverNotConfigured';

  /// Localization key when direct trailer stream resolution fails.
  static const String trailerStreamResolutionFailed =
      'errorTrailerStreamResolutionFailed';

  /// Localization key when a remote trailer video is restricted or unavailable.
  static const String trailerStreamRestricted = 'errorTrailerStreamRestricted';

  /// Localization key when launching an external HTTPS URL fails.
  static const String externalUrlLaunchFailed = 'errorExternalUrlLaunchFailed';

  /// Localization key when external URL launching is unsupported on the host
  /// platform.
  static const String externalUrlLaunchUnsupported =
      'errorExternalUrlLaunchUnsupported';

  /// Localization key for blank or invalid component slot identifiers.
  static const String invalidComponentSlotId = 'errorInvalidComponentSlotId';

  /// Localization key for blank or invalid component variant identifiers.
  static const String invalidComponentVariantId =
      'errorInvalidComponentVariantId';

  /// Localization key for unrecognized network transport mode identifiers.
  static const String invalidNetworkTransportMode =
      'errorInvalidNetworkTransportMode';

  /// Localization key for malformed WireGuard `.conf` or QR payloads.
  static const String wireguardInvalidConfigFormat =
      'errorWireguardInvalidConfigFormat';

  /// Localization key for invalid 32-byte base64 WireGuard private keys.
  static const String wireguardInvalidPrivateKey =
      'errorWireguardInvalidPrivateKey';

  /// Localization key for invalid 32-byte base64 WireGuard peer public keys.
  static const String wireguardInvalidPublicKey =
      'errorWireguardInvalidPublicKey';

  /// Localization key when `[Peer] PublicKey` collides with the client's key.
  static const String wireguardDuplicateClientAndPeerKey =
      'errorWireguardDuplicateClientAndPeerKey';

  /// Localization key for invalid 32-byte base64 WireGuard preshared keys.
  static const String wireguardInvalidPresharedKey =
      'errorWireguardInvalidPresharedKey';

  /// Localization key for invalid `[Interface] Address` CIDR values.
  static const String wireguardInvalidAddressCidr =
      'errorWireguardInvalidAddressCidr';

  /// Localization key for invalid `[Interface] DNS` IP literals.
  static const String wireguardInvalidDnsAddress =
      'errorWireguardInvalidDnsAddress';

  /// Localization key for `[Interface] MTU` values outside `1280..1500`.
  static const String wireguardInvalidMtu = 'errorWireguardInvalidMtu';

  /// Localization key for invalid `[Peer] Endpoint` `host:port` values.
  static const String wireguardInvalidEndpoint =
      'errorWireguardInvalidEndpoint';

  /// Localization key for invalid `[Peer] AllowedIPs` CIDR values.
  static const String wireguardInvalidAllowedIps =
      'errorWireguardInvalidAllowedIps';

  /// Localization key for `[Peer] PersistentKeepalive` values outside
  /// `0..65535`.
  static const String wireguardInvalidKeepalive =
      'errorWireguardInvalidKeepalive';

  /// Localization key when VPN mode is active without a configured WireGuard
  /// profile.
  static const String wireguardProfileNotConfigured =
      'errorWireguardProfileNotConfigured';

  /// Localization key when VPN mode blocks traffic because the tunnel is
  /// disconnected.
  static const String wireguardNotConnected = 'errorWireguardNotConnected';

  /// Localization key when the `Noise_IKpsk2` WireGuard peer handshake times
  /// out.
  static const String wireguardHandshakeTimeout =
      'errorWireguardHandshakeTimeout';

  /// Localization key when the native `openfin_wg_netstack` library is absent
  /// on the current host ABI.
  static const String wireguardNativeEngineUnavailable =
      'errorWireguardNativeEngineUnavailable';

  /// Localization key when starting or communicating over the WireGuard tunnel
  /// fails.
  static const String wireguardTunnelConnectionFailed =
      'errorWireguardTunnelConnectionFailed';

  /// Localization key when tunnel-internal DNS resolution fails for a private
  /// server hostname.
  static const String wireguardTunnelDnsResolutionFailed =
      'errorWireguardTunnelDnsResolutionFailed';

  /// Localization key when WireGuard tunneling is inspected on Web builds.
  static const String wireguardUnsupportedOnWeb =
      'errorWireguardUnsupportedOnWeb';

  /// Localization key when `.conf` file picking or QR scanning is cancelled.
  static const String wireguardImportCancelled =
      'errorWireguardImportCancelled';

  /// Localization key when `.conf` file reading or QR payload decoding fails.
  static const String wireguardImportFailed = 'errorWireguardImportFailed';

  /// Localization key when camera permission is denied for WireGuard QR scan.
  static const String wireguardCameraPermissionDenied =
      'errorWireguardCameraPermissionDenied';

  /// Localization key when QR scanning is unavailable on camera-less devices.
  static const String wireguardQrScannerUnavailable =
      'errorWireguardQrScannerUnavailable';

  /// Localization key for disallowed public cleartext or malformed VPN Server
  /// URLs.
  static const String disallowedVpnServerUrl = 'errorDisallowedVpnServerUrl';

  /// Localization key when Web mode is active on a VPN-only server config.
  static const String missingWebModeServerUrl = 'errorMissingWebModeServerUrl';

  /// Localization key when VPN mode is active without a configured VPN Server
  /// URL.
  static const String missingVpnModeServerUrl = 'errorMissingVpnModeServerUrl';

  /// Localization key for unexpected fallback errors.
  static const String unexpected = 'errorUnexpected';
}
