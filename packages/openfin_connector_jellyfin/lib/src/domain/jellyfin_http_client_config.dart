import 'package:meta/meta.dart';

/// Immutable HTTP transport and Jellyfin client identity configuration applied
/// to `Dio` clients created by `openfin_connector_jellyfin`.
@immutable
final class JellyfinHttpClientConfig {
  /// Creates a [JellyfinHttpClientConfig] with bounded timeouts and default
  /// Openfin client metadata (`MediaBrowser` authorization fields and
  /// `User-Agent`).
  const JellyfinHttpClientConfig({
    this.connectTimeout = defaultConnectTimeout,
    this.sendTimeout = defaultSendTimeout,
    this.receiveTimeout = defaultReceiveTimeout,
    this.clientName = defaultClientName,
    this.deviceName = defaultDeviceName,
    this.clientVersion = defaultClientVersion,
    this.userAgent = defaultUserAgent,
  });

  /// Default TCP/TLS connection timeout.
  static const Duration defaultConnectTimeout = Duration(seconds: 12);

  /// Default request body transmission timeout.
  static const Duration defaultSendTimeout = Duration(seconds: 12);

  /// Default response receipt timeout.
  static const Duration defaultReceiveTimeout = Duration(seconds: 15);

  /// Default Jellyfin `Client` name emitted in the `MediaBrowser` header.
  static const String defaultClientName = 'Openfin';

  /// Default Jellyfin `Device` name emitted in the `MediaBrowser` header.
  static const String defaultDeviceName = 'Openfin Client';

  /// Default Jellyfin `Version` emitted in the `MediaBrowser` header.
  static const String defaultClientVersion = '0.1.0';

  /// Default HTTP `User-Agent` header identifying Openfin to Jellyfin servers.
  static const String defaultUserAgent = 'Openfin/0.1.0 (JellyfinConnector)';

  /// Maximum duration allowed to establish a TLS connection to Jellyfin.
  final Duration connectTimeout;

  /// Maximum duration allowed to upload a request payload.
  final Duration sendTimeout;

  /// Maximum duration allowed to receive a response from Jellyfin.
  final Duration receiveTimeout;

  /// Client application name sent as `Client="..."` in the Jellyfin
  /// `MediaBrowser` authorization header.
  final String clientName;

  /// Device label sent as `Device="..."` in the Jellyfin `MediaBrowser`
  /// authorization header.
  final String deviceName;

  /// Client version sent as `Version="..."` in the Jellyfin `MediaBrowser`
  /// authorization header.
  final String clientVersion;

  /// `User-Agent` header value attached to outbound Jellyfin HTTP requests.
  final String userAgent;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinHttpClientConfig &&
        other.connectTimeout == connectTimeout &&
        other.sendTimeout == sendTimeout &&
        other.receiveTimeout == receiveTimeout &&
        other.clientName == clientName &&
        other.deviceName == deviceName &&
        other.clientVersion == clientVersion &&
        other.userAgent == userAgent;
  }

  @override
  int get hashCode => Object.hash(
    connectTimeout,
    sendTimeout,
    receiveTimeout,
    clientName,
    deviceName,
    clientVersion,
    userAgent,
  );

  @override
  String toString() {
    return 'JellyfinHttpClientConfig('
        'connectTimeout: $connectTimeout, '
        'sendTimeout: $sendTimeout, '
        'receiveTimeout: $receiveTimeout, '
        'clientName: $clientName, '
        'deviceName: $deviceName, '
        'clientVersion: $clientVersion, '
        'userAgent: $userAgent'
        ')';
  }
}
