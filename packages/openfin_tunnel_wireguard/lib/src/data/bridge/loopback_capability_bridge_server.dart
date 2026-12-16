import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';

import '../../domain/loopback_origin_target.dart';
import '../../domain/wireguard_http_proxy_request.dart';
import '../../domain/wireguard_http_proxy_response.dart';
import '../../domain/wireguard_native_engine.dart';
import 'constant_time_token_comparator.dart';
import 'hls_playlist_loopback_rewriter.dart';

/// Hardened `127.0.0.1:<ephemeral_port>` HTTP loopback capability bridge
/// tunneling `Dio`, Flutter `ImageProvider`, and `openfin_player` (`libmpv`)
/// traffic exclusively through `WireguardNativeEngine` (`gVisor netstack`).
///
/// ### Why Path-Prefixed Capability Tokens (`/t/<64-hex>/<slot>/...`)?
/// Unlike `Dio`, Flutter's native `NetworkImage` and C/C++ `libmpv` perform
/// multi-gigabyte HTTP `Range` seeks and relative HLS `.m3u8` segment fetches
/// directly outside Dart HTTP header interceptors. Embedding a per-session
/// 256-bit CSPRNG token in the path prefix allows all three stacks to
/// authenticate uniformly without mutating global `HttpOverrides`, while:
/// 1. Binding strictly to IPv4 loopback `127.0.0.1` (`port: 0`),
/// 2. Verifying the 256-bit token in constant time ([ConstantTimeTokenComparator]),
/// 3. Forwarding solely to registered `jellyfin` / `seerr` origins
///    ([LoopbackOriginTarget]) and rejecting cross-origin `3xx` redirects (`403`),
/// 4. Rewriting HLS `.m3u8` manifests ([HlsPlaylistLoopbackRewriter]), and
/// 5. Streaming HTTP `Range` (`206 Partial Content`) video chunks directly with
///    constant memory usage.
final class LoopbackCapabilityBridgeServer {
  /// Creates a [LoopbackCapabilityBridgeServer] delegating upstream requests to
  /// [nativeEngine].
  LoopbackCapabilityBridgeServer({required WireguardNativeEngine nativeEngine})
    : _nativeEngine = nativeEngine;

  static const int _capabilityTokenByteLength = 32;
  static const int _maxBufferedApiRequestBodyBytes = 16 * 1024 * 1024;
  static const int _maxBufferedHlsPlaylistBytes = 8 * 1024 * 1024;

  static const Set<String> _hopByHopRequestHeaders = <String>{
    'host',
    'connection',
    'keep-alive',
    'proxy-authenticate',
    'proxy-authorization',
    'te',
    'trailer',
    'transfer-encoding',
    'upgrade',
  };

  static const Set<String> _hopByHopResponseHeaders = <String>{
    'connection',
    'keep-alive',
    'proxy-authenticate',
    'proxy-authorization',
    'te',
    'trailer',
    'transfer-encoding',
    'upgrade',
  };

  static const Set<int> _redirectStatusCodes = <int>{301, 302, 303, 307, 308};

  final WireguardNativeEngine _nativeEngine;

  HttpServer? _httpServer;
  String _sessionCapabilityToken = '';
  Map<VpnOriginSlot, LoopbackOriginTarget> _allowedOriginsBySlot =
      const <VpnOriginSlot, LoopbackOriginTarget>{};

  /// Returns `true` when the loopback `HttpServer` is actively bound and armed
  /// with a valid 256-bit capability token.
  bool get isRunning =>
      _httpServer != null && _sessionCapabilityToken.isNotEmpty;

  /// Ephemeral TCP port bound on `127.0.0.1`, or `null` when stopped.
  int? get boundPort => _httpServer?.port;

  /// Capability-authenticated loopback base URL
  /// (`http://127.0.0.1:<port>/t/<64-hex-token>`), or `null` when stopped.
  String? get capabilityBaseUrl {
    final HttpServer? server = _httpServer;
    if (server == null || _sessionCapabilityToken.isEmpty) {
      return null;
    }
    return 'http://127.0.0.1:${server.port}/t/$_sessionCapabilityToken';
  }

  /// Snapshot of canonical upstream `scheme://host[:port]` origins currently
  /// allowlisted on this bridge.
  Map<VpnOriginSlot, String> get registeredCanonicalOriginsBySlot {
    return Map<VpnOriginSlot, String>.unmodifiable(<VpnOriginSlot, String>{
      for (final MapEntry<VpnOriginSlot, LoopbackOriginTarget> entry
          in _allowedOriginsBySlot.entries)
        entry.key: entry.value.canonicalOrigin,
    });
  }

  /// Starts (or restarts with a freshly rotated 256-bit CSPRNG token) the
  /// loopback HTTP server bound exclusively to `127.0.0.1:0`.
  Future<String> start({
    required Map<VpnOriginSlot, LoopbackOriginTarget> allowedOriginsBySlot,
  }) async {
    await stop();

    final String freshToken = _generate256BitHexToken();
    final HttpServer server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    server.autoCompress = false;

    _sessionCapabilityToken = freshToken;
    _allowedOriginsBySlot =
        Map<VpnOriginSlot, LoopbackOriginTarget>.unmodifiable(
          allowedOriginsBySlot,
        );
    _httpServer = server;
    unawaited(_acceptLoop(server));

    return capabilityBaseUrl!;
  }

  Future<void> _acceptLoop(HttpServer server) async {
    try {
      await for (final HttpRequest incomingRequest in server) {
        unawaited(_handleIncomingRequest(incomingRequest));
      }
    } on Object {
      // Closing `HttpServer(force: true)` terminates the accept stream cleanly.
    }
  }

  /// Atomically replaces the active [VpnOriginSlot] anti-SSRF origin allowlist
  /// without dropping existing socket listeners.
  void updateAllowedOrigins(
    Map<VpnOriginSlot, LoopbackOriginTarget> allowedOriginsBySlot,
  ) {
    _allowedOriginsBySlot =
        Map<VpnOriginSlot, LoopbackOriginTarget>.unmodifiable(
          allowedOriginsBySlot,
        );
  }

  /// Immediately invalidates the active 256-bit capability token, clears the
  /// origin allowlist, and force-closes the `127.0.0.1` `HttpServer`.
  Future<void> stop() async {
    _sessionCapabilityToken = '';
    _allowedOriginsBySlot = const <VpnOriginSlot, LoopbackOriginTarget>{};

    final HttpServer? server = _httpServer;
    _httpServer = null;
    if (server != null) {
      await server.close(force: true);
    }
  }

  Future<void> _handleIncomingRequest(HttpRequest incomingRequest) async {
    try {
      final String expectedToken = _sessionCapabilityToken;
      final List<String> segments = incomingRequest.uri.pathSegments;

      if (expectedToken.isEmpty || segments.length < 3 || segments[0] != 't') {
        await _respondSimpleStatus(
          incomingRequest.response,
          HttpStatus.forbidden,
        );
        return;
      }

      final String candidateToken = segments[1];
      if (!ConstantTimeTokenComparator.equals(candidateToken, expectedToken)) {
        await _respondSimpleStatus(
          incomingRequest.response,
          HttpStatus.forbidden,
        );
        return;
      }

      final VpnOriginSlot? slot = VpnOriginSlot.tryFromPathSegment(segments[2]);
      final LoopbackOriginTarget? originTarget = slot == null
          ? null
          : _allowedOriginsBySlot[slot];
      if (slot == null || originTarget == null) {
        await _respondSimpleStatus(
          incomingRequest.response,
          HttpStatus.forbidden,
        );
        return;
      }

      final String capabilityPrefix = '/t/$expectedToken/${slot.pathSegment}';
      final String rawPath = incomingRequest.uri.path;
      if (!rawPath.startsWith(capabilityPrefix)) {
        await _respondSimpleStatus(
          incomingRequest.response,
          HttpStatus.forbidden,
        );
        return;
      }

      String upstreamPath = rawPath.substring(capabilityPrefix.length);
      if (upstreamPath.isEmpty) {
        upstreamPath = '/';
      }
      // Block protocol-relative authority injection (`//evil.host/...`).
      if (!upstreamPath.startsWith('/') || upstreamPath.startsWith('//')) {
        await _respondSimpleStatus(
          incomingRequest.response,
          HttpStatus.forbidden,
        );
        return;
      }

      final String querySuffix = incomingRequest.uri.hasQuery
          ? '?${incomingRequest.uri.query}'
          : '';
      final Uri upstreamUri = Uri.parse(
        '${originTarget.canonicalOrigin}$upstreamPath$querySuffix',
      );

      // Anti-SSRF defense-in-depth: confirm the reconstructed target URI still
      // resolves strictly to the slot's registered canonical origin.
      final String? verifiedOrigin =
          OpenfinServerUrlValidator.extractCanonicalOrigin(
            upstreamUri.toString(),
          );
      if (verifiedOrigin != originTarget.canonicalOrigin) {
        await _respondSimpleStatus(
          incomingRequest.response,
          HttpStatus.forbidden,
        );
        return;
      }

      final bool isHlsRequestPath = upstreamPath.toLowerCase().endsWith(
        '.m3u8',
      );
      final Map<String, List<String>> forwardedHeaders = _extractRequestHeaders(
        incomingRequest.headers,
        omitAcceptEncoding: isHlsRequestPath,
      );

      final Uint8List? requestBody = await _readBoundedRequestBody(
        incomingRequest,
      );
      if (requestBody == null) {
        await _respondSimpleStatus(
          incomingRequest.response,
          HttpStatus.requestEntityTooLarge,
        );
        return;
      }

      final ObjectResult<WireguardHttpProxyResponse> proxyResult =
          await _nativeEngine.sendHttpRequest(
            WireguardHttpProxyRequest(
              method: incomingRequest.method.toUpperCase(),
              targetUri: upstreamUri,
              headers: forwardedHeaders,
              bodyBytes: requestBody,
            ),
          );

      final WireguardHttpProxyResponse? proxyResponse = proxyResult.data;
      if (proxyResult.isFailure || proxyResponse == null) {
        final String bridgeErrorCode =
            proxyResult.error?.code ??
            OpenfinErrorCodes.wireguardTunnelConnectionFailed;
        final String sanitizedDetail =
            OpenfinServerUrlValidator.redactLoopbackBridgeToken(
              proxyResult.error?.technicalMessage ??
                  'Upstream tunnel request failed.',
            );
        stderr.writeln(
          '[OpenfinVPN] Bridge ${slot.pathSegment} -> '
          '${originTarget.canonicalOrigin} failed '
          '($bridgeErrorCode): $sanitizedDetail',
        );
        await _respondSimpleStatus(
          incomingRequest.response,
          HttpStatus.badGateway,
          bridgeErrorCode: bridgeErrorCode,
        );
        return;
      }

      // Inspect 3xx redirects before forwarding any response headers so
      // cross-origin redirects are blocked at the anti-SSRF boundary.
      String? rewrittenLocationHeader;
      if (_redirectStatusCodes.contains(proxyResponse.statusCode)) {
        final String? rawLocation = _findFirstHeaderValue(
          proxyResponse.headers,
          HttpHeaders.locationHeader,
        );
        if (rawLocation != null && rawLocation.trim().isNotEmpty) {
          final String? safeLocation = _validateAndRewriteRedirectLocation(
            rawLocation: rawLocation.trim(),
            capabilityPrefix: capabilityPrefix,
            allowedOrigin: originTarget,
          );
          if (safeLocation == null) {
            await _drainStreamSilently(proxyResponse.bodyStream);
            await _respondSimpleStatus(
              incomingRequest.response,
              HttpStatus.forbidden,
            );
            return;
          }
          rewrittenLocationHeader = safeLocation;
        }
      }

      if (_isHlsPlaylistResponse(
        upstreamPath: upstreamPath,
        responseHeaders: proxyResponse.headers,
        statusCode: proxyResponse.statusCode,
      )) {
        await _forwardRewrittenHlsPlaylist(
          clientResponse: incomingRequest.response,
          proxyResponse: proxyResponse,
          capabilityPrefix: capabilityPrefix,
          allowedOrigin: originTarget,
        );
        return;
      }

      final HttpResponse clientResponse = incomingRequest.response;
      clientResponse.statusCode = proxyResponse.statusCode;
      clientResponse.bufferOutput = false;
      _copyResponseHeaders(
        sourceHeaders: proxyResponse.headers,
        targetHeaders: clientResponse.headers,
        rewrittenLocationHeader: rewrittenLocationHeader,
        overrideContentLength: null,
        statusCode: proxyResponse.statusCode,
      );

      if (incomingRequest.method.toUpperCase() == 'HEAD') {
        await _drainStreamSilently(proxyResponse.bodyStream);
        await clientResponse.close();
        return;
      }

      await clientResponse.addStream(proxyResponse.bodyStream);
      await clientResponse.close();
    } on SocketException {
      // Client (e.g., libmpv during a fast Range seek) closed the loopback
      // socket early — safe to ignore.
    } on HttpException {
      // Safe to ignore broken loopback client pipe.
    } on Object {
      try {
        await _respondSimpleStatus(
          incomingRequest.response,
          HttpStatus.badGateway,
        );
      } on Object {
        // Response headers were already committed before upstream stream abort.
      }
    }
  }

  Future<void> _forwardRewrittenHlsPlaylist({
    required HttpResponse clientResponse,
    required WireguardHttpProxyResponse proxyResponse,
    required String capabilityPrefix,
    required LoopbackOriginTarget allowedOrigin,
  }) async {
    final BytesBuilder playlistBuilder = BytesBuilder(copy: false);
    await for (final List<int> chunk in proxyResponse.bodyStream) {
      if (playlistBuilder.length + chunk.length >
          _maxBufferedHlsPlaylistBytes) {
        await _respondSimpleStatus(
          clientResponse,
          HttpStatus.requestEntityTooLarge,
        );
        return;
      }
      playlistBuilder.add(chunk);
    }

    final String decodedPlaylist = utf8.decode(
      playlistBuilder.takeBytes(),
      allowMalformed: true,
    );
    final String? rewrittenPlaylist =
        HlsPlaylistLoopbackRewriter.rewritePlaylist(
          rawPlaylist: decodedPlaylist,
          capabilityPathPrefix: capabilityPrefix,
          allowedOrigin: allowedOrigin,
        );
    if (rewrittenPlaylist == null) {
      await _respondSimpleStatus(clientResponse, HttpStatus.forbidden);
      return;
    }

    final Uint8List rewrittenBytes = utf8.encode(rewrittenPlaylist);
    clientResponse.statusCode = proxyResponse.statusCode;
    _copyResponseHeaders(
      sourceHeaders: proxyResponse.headers,
      targetHeaders: clientResponse.headers,
      rewrittenLocationHeader: null,
      overrideContentLength: rewrittenBytes.length,
      statusCode: proxyResponse.statusCode,
    );
    clientResponse.add(rewrittenBytes);
    await clientResponse.close();
  }

  static Map<String, List<String>> _extractRequestHeaders(
    HttpHeaders incomingHeaders, {
    required bool omitAcceptEncoding,
  }) {
    final Map<String, List<String>> headers = <String, List<String>>{};
    incomingHeaders.forEach((String name, List<String> values) {
      final String lowerName = name.toLowerCase();
      if (_hopByHopRequestHeaders.contains(lowerName)) {
        return;
      }
      if (omitAcceptEncoding && lowerName == HttpHeaders.acceptEncodingHeader) {
        return;
      }
      headers[name] = List<String>.unmodifiable(values);
    });
    return headers;
  }

  static Future<Uint8List?> _readBoundedRequestBody(HttpRequest request) async {
    final BytesBuilder builder = BytesBuilder(copy: false);
    await for (final List<int> chunk in request) {
      if (builder.length + chunk.length > _maxBufferedApiRequestBodyBytes) {
        return null;
      }
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  static String? _validateAndRewriteRedirectLocation({
    required String rawLocation,
    required String capabilityPrefix,
    required LoopbackOriginTarget allowedOrigin,
  }) {
    if (rawLocation.startsWith('//')) {
      return null;
    }
    if (rawLocation.startsWith('/')) {
      if (rawLocation.startsWith('$capabilityPrefix/')) {
        return rawLocation;
      }
      return '$capabilityPrefix$rawLocation';
    }

    final int colonIndex = rawLocation.indexOf(':');
    final int slashIndex = rawLocation.indexOf('/');
    final bool hasExplicitScheme =
        colonIndex > 0 && (slashIndex < 0 || colonIndex < slashIndex);
    if (hasExplicitScheme) {
      final String? redirectOrigin =
          OpenfinServerUrlValidator.extractCanonicalOrigin(rawLocation);
      if (redirectOrigin == null ||
          redirectOrigin != allowedOrigin.canonicalOrigin) {
        return null;
      }
      final Uri? parsedLocation = Uri.tryParse(rawLocation);
      if (parsedLocation == null) {
        return null;
      }
      final String path = parsedLocation.path.isEmpty
          ? '/'
          : (parsedLocation.path.startsWith('/')
                ? parsedLocation.path
                : '/${parsedLocation.path}');
      final String query = parsedLocation.hasQuery
          ? '?${parsedLocation.query}'
          : '';
      return '$capabilityPrefix$path$query';
    }

    // Relative redirect within the current directory remains inside the
    // capability prefix.
    return rawLocation;
  }

  static bool _isHlsPlaylistResponse({
    required String upstreamPath,
    required Map<String, List<String>> responseHeaders,
    required int statusCode,
  }) {
    if (statusCode < 200 || statusCode >= 300) {
      return false;
    }
    if (upstreamPath.toLowerCase().endsWith('.m3u8')) {
      return true;
    }
    final String contentType =
        (_findFirstHeaderValue(
                  responseHeaders,
                  HttpHeaders.contentTypeHeader,
                ) ??
                '')
            .toLowerCase();
    return contentType.contains('mpegurl');
  }

  static String? _findFirstHeaderValue(
    Map<String, List<String>> headers,
    String lowerTargetName,
  ) {
    for (final MapEntry<String, List<String>> entry in headers.entries) {
      if (entry.key.toLowerCase() == lowerTargetName &&
          entry.value.isNotEmpty) {
        return entry.value.first;
      }
    }
    return null;
  }

  static void _copyResponseHeaders({
    required Map<String, List<String>> sourceHeaders,
    required HttpHeaders targetHeaders,
    required String? rewrittenLocationHeader,
    required int? overrideContentLength,
    required int statusCode,
  }) {
    final String? rawSourceContentLength = _findFirstHeaderValue(
      sourceHeaders,
      HttpHeaders.contentLengthHeader,
    );
    final int? parsedSourceContentLength = rawSourceContentLength == null
        ? null
        : int.tryParse(rawSourceContentLength.trim());
    final int? knownContentLength =
        overrideContentLength ?? parsedSourceContentLength;
    final bool isBodylessStatus =
        (statusCode >= 100 && statusCode < 200) ||
        statusCode == HttpStatus.noContent ||
        statusCode == HttpStatus.notModified;

    // WHY: Only disable HTTP/1.1 chunked transfer encoding when an explicit
    // Content-Length is known (such as HTTP 206 Range media streams or
    // rewritten HLS manifests) or the status code forbids a body. When upstream
    // omits Content-Length (chunked JSON API responses or 3xx redirects),
    // keeping chunked framing enabled ensures keep-alive loopback clients
    // observe end-of-stream immediately without waiting for socket EOF.
    if (knownContentLength != null && knownContentLength >= 0) {
      targetHeaders.chunkedTransferEncoding = false;
      targetHeaders.contentLength = knownContentLength;
    } else if (isBodylessStatus) {
      targetHeaders.chunkedTransferEncoding = false;
    } else {
      targetHeaders.chunkedTransferEncoding = true;
    }

    for (final MapEntry<String, List<String>> entry in sourceHeaders.entries) {
      final String lowerName = entry.key.toLowerCase();
      if (_hopByHopResponseHeaders.contains(lowerName)) {
        continue;
      }
      if (lowerName == HttpHeaders.locationHeader &&
          rewrittenLocationHeader != null) {
        continue;
      }
      if (lowerName == HttpHeaders.contentLengthHeader) {
        continue;
      }
      for (final String value in entry.value) {
        targetHeaders.add(entry.key, value, preserveHeaderCase: true);
      }
    }

    if (rewrittenLocationHeader != null) {
      targetHeaders.set(HttpHeaders.locationHeader, rewrittenLocationHeader);
    }
  }

  static Future<void> _drainStreamSilently(Stream<List<int>> stream) async {
    try {
      await stream.drain<void>();
    } on Object {
      // Ignore upstream close errors while discarding rejected redirect bodies.
    }
  }

  static Future<void> _respondSimpleStatus(
    HttpResponse response,
    int statusCode, {
    String? bridgeErrorCode,
  }) async {
    response.statusCode = statusCode;
    if (bridgeErrorCode != null && bridgeErrorCode.isNotEmpty) {
      response.headers.set('X-Openfin-Bridge-Error', bridgeErrorCode);
    }
    response.headers.contentType = ContentType.text;
    response.write('HTTP $statusCode');
    await response.close();
  }

  static String _generate256BitHexToken() {
    const String hexDigits = '0123456789abcdef';
    final Random secureRandom = Random.secure();
    final StringBuffer tokenBuffer = StringBuffer();
    for (int index = 0; index < _capabilityTokenByteLength; index++) {
      final int randomByte = secureRandom.nextInt(256);
      tokenBuffer
        ..write(hexDigits[(randomByte >> 4) & 0x0F])
        ..write(hexDigits[randomByte & 0x0F]);
    }
    return tokenBuffer.toString();
  }
}
