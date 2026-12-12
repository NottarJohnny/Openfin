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

  /// Supplied component slot identifier was empty or contained only whitespace.
  static const String invalidComponentSlotId =
      'OPENFIN_INVALID_COMPONENT_SLOT_ID';

  /// Supplied component variant identifier was empty or contained only
  /// whitespace.
  static const String invalidComponentVariantId =
      'OPENFIN_INVALID_COMPONENT_VARIANT_ID';

  /// Fallback code used when an unexpected internal failure occurs.
  static const String unexpected = 'OPENFIN_UNEXPECTED_ERROR';
}
