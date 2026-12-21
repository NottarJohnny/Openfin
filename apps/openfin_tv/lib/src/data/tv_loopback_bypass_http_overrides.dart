import 'dart:io';

import 'package:openfin_core/openfin_core.dart';

/// Minimal process-wide [HttpOverrides] ensuring every `dart:io` [HttpClient]
/// in `apps/openfin_tv` bypasses OS network proxies strictly for host loopback
/// addresses (`127.0.0.1`, `localhost`, `::1`) so `ADR-0013` WireGuard loopback
/// capability URLs never transit external proxies.
final class TvLoopbackBypassHttpOverrides extends HttpOverrides {
  /// Creates a [TvLoopbackBypassHttpOverrides].
  TvLoopbackBypassHttpOverrides();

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
