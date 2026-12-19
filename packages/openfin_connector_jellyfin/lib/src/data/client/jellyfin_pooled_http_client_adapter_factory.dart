import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:openfin_core/openfin_core.dart';

/// Factory creating a long-lived, pooled [IOHttpClientAdapter] for Jellyfin
/// HTTP connectors with keep-alive socket reuse and mandatory `'DIRECT'` proxy
/// bypass for host loopback addresses (`127.0.0.1`, `localhost`, `::1`).
///
/// ### Why Pooled Adapter + Loopback Proxy Bypass? (Issue #54)
/// 1. Sharing one underlying `dart:io` [HttpClient] across Jellyfin connector
///    calls preserves TCP + TLS keep-alive pools instead of creating and
///    destroying a fresh socket pool per API request.
/// 2. Routing loopback hosts (`127.0.0.1`, `localhost`, `::1`) strictly to
///    `'DIRECT'` via [LoopbackProxyBypassRules.resolveProxyDirective] ensures
///    OS Wi-Fi proxies or PAC scripts never intercept Openfin's `ADR-0013`
///    WireGuard loopback capability bridge.
abstract final class JellyfinPooledHttpClientAdapterFactory {
  /// Maximum concurrent keep-alive connections maintained per target host.
  static const int defaultMaxConnectionsPerHost = 12;

  /// Idle duration before an unused keep-alive socket is reclaimed.
  static const Duration defaultIdleTimeout = Duration(seconds: 60);

  /// Maximum TCP/TLS connection establishment timeout.
  static const Duration defaultConnectionTimeout = Duration(seconds: 12);

  /// Creates a configured pooled [HttpClientAdapter] backed by
  /// [IOHttpClientAdapter].
  static HttpClientAdapter createAdapter({
    int maxConnectionsPerHost = defaultMaxConnectionsPerHost,
    Duration idleTimeout = defaultIdleTimeout,
    Duration connectionTimeout = defaultConnectionTimeout,
  }) {
    return IOHttpClientAdapter(
      createHttpClient: () {
        final HttpClient httpClient = HttpClient()
          ..maxConnectionsPerHost = maxConnectionsPerHost
          ..idleTimeout = idleTimeout
          ..connectionTimeout = connectionTimeout;
        httpClient.findProxy = (Uri uri) {
          return LoopbackProxyBypassRules.resolveProxyDirective(
            uri,
            fallbackProxyResolver: HttpClient.findProxyFromEnvironment,
          );
        };
        return httpClient;
      },
    );
  }
}
