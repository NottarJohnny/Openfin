import 'package:meta/meta.dart';

/// Streamed HTTP response returned by `WireguardNativeEngine` (`gVisor netstack`)
/// to `LoopbackCapabilityBridgeServer`.
///
/// Exposes [bodyStream] as a chunked `Stream<List<int>>` so multi-gigabyte 4K
/// video `Range` (`206 Partial Content`) responses stream directly to `libmpv`
/// with constant memory usage.
@immutable
final class WireguardHttpProxyResponse {
  /// Creates a [WireguardHttpProxyResponse].
  WireguardHttpProxyResponse({
    required this.statusCode,
    required Map<String, List<String>> headers,
    required this.bodyStream,
  }) : headers = Map<String, List<String>>.unmodifiable(
         headers.map(
           (String key, List<String> values) => MapEntry<String, List<String>>(
             key,
             List<String>.unmodifiable(values),
           ),
         ),
       );

  /// Upstream HTTP response status code (for example `200`, `206`, `302`, `401`).
  final int statusCode;

  /// Upstream HTTP response headers preserved for the client.
  final Map<String, List<String>> headers;

  /// Chunked response body byte stream.
  final Stream<List<int>> bodyStream;
}
