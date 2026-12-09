import 'package:meta/meta.dart';

/// Immutable HTTP transport configuration applied to `Dio` clients created by
/// `openfin_connector_seerr`.
@immutable
final class SeerrHttpClientConfig {
  /// Creates a [SeerrHttpClientConfig] with bounded timeouts and a default
  /// Openfin `User-Agent` header.
  const SeerrHttpClientConfig({
    this.connectTimeout = defaultConnectTimeout,
    this.sendTimeout = defaultSendTimeout,
    this.receiveTimeout = defaultReceiveTimeout,
    this.userAgent = defaultUserAgent,
  });

  /// Default TCP/TLS connection timeout.
  static const Duration defaultConnectTimeout = Duration(seconds: 12);

  /// Default request body transmission timeout.
  static const Duration defaultSendTimeout = Duration(seconds: 12);

  /// Default response receipt timeout.
  static const Duration defaultReceiveTimeout = Duration(seconds: 15);

  /// Default HTTP `User-Agent` header identifying Openfin to Seerr instances.
  static const String defaultUserAgent = 'Openfin/0.1.0 (SeerrConnector)';

  /// Maximum duration allowed to establish a TLS connection to Seerr.
  final Duration connectTimeout;

  /// Maximum duration allowed to upload a request payload.
  final Duration sendTimeout;

  /// Maximum duration allowed to receive a response from Seerr.
  final Duration receiveTimeout;

  /// `User-Agent` header value attached to outbound Seerr HTTP requests.
  final String userAgent;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrHttpClientConfig &&
        other.connectTimeout == connectTimeout &&
        other.sendTimeout == sendTimeout &&
        other.receiveTimeout == receiveTimeout &&
        other.userAgent == userAgent;
  }

  @override
  int get hashCode =>
      Object.hash(connectTimeout, sendTimeout, receiveTimeout, userAgent);

  @override
  String toString() {
    return 'SeerrHttpClientConfig('
        'connectTimeout: $connectTimeout, '
        'sendTimeout: $sendTimeout, '
        'receiveTimeout: $receiveTimeout, '
        'userAgent: $userAgent'
        ')';
  }
}
