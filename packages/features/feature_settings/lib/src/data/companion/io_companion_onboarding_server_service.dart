import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import 'companion_lan_ipv4_resolver.dart';
import 'companion_onboarding_html_renderer.dart';
import 'io_companion_lan_ipv4_resolver.dart';

/// Hardened `dart:io` implementation of [CompanionOnboardingServerService]
/// enforcing Openfin's narrow governed LAN onboarding boundary (`ADR-0017`).
///
/// ### 7-Gate Security Pipeline (No Confirmation PIN)
/// 1. **Strict RFC 1918 Bind**: Binds exclusively to `<LAN_IP>:0` (never
///    `0.0.0.0`, public IPs, or cellular adapters).
/// 2. **Mandatory Hardening Headers**: Emits `Cache-Control: no-store`,
///    strict zero-CDN `Content-Security-Policy`, `X-Content-Type-Options:
///    nosniff`, `X-Frame-Options: DENY`, and `Referrer-Policy: no-referrer` on
///    every HTTP response.
/// 3. **Strict RFC 1918 Peer Enforcement**: Rejects any non-RFC 1918 client
///    IP with `403 Forbidden` before inspecting routes or tokens.
/// 4. **Constant-Time 256-bit Token Gate**: Validates the 64-hex CSPRNG path
///    token via [ConstantTimeStringComparator.equals] before revealing any
///    route or session state.
/// 5. **Streaming `<= 64 KiB` Body Cap**: Aborts oversized `POST` uploads
///    mid-stream with `413 Payload Too Large` without buffering unbounded data.
/// 6. **Bounded `400` Validation Before `410` Lockout**: Allows up to
///    `maxInvalidSubmissionAttempts` (default `10`) structured `400` retries
///    without consuming the token, then revokes the token and closes with
///    `410 Gone`.
/// 7. **Atomic Single-Use `POST` & Immediate Post-Delivery Teardown**: First
///    valid submission atomically marks `_isSubmissionConsumed = true`
///    (replayed `POST`s return `410 Gone`), arms a 60 s apply ceiling, serves
///    secret-free `GET /pair/<TOKEN>/status` snapshots, and tears down the
///    socket immediately upon delivering the terminal `completed` snapshot (or
///    after `<= 5 s` grace ceiling).
final class IoCompanionOnboardingServerService
    implements CompanionOnboardingServerService {
  /// Creates an [IoCompanionOnboardingServerService].
  ///
  /// [allowLoopbackPeersForTesting] and [allowLoopbackBindForTesting] MUST
  /// remain `false` in production. Setting [allowLoopbackPeersForTesting] to
  /// `true` in isolated unit tests allows loopback HTTP requests on `127.0.0.1`
  /// to exercise all HTTP security gates without a physical LAN; setting only
  /// [allowLoopbackBindForTesting] to `true` binds `127.0.0.1` while keeping
  /// Gate 3's strict RFC 1918 peer check enabled so tests can verify `403`
  /// rejection of non-RFC 1918 peers over a real local socket.
  IoCompanionOnboardingServerService({
    CompanionLanIpv4Resolver? lanIpv4Resolver,
    @visibleForTesting bool allowLoopbackPeersForTesting = false,
    @visibleForTesting bool allowLoopbackBindForTesting = false,
    DateTime Function()? clock,
    Random? secureRandom,
    Duration applyCeilingDuration = defaultApplyCeilingDuration,
  }) : _lanIpv4Resolver = lanIpv4Resolver ?? const IoCompanionLanIpv4Resolver(),
       _allowLoopbackPeersForTesting = allowLoopbackPeersForTesting,
       _allowLoopbackBindForTesting = allowLoopbackBindForTesting,
       _clock = clock ?? DateTime.now,
       _secureRandom = secureRandom ?? Random.secure(),
       _applyCeilingDuration = applyCeilingDuration;

  /// Hard upper bound keeping the listener from lingering indefinitely if
  /// upstream Apply & Connect stalls after submission (`60 s`).
  static const Duration defaultApplyCeilingDuration = Duration(seconds: 60);

  static const int _tokenByteLength = 32;
  static const int _sessionIdByteLength = 16;
  static const String _pairPathSegment = 'pair';
  static const String _submitPathSegment = 'submit';
  static const String _statusPathSegment = 'status';
  static const String _cspHeaderValue =
      "default-src 'none'; style-src 'unsafe-inline'; "
      "script-src 'unsafe-inline'; connect-src 'self'; "
      "form-action 'self'; frame-ancestors 'none'; base-uri 'none'";

  final CompanionLanIpv4Resolver _lanIpv4Resolver;
  final bool _allowLoopbackPeersForTesting;
  final bool _allowLoopbackBindForTesting;
  final DateTime Function() _clock;
  final Random _secureRandom;
  final Duration _applyCeilingDuration;

  final StreamController<CompanionOnboardingServerEvent> _eventsController =
      StreamController<CompanionOnboardingServerEvent>.broadcast();

  HttpServer? _httpServer;
  CompanionOnboardingSession? _activeSession;
  String? _activeToken;
  String? _renderedPortalHtml;
  StartCompanionOnboardingRequest? _activeRequest;
  CompanionApplyProgressSnapshot _latestProgressSnapshot =
      CompanionApplyProgressSnapshot(
        phase: CompanionApplyPhase.waitingForSubmission,
      );
  bool _isSubmissionConsumed = false;
  bool _isSubmissionValidationInFlight = false;
  int _invalidSubmissionAttempts = 0;
  Timer? _sessionTtlTimer;
  Timer? _applyCeilingTimer;
  Timer? _finalDeliveryGraceTimer;

  @override
  bool get isSupported => true;

  @override
  CompanionOnboardingSession? get activeSession => _activeSession;

  @override
  Stream<CompanionOnboardingServerEvent> get events => _eventsController.stream;

  @override
  Future<ObjectResult<CompanionOnboardingSession>> startSession(
    StartCompanionOnboardingRequest request,
  ) async {
    // Always tear down any existing listener before starting a new pairing
    // session so no stale 256-bit token or socket can remain reachable.
    if (_httpServer != null || _activeSession != null) {
      await stopSession(
        const StopCompanionOnboardingRequest(
          reason: 'superseded_by_new_session',
        ),
      );
    }

    // Gate 1: Resolve and verify a strictly private RFC 1918 LAN IPv4 address.
    final String? resolvedLanIpv4 = await _lanIpv4Resolver
        .resolvePrivateLanIpv4();
    if (resolvedLanIpv4 == null || !_isAllowedBindAddress(resolvedLanIpv4)) {
      return ObjectResult<CompanionOnboardingSession>.failure(
        actionType: request.actionType,
        status: ResultStatus.offline,
        error: const OpenfinError(
          code: OpenfinErrorCodes.companionOnboardingNoLocalNetwork,
          localizationKey:
              OpenfinErrorLocalizationKeys.companionOnboardingNoLocalNetwork,
          technicalMessage:
              'No private RFC 1918 Wi-Fi or Ethernet IPv4 interface was '
              'available to bind the Phone Companion onboarding listener.',
        ),
      );
    }

    final HttpServer boundServer;
    try {
      // WHY: Binding strictly to `<resolvedLanIpv4>:0` (`shared: false`) avoids
      // wildcard `0.0.0.0` exposure and lets the OS assign an ephemeral port.
      boundServer = await HttpServer.bind(InternetAddress(resolvedLanIpv4), 0);
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<CompanionOnboardingSession>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.companionOnboardingServerStartFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.companionOnboardingServerStartFailed,
          technicalMessage:
              'Failed to bind Phone Companion HTTP listener on '
              '$resolvedLanIpv4:0.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    final String sessionId = _generateSecureHex(_sessionIdByteLength);
    final String pairingToken = _generateSecureHex(_tokenByteLength);
    final DateTime expiresAtUtc = _clock().toUtc().add(request.sessionTtl);
    final String pairingUrl =
        'http://$resolvedLanIpv4:${boundServer.port}/$_pairPathSegment/$pairingToken';

    final CompanionOnboardingSession createdSession =
        CompanionOnboardingSession(
          sessionId: sessionId,
          lanIpv4Address: resolvedLanIpv4,
          port: boundServer.port,
          pairingUrl: pairingUrl,
          expiresAtUtc: expiresAtUtc,
        );

    _httpServer = boundServer;
    _activeSession = createdSession;
    _activeToken = pairingToken;
    _activeRequest = request;
    _renderedPortalHtml = CompanionOnboardingHtmlRenderer.render(
      request.capabilities,
    );
    _latestProgressSnapshot = CompanionApplyProgressSnapshot(
      phase: CompanionApplyPhase.waitingForSubmission,
    );
    _isSubmissionConsumed = false;
    _isSubmissionValidationInFlight = false;
    _invalidSubmissionAttempts = 0;

    // Hard 5-minute TTL automatically revokes the token and closes the socket
    // if no valid submission is received in time.
    _sessionTtlTimer = Timer(request.sessionTtl, () {
      if (_activeSession?.sessionId != sessionId) {
        return;
      }
      _emitEvent(CompanionSessionExpiredEvent(sessionId: sessionId));
      unawaited(
        stopSession(
          StopCompanionOnboardingRequest(
            reason: 'ttl_expired',
            sessionId: sessionId,
          ),
        ),
      );
    });

    boundServer.listen(
      (HttpRequest httpRequest) {
        unawaited(_handleIncomingRequest(httpRequest, sessionId: sessionId));
      },
      onError: (Object error, StackTrace stackTrace) {
        // Socket accept errors tear down the ephemeral listener safely.
        unawaited(
          stopSession(
            StopCompanionOnboardingRequest(
              reason: 'listener_socket_error',
              sessionId: sessionId,
            ),
          ),
        );
      },
      cancelOnError: false,
    );

    return ObjectResult<CompanionOnboardingSession>.success(
      actionType: request.actionType,
      data: createdSession,
    );
  }

  @override
  Future<ActionResult> updateApplyProgress(
    UpdateCompanionApplyProgressRequest request,
  ) async {
    final CompanionOnboardingSession? currentSession = _activeSession;
    if (currentSession == null ||
        currentSession.sessionId != request.sessionId) {
      return ActionResult.success(actionType: request.actionType);
    }

    _latestProgressSnapshot = request.progressSnapshot;

    final bool isTerminalPhase =
        request.progressSnapshot.phase == CompanionApplyPhase.completed ||
        request.progressSnapshot.phase == CompanionApplyPhase.failed ||
        request.progressSnapshot.phase == CompanionApplyPhase.expired;
    if (isTerminalPhase) {
      _applyCeilingTimer?.cancel();
      _applyCeilingTimer = null;
      _finalDeliveryGraceTimer?.cancel();
      // WHY: Give the companion phone browser a short bounded grace window
      // (default <= 5 s) to read the final completion status via `/status`; if
      // the user already closed their phone tab, still tear down promptly.
      _finalDeliveryGraceTimer = Timer(request.finalDeliveryGraceWindow, () {
        if (_activeSession?.sessionId != request.sessionId) {
          return;
        }
        unawaited(
          stopSession(
            StopCompanionOnboardingRequest(
              reason: 'completed_grace_elapsed',
              sessionId: request.sessionId,
            ),
          ),
        );
      });
    }

    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> stopSession(
    StopCompanionOnboardingRequest request,
  ) async {
    final CompanionOnboardingSession? currentSession = _activeSession;
    if (request.sessionId != null &&
        currentSession != null &&
        currentSession.sessionId != request.sessionId) {
      return ActionResult.success(actionType: request.actionType);
    }

    final String? stoppedSessionId = currentSession?.sessionId;
    final HttpServer? serverToClose = _httpServer;

    // Clear token and timers synchronously before awaiting socket close so any
    // concurrent request immediately sees a revoked session.
    _sessionTtlTimer?.cancel();
    _sessionTtlTimer = null;
    _applyCeilingTimer?.cancel();
    _applyCeilingTimer = null;
    _finalDeliveryGraceTimer?.cancel();
    _finalDeliveryGraceTimer = null;
    _httpServer = null;
    _activeSession = null;
    _activeToken = null;
    _activeRequest = null;
    _renderedPortalHtml = null;
    _isSubmissionConsumed = true;
    _isSubmissionValidationInFlight = false;
    _invalidSubmissionAttempts = 0;

    if (serverToClose != null) {
      try {
        await serverToClose.close(force: true);
      } on Object {
        // Ignore already-closed socket races during idempotent shutdown.
      }
    }

    if (stoppedSessionId != null) {
      _emitEvent(
        CompanionServerStoppedEvent(
          sessionId: stoppedSessionId,
          reason: request.reason,
        ),
      );
    }

    return ActionResult.success(actionType: request.actionType);
  }

  Future<void> _handleIncomingRequest(
    HttpRequest httpRequest, {
    required String sessionId,
  }) async {
    _applySecurityHeaders(httpRequest.response);

    try {
      // Gate 3: Enforce strict RFC 1918 private LAN peer IPv4 before inspecting
      // the requested path or token.
      final InternetAddress? remoteAddress =
          httpRequest.connectionInfo?.remoteAddress;
      if (remoteAddress == null || !_isAllowedPeerAddress(remoteAddress)) {
        await _sendJsonResponse(
          httpRequest.response,
          statusCode: HttpStatus.forbidden,
          payload: const <String, Object?>{'error': 'forbidden'},
        );
        return;
      }

      // Gate 4: Validate route prefix and 256-bit CSPRNG token in constant time
      // so wrong/missing tokens never disclose route existence or session state.
      final String? activeToken = _activeToken;
      if (activeToken == null || _activeSession?.sessionId != sessionId) {
        await _sendJsonResponse(
          httpRequest.response,
          statusCode: HttpStatus.gone,
          payload: const <String, Object?>{'error': 'session_expired'},
        );
        return;
      }

      final List<String> segments = httpRequest.uri.pathSegments
          .where((String segment) => segment.isNotEmpty)
          .toList(growable: false);
      if (segments.length < 2 ||
          segments.length > 3 ||
          segments[0] != _pairPathSegment ||
          !ConstantTimeStringComparator.equals(segments[1], activeToken)) {
        await _sendJsonResponse(
          httpRequest.response,
          statusCode: HttpStatus.forbidden,
          payload: const <String, Object?>{'error': 'forbidden'},
        );
        return;
      }

      final String method = httpRequest.method.toUpperCase();
      if (segments.length == 2) {
        if (method != 'GET') {
          await _sendJsonResponse(
            httpRequest.response,
            statusCode: HttpStatus.methodNotAllowed,
            payload: const <String, Object?>{'error': 'method_not_allowed'},
          );
          return;
        }
        final String? portalHtml = _renderedPortalHtml;
        if (portalHtml == null) {
          await _sendJsonResponse(
            httpRequest.response,
            statusCode: HttpStatus.gone,
            payload: const <String, Object?>{'error': 'session_expired'},
          );
          return;
        }
        httpRequest.response.statusCode = HttpStatus.ok;
        httpRequest.response.headers.contentType = ContentType.html;
        httpRequest.response.write(portalHtml);
        await httpRequest.response.close();
        return;
      }

      final String subRoute = segments[2];
      if (subRoute == _submitPathSegment) {
        if (method != 'POST') {
          await _sendJsonResponse(
            httpRequest.response,
            statusCode: HttpStatus.methodNotAllowed,
            payload: const <String, Object?>{'error': 'method_not_allowed'},
          );
          return;
        }
        await _handleSubmitRequest(httpRequest, sessionId: sessionId);
        return;
      }

      if (subRoute == _statusPathSegment) {
        if (method != 'GET') {
          await _sendJsonResponse(
            httpRequest.response,
            statusCode: HttpStatus.methodNotAllowed,
            payload: const <String, Object?>{'error': 'method_not_allowed'},
          );
          return;
        }
        await _handleStatusRequest(httpRequest, sessionId: sessionId);
        return;
      }

      await _sendJsonResponse(
        httpRequest.response,
        statusCode: HttpStatus.notFound,
        payload: const <String, Object?>{'error': 'not_found'},
      );
    } on Object {
      // Never leak stack traces or internal details over HTTP; close cleanly.
      try {
        await _sendJsonResponse(
          httpRequest.response,
          statusCode: HttpStatus.internalServerError,
          payload: const <String, Object?>{'error': 'internal_error'},
        );
      } on Object {
        // Socket already closed by peer.
      }
    }
  }

  Future<void> _handleSubmitRequest(
    HttpRequest httpRequest, {
    required String sessionId,
  }) async {
    final StartCompanionOnboardingRequest? requestConfig = _activeRequest;
    if (requestConfig == null ||
        _activeSession?.sessionId != sessionId ||
        _isSubmissionConsumed) {
      await _sendJsonResponse(
        httpRequest.response,
        statusCode: HttpStatus.gone,
        payload: const <String, Object?>{'error': 'session_consumed'},
      );
      return;
    }

    // Reject concurrent duplicate POSTs cleanly while a submission is actively
    // undergoing async `.conf` validation to prevent TOCTOU double-apply races.
    if (_isSubmissionValidationInFlight) {
      await _sendJsonResponse(
        httpRequest.response,
        statusCode: HttpStatus.conflict,
        payload: const <String, Object?>{'error': 'submission_in_progress'},
      );
      return;
    }

    // Gate 5: Streaming `<= 64 KiB` body cap prevents unbounded memory growth.
    final int maxBytes = requestConfig.maxPayloadBytes;
    if (httpRequest.contentLength > maxBytes) {
      httpRequest.response.persistentConnection = false;
      await _sendJsonResponse(
        httpRequest.response,
        statusCode: HttpStatus.requestEntityTooLarge,
        payload: const <String, Object?>{'error': 'payload_too_large'},
      );
      return;
    }

    final BytesBuilder bodyBytes = BytesBuilder(copy: false);
    int accumulatedBytes = 0;
    bool exceededByteCap = false;
    await for (final List<int> chunk in httpRequest) {
      accumulatedBytes += chunk.length;
      if (accumulatedBytes > maxBytes) {
        exceededByteCap = true;
        bodyBytes.clear();
        // WHY: In `dart:io`, breaking out of `await for` cancels the
        // `HttpRequest` stream and immediately tears down the underlying TCP
        // socket before any subsequent response can be written. Send and flush
        // the `413` response with `Connection: close` BEFORE `break` so
        // chunked smartphone uploads receive the localized size-limit error
        // cleanly without allocating unbounded memory.
        httpRequest.response.persistentConnection = false;
        await _sendJsonResponse(
          httpRequest.response,
          statusCode: HttpStatus.requestEntityTooLarge,
          payload: const <String, Object?>{'error': 'payload_too_large'},
        );
        break;
      }
      bodyBytes.add(chunk);
    }

    if (exceededByteCap) {
      return;
    }

    // Gate 6: Parse UTF-8 JSON and validate fields, URLs, capabilities, and
    // optional WireGuard `.conf` inline before consuming the single-use token.
    _isSubmissionValidationInFlight = true;
    final CompanionPayloadValidationResult validationResult;
    try {
      Object? decodedJson;
      try {
        final String decodedBody = utf8.decode(bodyBytes.takeBytes());
        decodedJson = jsonDecode(decodedBody);
      } on FormatException {
        decodedJson = null;
      }
      validationResult = await CompanionSubmissionValidator.validate(
        decodedJson: decodedJson,
        capabilities: requestConfig.capabilities,
        existingWireguardAllowedIpBlocks:
            requestConfig.existingWireguardAllowedIpBlocks,
        wireguardConfigValidator: requestConfig.wireguardConfigValidator,
      );
    } finally {
      _isSubmissionValidationInFlight = false;
    }

    if (_activeSession?.sessionId != sessionId || _isSubmissionConsumed) {
      await _sendJsonResponse(
        httpRequest.response,
        statusCode: HttpStatus.gone,
        payload: const <String, Object?>{'error': 'session_consumed'},
      );
      return;
    }

    if (!validationResult.isValid || validationResult.payload == null) {
      _invalidSubmissionAttempts++;
      final List<Map<String, Object?>> serializedErrors = validationResult
          .errors
          .map((CompanionFieldValidationError error) => error.toJson())
          .toList(growable: false);

      if (_invalidSubmissionAttempts >=
          requestConfig.maxInvalidSubmissionAttempts) {
        _isSubmissionConsumed = true;
        await _sendJsonResponse(
          httpRequest.response,
          statusCode: HttpStatus.gone,
          payload: <String, Object?>{
            'error': 'attempt_limit_exceeded',
            'errors': serializedErrors,
          },
        );
        _emitEvent(CompanionAttemptLimitExceededEvent(sessionId: sessionId));
        unawaited(
          stopSession(
            StopCompanionOnboardingRequest(
              reason: 'attempt_limit_exceeded',
              sessionId: sessionId,
            ),
          ),
        );
        return;
      }

      await _sendJsonResponse(
        httpRequest.response,
        statusCode: HttpStatus.badRequest,
        payload: <String, Object?>{'errors': serializedErrors},
      );
      return;
    }

    // Gate 7: Atomically flip the single-use token consumed flag, cancel the
    // idle 5-min TTL, arm the bounded apply ceiling, reply `202 Accepted`, and
    // dispatch the validated payload to `CompanionOnboardingNotifier`.
    _isSubmissionConsumed = true;
    _sessionTtlTimer?.cancel();
    _sessionTtlTimer = null;
    _applyCeilingTimer?.cancel();
    _applyCeilingTimer = Timer(_applyCeilingDuration, () {
      if (_activeSession?.sessionId != sessionId) {
        return;
      }
      unawaited(
        stopSession(
          StopCompanionOnboardingRequest(
            reason: 'apply_ceiling_elapsed',
            sessionId: sessionId,
          ),
        ),
      );
    });
    _latestProgressSnapshot = CompanionApplyProgressSnapshot(
      phase: CompanionApplyPhase.applying,
    );

    await _sendJsonResponse(
      httpRequest.response,
      statusCode: HttpStatus.accepted,
      payload: const <String, Object?>{'status': 'accepted'},
    );

    _emitEvent(
      CompanionPayloadSubmittedEvent(
        sessionId: sessionId,
        payload: validationResult.payload!,
      ),
    );
  }

  Future<void> _handleStatusRequest(
    HttpRequest httpRequest, {
    required String sessionId,
  }) async {
    final CompanionApplyProgressSnapshot snapshot = _latestProgressSnapshot;
    await _sendJsonResponse(
      httpRequest.response,
      statusCode: HttpStatus.ok,
      payload: snapshot.toJson(),
    );

    final bool isTerminalDelivery =
        snapshot.phase == CompanionApplyPhase.completed ||
        snapshot.phase == CompanionApplyPhase.failed ||
        snapshot.phase == CompanionApplyPhase.expired;
    if (isTerminalDelivery && _activeSession?.sessionId == sessionId) {
      // Tear down the ephemeral LAN listener immediately once the phone
      // browser has received the final completion snapshot.
      unawaited(
        stopSession(
          StopCompanionOnboardingRequest(
            reason: 'completed_delivered',
            sessionId: sessionId,
          ),
        ),
      );
    }
  }

  bool _isAllowedBindAddress(String ipv4Address) {
    if (IpCidrValidator.isRfc1918Ipv4Address(ipv4Address)) {
      return true;
    }
    return (_allowLoopbackPeersForTesting || _allowLoopbackBindForTesting) &&
        ipv4Address == '127.0.0.1';
  }

  /// Exposes Gate 3's peer IPv4/IPv6 allowlist check strictly for unit tests.
  @visibleForTesting
  bool isAllowedPeerAddress(InternetAddress remoteAddress) =>
      _isAllowedPeerAddress(remoteAddress);

  bool _isAllowedPeerAddress(InternetAddress remoteAddress) {
    final String rawPeerAddress = remoteAddress.address.trim();
    if (IpCidrValidator.isRfc1918Ipv4Address(rawPeerAddress)) {
      return true;
    }
    // Handle IPv4-mapped IPv6 peer sockets (`::ffff:192.168.x.x`).
    final List<int> rawBytes = remoteAddress.rawAddress;
    if (rawBytes.length == 16 && _isIpv4MappedIpv6(rawBytes)) {
      final List<int> mappedIpv4Bytes = rawBytes.sublist(12, 16);
      if (IpCidrValidator.isRfc1918Ipv4Bytes(mappedIpv4Bytes)) {
        return true;
      }
      if (_allowLoopbackPeersForTesting &&
          IpCidrValidator.isLoopbackIpBytes(mappedIpv4Bytes)) {
        return true;
      }
    }
    if (_allowLoopbackPeersForTesting &&
        IpCidrValidator.isLoopbackIpBytes(rawBytes)) {
      return true;
    }
    return false;
  }

  static bool _isIpv4MappedIpv6(List<int> rawBytes) {
    for (int index = 0; index < 10; index++) {
      if (rawBytes[index] != 0) {
        return false;
      }
    }
    return rawBytes[10] == 0xFF && rawBytes[11] == 0xFF;
  }

  void _applySecurityHeaders(HttpResponse response) {
    response.headers.set(
      HttpHeaders.cacheControlHeader,
      'no-store, no-cache, must-revalidate',
    );
    response.headers.set(HttpHeaders.pragmaHeader, 'no-cache');
    response.headers.set('X-Content-Type-Options', 'nosniff');
    response.headers.set('X-Frame-Options', 'DENY');
    response.headers.set('Referrer-Policy', 'no-referrer');
    response.headers.set('Content-Security-Policy', _cspHeaderValue);
  }

  Future<void> _sendJsonResponse(
    HttpResponse response, {
    required int statusCode,
    required Map<String, Object?> payload,
  }) async {
    response.statusCode = statusCode;
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode(payload));
    await response.close();
  }

  String _generateSecureHex(int byteLength) {
    final StringBuffer hexBuffer = StringBuffer();
    for (int index = 0; index < byteLength; index++) {
      hexBuffer.write(
        _secureRandom.nextInt(256).toRadixString(16).padLeft(2, '0'),
      );
    }
    return hexBuffer.toString();
  }

  void _emitEvent(CompanionOnboardingServerEvent event) {
    if (!_eventsController.isClosed) {
      _eventsController.add(event);
    }
  }
}
