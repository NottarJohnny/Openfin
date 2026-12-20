import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';
import 'package:test/test.dart';

void main() {
  group('FfiWireguardNativeEngineTest', () {
    // Context: A native chunk stream is opened against a nonexistent shared library path inside background worker isolates.
    // Expected result: Emits a StateError and closes cleanly without throwing an unsendable StreamController isolate message error.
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

    // Context: FfiWireguardNativeEngine points to a nonexistent or legacy library without LAN Cast relay FFI symbols.
    // Expected result: supportsLanCastRelay is false and startCastRelay fails closed with playerCastVpnRelayUnavailable.
    test('startCastRelay_unavailableLibrary_returnsUnavailableError', () async {
      final FfiWireguardNativeEngine engine = FfiWireguardNativeEngine(
        overrideLibraryPath: '/nonexistent/libopenfin_wg_netstack.so',
      );

      expect(engine.supportsLanCastRelay, isFalse);

      final ObjectResult<WireguardCastRelayStartSnapshot> result = await engine
          .startCastRelay(
            bindIpv4: '192.168.1.42',
            upstreamOrigin: 'http://10.8.0.10:8096',
            allowlist: VpnCastRelayAllowlist(
              exactPaths: const <String>['/Videos/item1/stream.mp4'],
            ),
          );

      expect(result.isFailure, isTrue);
      expect(
        result.error?.code,
        OpenfinErrorCodes.playerCastVpnRelayUnavailable,
      );
      expect(
        result.error?.localizationKey,
        OpenfinErrorLocalizationKeys.playerCastVpnRelayUnavailable,
      );
    });
  });
}
