import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/jellyfin_http_client_config.dart';

/// Factory constructing isolated, HTTPS-enforced `Dio` HTTP clients scoped to
/// a single canonical Jellyfin server base URL.
final class JellyfinDioClientFactory {
  /// Creates a [JellyfinDioClientFactory] using [clientConfig] and an optional
  /// [httpClientAdapter] override for deterministic unit testing without live
  /// network I/O.
  const JellyfinDioClientFactory({
    this.clientConfig = const JellyfinHttpClientConfig(),
    this.httpClientAdapter,
  });

  /// Timeout and client identity configuration applied to created `Dio`
  /// instances.
  final JellyfinHttpClientConfig clientConfig;

  /// Optional custom `HttpClientAdapter` injected in unit tests.
  final HttpClientAdapter? httpClientAdapter;

  /// Creates a configured [Dio] client bound to [canonicalServerUrl].
  ///
  /// Throws an [ArgumentError] if [canonicalServerUrl] is neither a valid
  /// canonical `https://` URL nor a verified `127.0.0.1` loopback
  /// capability-bridge wire URL per
  /// [OpenfinServerUrlValidator.tryNormalizeWireBaseUrl].
  Dio createClient(String canonicalServerUrl) {
    final String? verifiedBaseUrl =
        OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(canonicalServerUrl);
    if (verifiedBaseUrl == null) {
      throw ArgumentError.value(
        canonicalServerUrl,
        'canonicalServerUrl',
        'JellyfinDioClientFactory only accepts valid HTTPS or verified '
            'loopback capability-bridge base URLs.',
      );
    }

    // WHY: RFC 3986 relative URI resolution (`Uri.resolve`) drops the last path
    // segment of `baseUrl` unless `baseUrl` ends with `/`. Appending `/` here
    // guarantees that a reverse-proxy subpath such as
    // `https://media.example.com:8920/jellyfin` + relative `System/Info/Public`
    // resolves cleanly to
    // `https://media.example.com:8920/jellyfin/System/Info/Public`.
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
