import 'package:meta/meta.dart';

/// Immutable HTTP request descriptor forwarded by `LoopbackCapabilityBridgeServer`
/// into `WireguardNativeEngine` (`gVisor netstack`).
@immutable
final class WireguardHttpProxyRequest {
  /// Creates an immutable [WireguardHttpProxyRequest].
  WireguardHttpProxyRequest({
    required this.method,
    required this.targetUri,
    Map<String, List<String>> headers = const <String, List<String>>{},
    List<int> bodyBytes = const <int>[],
    this.followSameOriginRedirects = false,
  }) : headers = Map<String, List<String>>.unmodifiable(
         headers.map(
           (String key, List<String> values) => MapEntry<String, List<String>>(
             key,
             List<String>.unmodifiable(values),
           ),
         ),
       ),
       bodyBytes = List<int>.unmodifiable(bodyBytes);

  /// Uppercase HTTP verb (`GET`, `HEAD`, `POST`, `PUT`, `DELETE`, `OPTIONS`).
  final String method;

  /// Validated allowlisted upstream target URI dialed inside `gVisor netstack`.
  final Uri targetUri;

  /// Sanitized request headers forwarded to the upstream media server.
  final Map<String, List<String>> headers;

  /// Optional raw request body bytes for API `POST` / `PUT` / `DELETE` calls.
  final List<int> bodyBytes;

  /// Always `false` by default so `LoopbackCapabilityBridgeServer` inspects and
  /// blocks cross-origin `3xx` redirects at the anti-SSRF boundary.
  final bool followSameOriginRedirects;
}
