import 'dart:convert';
import 'dart:io';

import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';
import 'package:test/test.dart';

import '../../support/fake_wireguard_native_engine.dart';

void main() {
  group('LoopbackCapabilityBridgeServerTest', () {
    Map<VpnOriginSlot, LoopbackOriginTarget> buildAllowedJellyfinOrigin() {
      return <VpnOriginSlot, LoopbackOriginTarget>{
        VpnOriginSlot.jellyfin: LoopbackOriginTarget.tryFromServerUrl(
          slot: VpnOriginSlot.jellyfin,
          serverOrOriginUrl: 'http://10.8.0.1:8096',
        )!,
      };
    }

    Future<({int statusCode, String body, String? locationHeader})> sendGet(
      HttpClient httpClient,
      Uri requestUri, {
      String? rangeHeader,
    }) async {
      final HttpClientRequest request = await httpClient.getUrl(requestUri);
      request.followRedirects = false;
      if (rangeHeader != null) {
        request.headers.set(HttpHeaders.rangeHeader, rangeHeader);
      }
      final HttpClientResponse response = await request.close();
      final String bodyText = await utf8.decodeStream(response);
      return (
        statusCode: response.statusCode,
        body: bodyText,
        locationHeader: response.headers.value(HttpHeaders.locationHeader),
      );
    }

    // Context: An authenticated request with Range: bytes=0-11 targets the allowlisted Jellyfin slot on a real 127.0.0.1:0 loopback socket.
    // Expected result: Forwards the Range header to WireguardNativeEngine and streams back a 206 Partial Content response over loopback.
    test(
      'handleRequest_validTokenAndAllowlistedOrigin_streamsResponseAndRange206',
      () async {
        final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine(
          httpRequestCallback: (WireguardHttpProxyRequest proxyRequest) async {
            return ObjectResult<WireguardHttpProxyResponse>.success(
              actionType: ResultActionType.fetch,
              data: WireguardHttpProxyResponse(
                statusCode: HttpStatus.partialContent,
                headers: const <String, List<String>>{
                  'content-type': <String>['video/mp4'],
                  'content-range': <String>['bytes 0-11/1000'],
                },
                bodyStream: Stream<List<int>>.fromIterable(<List<int>>[
                  utf8.encode('video-'),
                  utf8.encode('chunk1'),
                ]),
              ),
            );
          },
        );
        final LoopbackCapabilityBridgeServer bridgeServer =
            LoopbackCapabilityBridgeServer(nativeEngine: fakeEngine);
        final HttpClient httpClient = HttpClient();
        addTearDown(() async {
          httpClient.close(force: true);
          await bridgeServer.stop();
        });

        final String capabilityBaseUrl = await bridgeServer.start(
          allowedOriginsBySlot: buildAllowedJellyfinOrigin(),
        );
        final ({int statusCode, String body, String? locationHeader})
        response = await sendGet(
          httpClient,
          Uri.parse(
            '$capabilityBaseUrl/jellyfin/Videos/item-1/stream.mp4?Static=true',
          ),
          rangeHeader: 'bytes=0-11',
        );

        expect(response.statusCode, HttpStatus.partialContent);
        expect(response.body, 'video-chunk1');
        expect(fakeEngine.recordedHttpRequests, hasLength(1));
        expect(
          fakeEngine.recordedHttpRequests.single.targetUri.toString(),
          'http://10.8.0.1:8096/Videos/item-1/stream.mp4?Static=true',
        );
        expect(
          fakeEngine.recordedHttpRequests.single.headers['range'],
          const <String>['bytes=0-11'],
        );
      },
    );

    // Context: Local HTTP requests hit 127.0.0.1:<port> without /t/<token> or with a forged 256-bit capability token.
    // Expected result: LoopbackCapabilityBridgeServer responds with 403 Forbidden and dispatches zero requests to WireguardNativeEngine.
    test('handleRequest_missingOrWrongToken_returns403Forbidden', () async {
      final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine();
      final LoopbackCapabilityBridgeServer bridgeServer =
          LoopbackCapabilityBridgeServer(nativeEngine: fakeEngine);
      final HttpClient httpClient = HttpClient();
      addTearDown(() async {
        httpClient.close(force: true);
        await bridgeServer.stop();
      });

      await bridgeServer.start(
        allowedOriginsBySlot: buildAllowedJellyfinOrigin(),
      );
      final int port = bridgeServer.boundPort!;
      const String forgedToken =
          'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';

      for (final String unauthorizedUrl in <String>[
        'http://127.0.0.1:$port/jellyfin/System/Info/Public',
        'http://127.0.0.1:$port/t/short/jellyfin/System/Info/Public',
        'http://127.0.0.1:$port/t/$forgedToken/jellyfin/System/Info/Public',
      ]) {
        final ({int statusCode, String body, String? locationHeader}) response =
            await sendGet(httpClient, Uri.parse(unauthorizedUrl));
        expect(
          response.statusCode,
          HttpStatus.forbidden,
          reason: unauthorizedUrl,
        );
      }
      expect(fakeEngine.recordedHttpRequests, isEmpty);
    });

    // Context: Valid capability token requests hit an unregistered Seerr slot or receive a cross-origin 302 redirect from upstream.
    // Expected result: Both unregistered slots and cross-origin 302 redirects are blocked with 403 Forbidden, while same-origin redirects stay confined.
    test(
      'handleRequest_unregisteredOriginSlotOrCrossOrigin302Redirect_returns403Forbidden',
      () async {
        String redirectLocation = 'http://192.168.1.99:8096/internal-admin';
        final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine(
          httpRequestCallback: (WireguardHttpProxyRequest proxyRequest) async {
            return ObjectResult<WireguardHttpProxyResponse>.success(
              actionType: ResultActionType.fetch,
              data: WireguardHttpProxyResponse(
                statusCode: HttpStatus.found,
                headers: <String, List<String>>{
                  'location': <String>[redirectLocation],
                },
                bodyStream: const Stream<List<int>>.empty(),
              ),
            );
          },
        );
        final LoopbackCapabilityBridgeServer bridgeServer =
            LoopbackCapabilityBridgeServer(nativeEngine: fakeEngine);
        final HttpClient httpClient = HttpClient();
        addTearDown(() async {
          httpClient.close(force: true);
          await bridgeServer.stop();
        });

        final String capabilityBaseUrl = await bridgeServer.start(
          allowedOriginsBySlot: buildAllowedJellyfinOrigin(),
        );

        final ({int statusCode, String body, String? locationHeader})
        unregisteredSlotResponse = await sendGet(
          httpClient,
          Uri.parse('$capabilityBaseUrl/seerr/api/v1/status'),
        );
        expect(unregisteredSlotResponse.statusCode, HttpStatus.forbidden);

        final ({int statusCode, String body, String? locationHeader})
        crossOriginRedirectResponse = await sendGet(
          httpClient,
          Uri.parse('$capabilityBaseUrl/jellyfin/Videos/redirect'),
        );
        expect(crossOriginRedirectResponse.statusCode, HttpStatus.forbidden);

        redirectLocation = 'http://10.8.0.1:8096/Videos/item-1/final.mp4';
        final ({int statusCode, String body, String? locationHeader})
        sameOriginRedirectResponse = await sendGet(
          httpClient,
          Uri.parse('$capabilityBaseUrl/jellyfin/Videos/redirect'),
        );
        expect(sameOriginRedirectResponse.statusCode, HttpStatus.found);
        expect(
          sameOriginRedirectResponse.locationHeader,
          contains('/jellyfin/Videos/item-1/final.mp4'),
        );
      },
    );

    // Context: Upstream returns an HLS .m3u8 playlist over the loopback capability bridge.
    // Expected result: Rewrites root-relative and same-origin segment URIs to the capability prefix before returning the response.
    test(
      'handleRequest_hlsM3u8Response_rewritesSegmentUrisThroughLoopbackToken',
      () async {
        final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine(
          httpRequestCallback: (WireguardHttpProxyRequest proxyRequest) async {
            return ObjectResult<WireguardHttpProxyResponse>.success(
              actionType: ResultActionType.fetch,
              data: WireguardHttpProxyResponse(
                statusCode: HttpStatus.ok,
                headers: const <String, List<String>>{
                  'content-type': <String>['application/vnd.apple.mpegurl'],
                },
                bodyStream: Stream<List<int>>.value(
                  utf8.encode(
                    '#EXTM3U\n'
                    '#EXT-X-MAP:URI="/Videos/1/init.mp4"\n'
                    '#EXTINF:6.0,\n'
                    'http://10.8.0.1:8096/Videos/1/seg0.ts\n',
                  ),
                ),
              ),
            );
          },
        );
        final LoopbackCapabilityBridgeServer bridgeServer =
            LoopbackCapabilityBridgeServer(nativeEngine: fakeEngine);
        final HttpClient httpClient = HttpClient();
        addTearDown(() async {
          httpClient.close(force: true);
          await bridgeServer.stop();
        });

        final String capabilityBaseUrl = await bridgeServer.start(
          allowedOriginsBySlot: buildAllowedJellyfinOrigin(),
        );
        final Uri playlistUri = Uri.parse(
          '$capabilityBaseUrl/jellyfin/Videos/1/master.m3u8',
        );
        final String expectedPrefix = playlistUri.path.substring(
          0,
          playlistUri.path.indexOf('/Videos/1/master.m3u8'),
        );

        final ({int statusCode, String body, String? locationHeader}) response =
            await sendGet(httpClient, playlistUri);

        expect(response.statusCode, HttpStatus.ok);
        expect(
          response.body,
          contains('URI="$expectedPrefix/Videos/1/init.mp4"'),
        );
        expect(response.body, contains('$expectedPrefix/Videos/1/seg0.ts'));
      },
    );
  });
}
