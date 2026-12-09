/// Builds Jellyfin `MediaBrowser` HTTP `Authorization` header values from
/// client metadata and an optional session access token.
///
/// Format:
/// - Unauthenticated:
///   `MediaBrowser Client="Openfin", Device="...", DeviceId="...", Version="..."`
/// - Authenticated:
///   `MediaBrowser Client="Openfin", Device="...", DeviceId="...", Version="...", Token="..."`
abstract final class JellyfinAuthorizationHeaderBuilder {
  /// Matches double quotes and ASCII control characters (`0x00`–`0x1F`, `0x7F`,
  /// including `\r` and `\n`).
  static final RegExp _unsafeHeaderCharacters = RegExp(r'["\x00-\x1F\x7F]');

  /// Constructs a sanitized Jellyfin `MediaBrowser` `Authorization` header
  /// string.
  ///
  /// Omit [accessToken] (or pass `null`/blank) on unauthenticated endpoints
  /// such as `POST /Users/AuthenticateByName`.
  static String buildHeader({
    required String clientName,
    required String deviceName,
    required String deviceId,
    required String clientVersion,
    String? accessToken,
  }) {
    final String safeClient = _sanitizeParameter(clientName);
    final String safeDevice = _sanitizeParameter(deviceName);
    final String safeDeviceId = _sanitizeParameter(deviceId);
    final String safeVersion = _sanitizeParameter(clientVersion);

    final StringBuffer headerBuffer = StringBuffer(
      'MediaBrowser '
      'Client="$safeClient", '
      'Device="$safeDevice", '
      'DeviceId="$safeDeviceId", '
      'Version="$safeVersion"',
    );

    // WHY: Jellyfin expects `Token` to be omitted entirely on unauthenticated
    // calls (such as `Users/AuthenticateByName`). Including an empty
    // `Token=""` parameter can trigger spurious `401` rejections on strict
    // reverse proxies and Jellyfin auth middleware.
    if (accessToken != null) {
      final String safeToken = _sanitizeParameter(accessToken);
      if (safeToken.isNotEmpty) {
        headerBuffer.write(', Token="$safeToken"');
      }
    }

    return headerBuffer.toString();
  }

  /// Strips double quotes, CR/LF line breaks, and ASCII control characters from
  /// a `MediaBrowser` header parameter value.
  ///
  /// WHY: Parameters are enclosed in double quotes inside an HTTP header line.
  /// Unescaped `"` characters would corrupt Jellyfin's parameter parser, while
  /// CR/LF or control characters could cause HTTP header injection or transport
  /// rejections.
  static String _sanitizeParameter(String rawValue) {
    return rawValue.replaceAll(_unsafeHeaderCharacters, '').trim();
  }
}
