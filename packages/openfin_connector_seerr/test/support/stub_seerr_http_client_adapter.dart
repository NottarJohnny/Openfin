import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Signature for deterministic HTTP response handlers used by
/// [StubSeerrHttpClientAdapter].
typedef StubSeerrHttpHandler =
    Future<ResponseBody> Function(
      RequestOptions options,
      Map<String, Object?>? jsonBody,
    );

/// Deterministic in-memory [HttpClientAdapter] for testing
/// `DioSeerrConnectionService` with zero live network I/O.
///
/// Records every [RequestOptions] passed to [fetch] and decodes optional UTF-8
/// JSON request bodies before invoking the configured [_handler].
final class StubSeerrHttpClientAdapter implements HttpClientAdapter {
  /// Creates a [StubSeerrHttpClientAdapter] backed by [handler].
  StubSeerrHttpClientAdapter(this._handler);

  final StubSeerrHttpHandler _handler;

  /// Chronological log of all HTTP requests issued through this adapter.
  final List<RequestOptions> recordedRequests = <RequestOptions>[];

  /// Chronological log of decoded JSON request bodies (or `null` when empty).
  final List<Map<String, Object?>?> recordedJsonBodies =
      <Map<String, Object?>?>[];

  /// Helper producing a UTF-8 JSON [ResponseBody] with optional headers.
  static ResponseBody jsonResponse({
    required int statusCode,
    required Object body,
    Map<String, List<String>>? headers,
  }) {
    final Map<String, List<String>> effectiveHeaders = <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      ...?headers,
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: effectiveHeaders,
    );
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    recordedRequests.add(options);

    Map<String, Object?>? decodedBody;
    if (requestStream != null) {
      final List<int> collectedBytes = <int>[];
      await for (final Uint8List chunk in requestStream) {
        collectedBytes.addAll(chunk);
      }
      if (collectedBytes.isNotEmpty) {
        final Object? parsed = jsonDecode(utf8.decode(collectedBytes));
        if (parsed is Map<String, Object?>) {
          decodedBody = parsed;
        }
      }
    }
    recordedJsonBodies.add(decodedBody);

    return _handler(options, decodedBody);
  }

  @override
  void close({bool force = false}) {}
}
