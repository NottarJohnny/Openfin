import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/seerr_http_client_config.dart';
import 'seerr_pooled_http_client_adapter_factory.dart';

/// Factory constructing HTTPS-enforced `Dio` HTTP clients scoped to a single
/// canonical Seerr server base URL while sharing a single pooled
/// [HttpClientAdapter] across calls.
///
/// ### Connection Pool Lifecycle (Issue #54)
/// - When [httpClientAdapter] is injected (for example a shared app-wide pool
///   from `openfin_mobile` or a deterministic mock adapter in unit tests), this
///   factory reuses it verbatim and **never** closes it.
/// - When [httpClientAdapter] is omitted, this factory lazily creates and
///   reuses a single owned pooled [IOHttpClientAdapter] via
///   [SeerrPooledHttpClientAdapterFactory] until [close] is called.
final class SeerrDioClientFactory {
  /// Creates a [SeerrDioClientFactory] using [clientConfig] and an optional
  /// shared [httpClientAdapter].
  SeerrDioClientFactory({
    this.clientConfig = const SeerrHttpClientConfig(),
    HttpClientAdapter? httpClientAdapter,
  }) : _injectedAdapter = httpClientAdapter;

  /// Timeout and header configuration applied to created `Dio` instances.
  final SeerrHttpClientConfig clientConfig;

  final HttpClientAdapter? _injectedAdapter;
  HttpClientAdapter? _ownedPooledAdapter;

  /// Optional externally injected `HttpClientAdapter` (shared pool or test
  /// stub).
  HttpClientAdapter? get httpClientAdapter => _injectedAdapter;

  /// Creates a configured [Dio] client bound to [canonicalServerUrl] reusing
  /// the active pooled [HttpClientAdapter].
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
        'SeerrDioClientFactory only accepts valid HTTPS or verified loopback '
            'capability-bridge base URLs.',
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

    dioClient.httpClientAdapter = _resolvePooledAdapter();
    return dioClient;
  }

  /// Closes the factory-owned pooled adapter (if lazily created) without ever
  /// closing an externally injected shared adapter.
  void close({bool force = false}) {
    final HttpClientAdapter? ownedAdapter = _ownedPooledAdapter;
    _ownedPooledAdapter = null;
    ownedAdapter?.close(force: force);
  }

  HttpClientAdapter _resolvePooledAdapter() {
    final HttpClientAdapter? injected = _injectedAdapter;
    if (injected != null) {
      return injected;
    }
    return _ownedPooledAdapter ??=
        SeerrPooledHttpClientAdapterFactory.createAdapter(
          connectionTimeout: clientConfig.connectTimeout,
        );
  }
}
