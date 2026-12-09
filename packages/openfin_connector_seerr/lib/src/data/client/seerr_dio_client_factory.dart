import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/seerr_http_client_config.dart';

/// Factory constructing isolated, HTTPS-enforced `Dio` HTTP clients scoped to
/// a single canonical Seerr server base URL.
final class SeerrDioClientFactory {
  /// Creates a [SeerrDioClientFactory] using [clientConfig] and an optional
  /// [httpClientAdapter] override for deterministic unit testing without live
  /// network I/O.
  const SeerrDioClientFactory({
    this.clientConfig = const SeerrHttpClientConfig(),
    this.httpClientAdapter,
  });

  /// Timeout and header configuration applied to created `Dio` instances.
  final SeerrHttpClientConfig clientConfig;

  /// Optional custom `HttpClientAdapter` injected in unit tests.
  final HttpClientAdapter? httpClientAdapter;

  /// Creates a configured [Dio] client bound to [canonicalServerUrl].
  ///
  /// Throws an [ArgumentError] if [canonicalServerUrl] is not a valid canonical
  /// `https://` URL per [OpenfinServerUrlValidator.tryNormalizeBaseUrl].
  Dio createClient(String canonicalServerUrl) {
    final String? verifiedBaseUrl =
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(canonicalServerUrl);
    if (verifiedBaseUrl == null) {
      throw ArgumentError.value(
        canonicalServerUrl,
        'canonicalServerUrl',
        'SeerrDioClientFactory only accepts valid HTTPS base URLs.',
      );
    }

    // WHY: RFC 3986 relative URI resolution (`Uri.resolve`) drops the last path
    // segment of `baseUrl` unless `baseUrl` ends with `/`. Appending `/` here
    // guarantees that a reverse-proxy subpath such as
    // `https://media.example.com:8443/seerr` + relative `api/v1/status`
    // resolves cleanly to `https://media.example.com:8443/seerr/api/v1/status`.
    final String trailingSlashBaseUrl = '$verifiedBaseUrl/';

    final Dio dioClient = Dio(
      BaseOptions(
        baseUrl: trailingSlashBaseUrl,
        connectTimeout: clientConfig.connectTimeout,
        sendTimeout: clientConfig.sendTimeout,
        receiveTimeout: clientConfig.receiveTimeout,
        headers: <String, Object?>{
          Headers.acceptHeader: Headers.jsonContentType,
          'User-Agent': clientConfig.userAgent,
        },
      ),
    );

    final HttpClientAdapter? adapterOverride = httpClientAdapter;
    if (adapterOverride != null) {
      dioClient.httpClientAdapter = adapterOverride;
    }

    return dioClient;
  }
}
