import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart';
import 'package:openfin_connector_jellyfin/src/data/client/jellyfin_dio_client_factory.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinPooledHttpClientAdapterFactoryTest', () {
    // Context: JellyfinPooledHttpClientAdapterFactory creates a pooled IOHttpClientAdapter and issues requests to a local 127.0.0.1 server.
    // Expected result: Configures keep-alive pooling defaults on HttpClient, bypasses proxies via LoopbackProxyBypassRules for 127.0.0.1, and succeeds over loopback.
    test(
      'createAdapter_defaultConfig_configuresPoolAndBypassesLoopbackProxy',
      () async {
        final HttpServer loopbackServer = await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          0,
        );
        addTearDown(() => loopbackServer.close(force: true));

        int handledRequestCount = 0;
        loopbackServer.listen((HttpRequest request) {
          handledRequestCount += 1;
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write('{"ok":true}');
          request.response.close();
        });

        final HttpClientAdapter adapter =
            JellyfinPooledHttpClientAdapterFactory.createAdapter();
        addTearDown(() => adapter.close(force: true));

        expect(adapter, isA<IOHttpClientAdapter>());
        final IOHttpClientAdapter ioAdapter = adapter as IOHttpClientAdapter;
        final HttpClient createdClient = ioAdapter.createHttpClient!();
        addTearDown(() => createdClient.close(force: true));

        expect(
          createdClient.maxConnectionsPerHost,
          JellyfinPooledHttpClientAdapterFactory.defaultMaxConnectionsPerHost,
        );
        expect(
          createdClient.idleTimeout,
          JellyfinPooledHttpClientAdapterFactory.defaultIdleTimeout,
        );
        expect(
          createdClient.connectionTimeout,
          JellyfinPooledHttpClientAdapterFactory.defaultConnectionTimeout,
        );

        final Uri loopbackUri = Uri.parse(
          'http://127.0.0.1:${loopbackServer.port}/openfin-wg/token/s/jellyfin/System/Info/Public',
        );
        expect(
          LoopbackProxyBypassRules.resolveProxyDirective(
            loopbackUri,
            fallbackProxyResolver: (_) => 'PROXY unreachable.invalid:9999',
          ),
          LoopbackProxyBypassRules.directProxyDirective,
        );

        final Dio dioClient = Dio()..httpClientAdapter = adapter;
        final Response<String> firstResponse = await dioClient.getUri<String>(
          loopbackUri,
        );
        final Response<String> secondResponse = await dioClient.getUri<String>(
          loopbackUri,
        );

        expect(firstResponse.statusCode, HttpStatus.ok);
        expect(secondResponse.statusCode, HttpStatus.ok);
        expect(handledRequestCount, 2);
      },
    );

    // Context: JellyfinDioClientFactory creates multiple Dio clients with and without an injected shared adapter.
    // Expected result: Reuses the exact same pooled HttpClientAdapter across clients and close() never closes an externally injected adapter.
    test(
      'createClient_multipleCalls_reusesPooledAdapterWithoutClosingInjected',
      () {
        final JellyfinDioClientFactory ownedFactory =
            JellyfinDioClientFactory();
        addTearDown(() => ownedFactory.close(force: true));

        final Dio firstOwnedClient = ownedFactory.createClient(
          'https://jellyfin-a.example.com',
        );
        final Dio secondOwnedClient = ownedFactory.createClient(
          'https://jellyfin-b.example.com',
        );
        expect(
          identical(
            firstOwnedClient.httpClientAdapter,
            secondOwnedClient.httpClientAdapter,
          ),
          isTrue,
        );

        final _TrackingHttpClientAdapter sharedAdapter =
            _TrackingHttpClientAdapter();
        final JellyfinDioClientFactory injectedFactory =
            JellyfinDioClientFactory(httpClientAdapter: sharedAdapter);

        final Dio firstSharedClient = injectedFactory.createClient(
          'https://jellyfin-a.example.com',
        );
        final Dio secondSharedClient = injectedFactory.createClient(
          'https://jellyfin-b.example.com',
        );
        expect(
          identical(firstSharedClient.httpClientAdapter, sharedAdapter),
          isTrue,
        );
        expect(
          identical(secondSharedClient.httpClientAdapter, sharedAdapter),
          isTrue,
        );

        injectedFactory.close(force: true);
        expect(sharedAdapter.closeCallCount, 0);
      },
    );
  });
}

final class _TrackingHttpClientAdapter implements HttpClientAdapter {
  int closeCallCount = 0;

  @override
  void close({bool force = false}) {
    closeCallCount += 1;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    throw UnimplementedError();
  }
}
