import 'dart:io';

import 'package:openfin_core/openfin_core.dart';

/// Minimal process-wide [HttpOverrides] ensuring every `dart:io` [HttpClient]
/// — including Flutter's `NetworkImage` poster and backdrop loaders — bypasses
/// OS Wi-Fi proxies strictly for host loopback addresses (`127.0.0.1`,
/// `localhost`, `::1`).
///
/// ### Security & VPN Invariant (`ADR-0013` / Issue #54)
/// Connectors (`Dio`) already install [LoopbackProxyBypassRules] on their
/// pooled `IOHttpClientAdapter`, whereas Flutter's built-in `NetworkImage`
/// creates its own `HttpClient` via `HttpOverrides.global`. Routing loopback
/// hosts strictly to `'DIRECT'` guarantees WireGuard loopback capability URLs
/// (`http://127.0.0.1:<port>/t/<token>/...`) never transit an external Wi-Fi
/// proxy or leak their session capability token.
final class LoopbackBypassHttpOverrides extends HttpOverrides {
  /// Creates a [LoopbackBypassHttpOverrides].
  LoopbackBypassHttpOverrides();

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final HttpClient httpClient = super.createHttpClient(context);
    httpClient.findProxy = (Uri uri) {
      return LoopbackProxyBypassRules.resolveProxyDirective(
        uri,
        fallbackProxyResolver: HttpClient.findProxyFromEnvironment,
      );
    };
    return httpClient;
  }
}
