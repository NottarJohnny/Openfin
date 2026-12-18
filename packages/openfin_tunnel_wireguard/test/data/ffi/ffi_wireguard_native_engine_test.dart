import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';
import 'package:test/test.dart';

void main() {
  group('FfiWireguardNativeEngineTest', () {
    test(
      'buildNativeChunkStreamForTesting_workerIsolates_doNotCaptureStreamController',
      () async {
        // WHY: Regression test verifying that `Isolate.run` workers inside
        // `FfiWireguardNativeEngine` do not capture the enclosing
        // `StreamController` lexical context (which throws
        // `Illegal argument in isolate message: object is unsendable` and hangs
        // HTTP response streaming until client timeout).
        final Stream<List<int>> chunkStream =
            FfiWireguardNativeEngine.buildNativeChunkStreamForTesting(
              handle: 1,
              overrideLibraryPath: '/nonexistent/libopenfin_wg_netstack.so',
            );

        await expectLater(
          chunkStream,
          emitsInOrder(<Object>[emitsError(isA<StateError>()), emitsDone]),
        ).timeout(const Duration(seconds: 5));
      },
    );
  });
}
