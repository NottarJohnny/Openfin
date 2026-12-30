import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:feature_settings/src/data/companion/io_companion_onboarding_server_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../support/fake_companion_lan_ipv4_resolver.dart';

void main() {
  group('IoCompanionOnboardingServerServiceTest', () {
    const CompanionOnboardingCapabilities defaultCapabilities =
        CompanionOnboardingCapabilities(
          isWireguardEnabled: true,
          isJellyfinEnabled: true,
          isSeerrEnabled: true,
        );

    Future<({int statusCode, HttpHeaders headers, String body})> sendHttp({
      required String method,
      required Uri uri,
      String? body,
      bool useChunkedTransfer = false,
    }) async {
      final HttpClient client = HttpClient();
      try {
        final HttpClientRequest request = await client.openUrl(method, uri);
        if (body != null) {
          final List<int> encodedBytes = utf8.encode(body);
          request.headers.contentType = ContentType.json;
          if (useChunkedTransfer) {
            request.headers.chunkedTransferEncoding = true;
            request.contentLength = -1;
            const int chunkSize = 4096;
            for (
              int offset = 0;
              offset < encodedBytes.length;
              offset += chunkSize
            ) {
              final int end = offset + chunkSize < encodedBytes.length
                  ? offset + chunkSize
                  : encodedBytes.length;
              request.add(encodedBytes.sublist(offset, end));
            }
          } else {
            request.contentLength = encodedBytes.length;
            request.add(encodedBytes);
          }
        }
        final HttpClientResponse response = await request.close();
        final String responseBody = await utf8.decodeStream(response);
        return (
          statusCode: response.statusCode,
          headers: response.headers,
          body: responseBody,
        );
      } finally {
        client.close(force: true);
      }
    }

    // Context: Device has no active private RFC 1918 LAN IPv4 address (returns null, 0.0.0.0, or public IPv4).
    // Expected result: startSession refuses to bind and fails closed with ResultStatus.offline and companionOnboardingNoLocalNetwork.
    test(
      'startSession_noRfc1918Interface_returnsNoLocalNetworkFailure',
      () async {
        for (final String? unavailableIp in <String?>[
          null,
          '0.0.0.0',
          '203.0.113.10',
          '127.0.0.1',
        ]) {
          final IoCompanionOnboardingServerService service =
              IoCompanionOnboardingServerService(
                lanIpv4Resolver: FakeCompanionLanIpv4Resolver(
                  ipv4Address: unavailableIp,
                ),
              );
          addTearDown(
            () => service.stopSession(
              const StopCompanionOnboardingRequest(reason: 'test_teardown'),
            ),
          );

          final ObjectResult<CompanionOnboardingSession> result = await service
              .startSession(
                StartCompanionOnboardingRequest(
                  capabilities: defaultCapabilities,
                ),
              );

          expect(result.isFailure, isTrue, reason: 'ip=$unavailableIp');
          expect(
            result.status,
            ResultStatus.offline,
            reason: 'ip=$unavailableIp',
          );
          expect(
            result.error?.code,
            OpenfinErrorCodes.companionOnboardingNoLocalNetwork,
            reason: 'ip=$unavailableIp',
          );
          expect(service.activeSession, isNull);
        }
      },
    );

    // Context: Phone browser sends GET /pair/<VALID_256BIT_TOKEN> to the active ephemeral server.
    // Expected result: Returns HTTP 200 zero-CDN HTML with full security headers (no-store, CSP, nosniff, DENY, no-referrer) and redacts pairing token in session.toString().
    test(
      'httpGetPortal_validToken_returnsZeroCdnHtmlWithSecurityHeaders',
      () async {
        final IoCompanionOnboardingServerService service =
            IoCompanionOnboardingServerService(
              lanIpv4Resolver: FakeCompanionLanIpv4Resolver(
                ipv4Address: '127.0.0.1',
              ),
              allowLoopbackPeersForTesting: true,
            );
        addTearDown(
          () => service.stopSession(
            const StopCompanionOnboardingRequest(reason: 'test_teardown'),
          ),
        );

        final ObjectResult<CompanionOnboardingSession> startResult =
            await service.startSession(
              StartCompanionOnboardingRequest(
                capabilities: defaultCapabilities,
              ),
            );
        expect(startResult.isSuccess, isTrue);
        final CompanionOnboardingSession session = startResult.data!;
        final String rawToken = Uri.parse(session.pairingUrl).pathSegments[1];
        expect(rawToken.length, 64);
        expect(session.toString(), isNot(contains(rawToken)));
        expect(
          session.toString(),
          contains(
            OpenfinServerUrlValidator.redactedCompanionPairingTokenPlaceholder,
          ),
        );

        final ({int statusCode, HttpHeaders headers, String body}) response =
            await sendHttp(method: 'GET', uri: Uri.parse(session.pairingUrl));

        expect(response.statusCode, HttpStatus.ok);
        expect(
          response.headers.value(HttpHeaders.cacheControlHeader),
          contains('no-store'),
        );
        expect(response.headers.value('x-content-type-options'), 'nosniff');
        expect(response.headers.value('x-frame-options'), 'DENY');
        expect(response.headers.value('referrer-policy'), 'no-referrer');
        expect(
          response.headers.value('content-security-policy'),
          contains("default-src 'none'"),
        );
        expect(response.body, contains('<!DOCTYPE html>'));
        expect(response.body, isNot(contains('http://')));
        expect(response.body, isNot(contains('https://')));
        expect(response.body, isNot(contains(rawToken)));
      },
    );

    // Context: Client requests root path, wrong 64-hex token, or truncated token against the active server.
    // Expected result: Rejects every unauthorized path with HTTP 403 Forbidden and generic {"error":"forbidden"} payload without disclosing session state.
    test('httpRequest_invalidToken_returns403WithoutStateDisclosure', () async {
      final IoCompanionOnboardingServerService service =
          IoCompanionOnboardingServerService(
            lanIpv4Resolver: FakeCompanionLanIpv4Resolver(
              ipv4Address: '127.0.0.1',
            ),
            allowLoopbackPeersForTesting: true,
          );
      addTearDown(
        () => service.stopSession(
          const StopCompanionOnboardingRequest(reason: 'test_teardown'),
        ),
      );

      final CompanionOnboardingSession session = (await service.startSession(
        StartCompanionOnboardingRequest(capabilities: defaultCapabilities),
      )).data!;
      final String wrongToken = '0' * 64;

      for (final String path in <String>[
        '/',
        '/pair',
        '/pair/short',
        '/pair/$wrongToken',
        '/pair/$wrongToken/status',
        '/pair/$wrongToken/submit',
      ]) {
        final ({int statusCode, HttpHeaders headers, String body}) response =
            await sendHttp(
              method: path.endsWith('/submit') ? 'POST' : 'GET',
              uri: Uri.parse('http://127.0.0.1:${session.port}$path'),
              body: path.endsWith('/submit') ? '{}' : null,
            );
        expect(response.statusCode, HttpStatus.forbidden, reason: path);
        expect(jsonDecode(response.body), const <String, Object?>{
          'error': 'forbidden',
        });
      }
    });

    // Context: Server binds locally with Gate 3 strict RFC 1918 peer enforcement active (allowLoopbackPeersForTesting=false) and receives a request from non-RFC 1918 loopback peer 127.0.0.1 carrying the valid 256-bit token.
    // Expected result: Gate 3 rejects the non-RFC 1918 peer with HTTP 403 Forbidden before serving the portal, and isAllowedPeerAddress rejects public/loopback peers while allowing RFC 1918 IPv4 and IPv4-mapped IPv6 peers.
    test('httpRequest_nonRfc1918Peer_returns403Forbidden', () async {
      final IoCompanionOnboardingServerService service =
          IoCompanionOnboardingServerService(
            lanIpv4Resolver: FakeCompanionLanIpv4Resolver(
              ipv4Address: '127.0.0.1',
            ),
            allowLoopbackBindForTesting: true,
          );
      addTearDown(
        () => service.stopSession(
          const StopCompanionOnboardingRequest(reason: 'test_teardown'),
        ),
      );

      final CompanionOnboardingSession session = (await service.startSession(
        StartCompanionOnboardingRequest(capabilities: defaultCapabilities),
      )).data!;

      final ({int statusCode, HttpHeaders headers, String body}) response =
          await sendHttp(method: 'GET', uri: Uri.parse(session.pairingUrl));

      expect(response.statusCode, HttpStatus.forbidden);
      expect(jsonDecode(response.body), const <String, Object?>{
        'error': 'forbidden',
      });

      // Verify Gate 3 allowlist directly across public, loopback, and RFC 1918 addresses.
      expect(
        service.isAllowedPeerAddress(InternetAddress('127.0.0.1')),
        isFalse,
      );
      expect(
        service.isAllowedPeerAddress(InternetAddress('203.0.113.10')),
        isFalse,
      );
      expect(
        service.isAllowedPeerAddress(InternetAddress('2001:db8::1')),
        isFalse,
      );
      expect(
        service.isAllowedPeerAddress(InternetAddress('::ffff:203.0.113.10')),
        isFalse,
      );
      expect(service.isAllowedPeerAddress(InternetAddress('10.0.0.5')), isTrue);
      expect(
        service.isAllowedPeerAddress(InternetAddress('172.16.4.12')),
        isTrue,
      );
      expect(
        service.isAllowedPeerAddress(InternetAddress('192.168.1.42')),
        isTrue,
      );
      expect(
        service.isAllowedPeerAddress(InternetAddress('::ffff:192.168.1.42')),
        isTrue,
      );
    });

    // Context: Client posts a JSON body exceeding the 64 KiB cap (both with Content-Length header and via chunked streaming).
    // Expected result: Gate 5 aborts with HTTP 413 Payload Too Large without consuming the pairing token.
    test('httpPostSubmit_oversizedBody_returns413PayloadTooLarge', () async {
      final IoCompanionOnboardingServerService service =
          IoCompanionOnboardingServerService(
            lanIpv4Resolver: FakeCompanionLanIpv4Resolver(
              ipv4Address: '127.0.0.1',
            ),
            allowLoopbackPeersForTesting: true,
          );
      addTearDown(
        () => service.stopSession(
          const StopCompanionOnboardingRequest(reason: 'test_teardown'),
        ),
      );

      final CompanionOnboardingSession session = (await service.startSession(
        StartCompanionOnboardingRequest(capabilities: defaultCapabilities),
      )).data!;
      final Uri submitUri = Uri.parse('${session.pairingUrl}/submit');
      final String oversizedBody = jsonEncode(<String, Object?>{
        'jellyfin': <String, Object?>{
          'webServerUrl': 'https://jellyfin.example.com',
          'username':
              'a' *
              (StartCompanionOnboardingRequest.defaultMaxPayloadBytes + 2048),
          'password': 'pw',
        },
      });

      final ({int statusCode, HttpHeaders headers, String body})
      contentLengthResponse = await sendHttp(
        method: 'POST',
        uri: submitUri,
        body: oversizedBody,
      );
      expect(
        contentLengthResponse.statusCode,
        HttpStatus.requestEntityTooLarge,
      );

      final ({int statusCode, HttpHeaders headers, String body})
      chunkedResponse = await sendHttp(
        method: 'POST',
        uri: submitUri,
        body: oversizedBody,
        useChunkedTransfer: true,
      );
      expect(chunkedResponse.statusCode, HttpStatus.requestEntityTooLarge);
      expect(service.activeSession, isNotNull);
    });

    // Context: Client submits malformed/invalid payloads repeatedly against POST /pair/<TOKEN>/submit.
    // Expected result: First 9 invalid attempts return HTTP 400 with field errors keeping the token active; the 10th invalid attempt returns HTTP 410 Gone, emits CompanionAttemptLimitExceededEvent, and tears down the server.
    test(
      'httpPostSubmit_invalidPayload_returns400AndRevokesAfter10Attempts',
      () async {
        final IoCompanionOnboardingServerService service =
            IoCompanionOnboardingServerService(
              lanIpv4Resolver: FakeCompanionLanIpv4Resolver(
                ipv4Address: '127.0.0.1',
              ),
              allowLoopbackPeersForTesting: true,
            );
        addTearDown(
          () => service.stopSession(
            const StopCompanionOnboardingRequest(reason: 'test_teardown'),
          ),
        );

        final List<CompanionOnboardingServerEvent> recordedEvents =
            <CompanionOnboardingServerEvent>[];
        final Completer<void> stoppedCompleter = Completer<void>();
        final StreamSubscription<CompanionOnboardingServerEvent>
        eventSubscription = service.events.listen((
          CompanionOnboardingServerEvent event,
        ) {
          recordedEvents.add(event);
          if (event is CompanionServerStoppedEvent &&
              !stoppedCompleter.isCompleted) {
            stoppedCompleter.complete();
          }
        });
        addTearDown(eventSubscription.cancel);

        final CompanionOnboardingSession session = (await service.startSession(
          StartCompanionOnboardingRequest(capabilities: defaultCapabilities),
        )).data!;
        final Uri submitUri = Uri.parse('${session.pairingUrl}/submit');
        final String invalidBody = jsonEncode(const <String, Object?>{
          'jellyfin': <String, Object?>{
            'webServerUrl': 'http://insecure.example.com',
          },
        });

        for (int attempt = 1; attempt <= 9; attempt++) {
          final ({int statusCode, HttpHeaders headers, String body}) response =
              await sendHttp(method: 'POST', uri: submitUri, body: invalidBody);
          expect(
            response.statusCode,
            HttpStatus.badRequest,
            reason: 'attempt $attempt',
          );
          final Map<String, Object?> decoded =
              jsonDecode(response.body) as Map<String, Object?>;
          expect(decoded['errors'], isA<List<Object?>>());
          expect(decoded['errors'] as List<Object?>, isNotEmpty);
        }

        final ({int statusCode, HttpHeaders headers, String body})
        tenthResponse = await sendHttp(
          method: 'POST',
          uri: submitUri,
          body: invalidBody,
        );
        expect(tenthResponse.statusCode, HttpStatus.gone);

        await stoppedCompleter.future.timeout(const Duration(seconds: 2));
        expect(
          recordedEvents.any(
            (CompanionOnboardingServerEvent event) =>
                event is CompanionAttemptLimitExceededEvent,
          ),
          isTrue,
        );
        expect(service.activeSession, isNull);
      },
    );

    // Context: Phone submits a valid onboarding payload and then attempts to replay POST /pair/<TOKEN>/submit.
    // Expected result: First POST returns HTTP 202 Accepted and emits CompanionPayloadSubmittedEvent; replayed POST immediately returns HTTP 410 Gone.
    test(
      'httpPostSubmit_validPayload_returns202AndRejectsReplayWith410',
      () async {
        final IoCompanionOnboardingServerService service =
            IoCompanionOnboardingServerService(
              lanIpv4Resolver: FakeCompanionLanIpv4Resolver(
                ipv4Address: '127.0.0.1',
              ),
              allowLoopbackPeersForTesting: true,
            );
        addTearDown(
          () => service.stopSession(
            const StopCompanionOnboardingRequest(reason: 'test_teardown'),
          ),
        );

        final Completer<CompanionPayloadSubmittedEvent> submittedCompleter =
            Completer<CompanionPayloadSubmittedEvent>();
        final StreamSubscription<CompanionOnboardingServerEvent>
        eventSubscription = service.events.listen((
          CompanionOnboardingServerEvent event,
        ) {
          if (event is CompanionPayloadSubmittedEvent &&
              !submittedCompleter.isCompleted) {
            submittedCompleter.complete(event);
          }
        });
        addTearDown(eventSubscription.cancel);

        final CompanionOnboardingSession session = (await service.startSession(
          StartCompanionOnboardingRequest(capabilities: defaultCapabilities),
        )).data!;
        final Uri submitUri = Uri.parse('${session.pairingUrl}/submit');
        final String validBody = jsonEncode(const <String, Object?>{
          'jellyfin': <String, Object?>{
            'webServerUrl': 'jellyfin.example.com/',
            'useSameUrlForVpn': true,
          },
        });

        final ({int statusCode, HttpHeaders headers, String body}) firstPost =
            await sendHttp(method: 'POST', uri: submitUri, body: validBody);
        expect(firstPost.statusCode, HttpStatus.accepted);

        final CompanionPayloadSubmittedEvent submittedEvent =
            await submittedCompleter.future.timeout(const Duration(seconds: 2));
        expect(
          submittedEvent.payload.jellyfin?.webServerUrl,
          'https://jellyfin.example.com',
        );

        final ({int statusCode, HttpHeaders headers, String body}) replayPost =
            await sendHttp(method: 'POST', uri: submitUri, body: validBody);
        expect(replayPost.statusCode, HttpStatus.gone);
      },
    );

    // Context: Apply & Connect publishes applying progress and then terminal completed progress while phone polls GET /pair/<TOKEN>/status.
    // Expected result: Serves secret-free JSON progress snapshots, delivers the completed snapshot, and immediately shuts down the ephemeral HTTP server.
    test(
      'httpGetStatus_completedProgress_deliversFinalSnapshotAndTearsDownServer',
      () async {
        final IoCompanionOnboardingServerService service =
            IoCompanionOnboardingServerService(
              lanIpv4Resolver: FakeCompanionLanIpv4Resolver(
                ipv4Address: '127.0.0.1',
              ),
              allowLoopbackPeersForTesting: true,
            );
        addTearDown(
          () => service.stopSession(
            const StopCompanionOnboardingRequest(reason: 'test_teardown'),
          ),
        );

        final Completer<CompanionServerStoppedEvent> stoppedCompleter =
            Completer<CompanionServerStoppedEvent>();
        final StreamSubscription<CompanionOnboardingServerEvent>
        eventSubscription = service.events.listen((
          CompanionOnboardingServerEvent event,
        ) {
          if (event is CompanionServerStoppedEvent &&
              !stoppedCompleter.isCompleted) {
            stoppedCompleter.complete(event);
          }
        });
        addTearDown(eventSubscription.cancel);

        final CompanionOnboardingSession session = (await service.startSession(
          StartCompanionOnboardingRequest(capabilities: defaultCapabilities),
        )).data!;
        final Uri statusUri = Uri.parse('${session.pairingUrl}/status');

        await service.updateApplyProgress(
          UpdateCompanionApplyProgressRequest(
            sessionId: session.sessionId,
            progressSnapshot: CompanionApplyProgressSnapshot(
              phase: CompanionApplyPhase.applying,
              steps: const <CompanionApplyStepSnapshot>[
                CompanionApplyStepSnapshot(
                  stepId: CompanionApplyStepId.jellyfin,
                  status: CompanionApplyStepStatus.inProgress,
                  messageKey: 'companionOnboardingStepInProgress',
                ),
              ],
            ),
          ),
        );

        final ({int statusCode, HttpHeaders headers, String body})
        applyingResponse = await sendHttp(method: 'GET', uri: statusUri);
        expect(applyingResponse.statusCode, HttpStatus.ok);
        expect(
          (jsonDecode(applyingResponse.body) as Map<String, Object?>)['phase'],
          'applying',
        );
        expect(service.activeSession, isNotNull);

        await service.updateApplyProgress(
          UpdateCompanionApplyProgressRequest(
            sessionId: session.sessionId,
            progressSnapshot: CompanionApplyProgressSnapshot(
              phase: CompanionApplyPhase.completed,
              hasStagedJellyfinForQuickConnect: true,
              steps: const <CompanionApplyStepSnapshot>[
                CompanionApplyStepSnapshot(
                  stepId: CompanionApplyStepId.jellyfin,
                  status: CompanionApplyStepStatus.stagedAwaitingSignIn,
                  messageKey: 'companionOnboardingStepStagedQuickConnect',
                ),
              ],
            ),
          ),
        );

        final ({int statusCode, HttpHeaders headers, String body})
        completedResponse = await sendHttp(method: 'GET', uri: statusUri);
        expect(completedResponse.statusCode, HttpStatus.ok);
        final Map<String, Object?> decodedFinal =
            jsonDecode(completedResponse.body) as Map<String, Object?>;
        expect(decodedFinal['phase'], 'completed');
        expect(decodedFinal['hasStagedJellyfinForQuickConnect'], isTrue);
        expect(completedResponse.body, isNot(contains('password')));
        expect(completedResponse.body, isNot(contains('PrivateKey')));

        final CompanionServerStoppedEvent stoppedEvent = await stoppedCompleter
            .future
            .timeout(const Duration(seconds: 2));
        expect(stoppedEvent.reason, 'completed_delivered');
        expect(service.activeSession, isNull);
      },
    );

    // Context: Ephemeral pairing session runs with a short test TTL and receives no valid submission before expiration.
    // Expected result: Emits CompanionSessionExpiredEvent, stops the HTTP listener with reason ttl_expired, and clears activeSession.
    test('sessionTtl_expired_shutsDownServerAndEmitsExpiredEvent', () async {
      final IoCompanionOnboardingServerService service =
          IoCompanionOnboardingServerService(
            lanIpv4Resolver: FakeCompanionLanIpv4Resolver(
              ipv4Address: '127.0.0.1',
            ),
            allowLoopbackPeersForTesting: true,
          );
      addTearDown(
        () => service.stopSession(
          const StopCompanionOnboardingRequest(reason: 'test_teardown'),
        ),
      );

      final Completer<CompanionSessionExpiredEvent> expiredCompleter =
          Completer<CompanionSessionExpiredEvent>();
      final Completer<CompanionServerStoppedEvent> stoppedCompleter =
          Completer<CompanionServerStoppedEvent>();
      final StreamSubscription<CompanionOnboardingServerEvent>
      eventSubscription = service.events.listen((
        CompanionOnboardingServerEvent event,
      ) {
        if (event is CompanionSessionExpiredEvent &&
            !expiredCompleter.isCompleted) {
          expiredCompleter.complete(event);
        }
        if (event is CompanionServerStoppedEvent &&
            !stoppedCompleter.isCompleted) {
          stoppedCompleter.complete(event);
        }
      });
      addTearDown(eventSubscription.cancel);

      final CompanionOnboardingSession session = (await service.startSession(
        StartCompanionOnboardingRequest(
          capabilities: defaultCapabilities,
          sessionTtl: const Duration(milliseconds: 60),
        ),
      )).data!;

      final CompanionSessionExpiredEvent expiredEvent = await expiredCompleter
          .future
          .timeout(const Duration(seconds: 2));
      final CompanionServerStoppedEvent stoppedEvent = await stoppedCompleter
          .future
          .timeout(const Duration(seconds: 2));

      expect(expiredEvent.sessionId, session.sessionId);
      expect(stoppedEvent.reason, 'ttl_expired');
      expect(service.activeSession, isNull);
    });
  });
}
