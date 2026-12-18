import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';

/// Deterministic in-memory [WireguardNativeEngine] test double for exercising
/// `UserspaceWireguardTunnelService` and `LoopbackCapabilityBridgeServer`
/// without requiring compiled C/Go FFI binaries.
final class FakeWireguardNativeEngine implements WireguardNativeEngine {
  /// Creates a [FakeWireguardNativeEngine] with configurable start, stats, and
  /// HTTP proxy responses.
  FakeWireguardNativeEngine({
    this.isNativeLibraryAvailable = true,
    ObjectResult<WireguardEngineStatsSnapshot>? startResult,
    ObjectResult<WireguardEngineStatsSnapshot>? statsResult,
    this.httpRequestCallback,
  }) : startTunnelResult =
           startResult ??
           const ObjectResult<WireguardEngineStatsSnapshot>.success(
             actionType: ResultActionType.command,
             data: WireguardEngineStatsSnapshot(
               lastHandshakeEpochSeconds: 1765910000,
               rxBytes: 2048,
               txBytes: 1024,
             ),
           ),
       readStatsResult =
           statsResult ??
           const ObjectResult<WireguardEngineStatsSnapshot>.success(
             actionType: ResultActionType.fetch,
             data: WireguardEngineStatsSnapshot(
               lastHandshakeEpochSeconds: 1765910030,
               rxBytes: 8192,
               txBytes: 4096,
             ),
           );

  @override
  bool isNativeLibraryAvailable;

  /// Result returned when [startTunnel] is invoked.
  ObjectResult<WireguardEngineStatsSnapshot> startTunnelResult;

  /// Result returned when [readStats] is invoked.
  ObjectResult<WireguardEngineStatsSnapshot> readStatsResult;

  /// Result returned when [stopTunnel] is invoked.
  ActionResult stopTunnelResult = const ActionResult.success(
    actionType: ResultActionType.command,
  );

  /// Optional handler invoked for every forwarded [WireguardHttpProxyRequest].
  Future<ObjectResult<WireguardHttpProxyResponse>> Function(
    WireguardHttpProxyRequest proxyRequest,
  )?
  httpRequestCallback;

  /// Number of times [startTunnel] has been called.
  int startCallCount = 0;

  /// Number of times [stopTunnel] has been called.
  int stopCallCount = 0;

  /// Latest UAPI text payload passed to [startTunnel].
  String? lastUapiConfiguration;

  /// Ordered log of upstream HTTP requests forwarded by the loopback bridge.
  final List<WireguardHttpProxyRequest> recordedHttpRequests =
      <WireguardHttpProxyRequest>[];

  @override
  Future<ObjectResult<WireguardEngineStatsSnapshot>> startTunnel({
    required WireguardTunnelProfile profile,
    required String uapiConfiguration,
    required Duration handshakeTimeout,
  }) async {
    startCallCount++;
    lastUapiConfiguration = uapiConfiguration;
    return startTunnelResult;
  }

  @override
  Future<ActionResult> stopTunnel() async {
    stopCallCount++;
    return stopTunnelResult;
  }

  @override
  Future<ObjectResult<WireguardEngineStatsSnapshot>> readStats() async {
    return readStatsResult;
  }

  @override
  Future<ObjectResult<WireguardHttpProxyResponse>> sendHttpRequest(
    WireguardHttpProxyRequest proxyRequest,
  ) async {
    recordedHttpRequests.add(proxyRequest);
    final Future<ObjectResult<WireguardHttpProxyResponse>> Function(
      WireguardHttpProxyRequest proxyRequest,
    )?
    callback = httpRequestCallback;
    if (callback != null) {
      return callback(proxyRequest);
    }
    return ObjectResult<WireguardHttpProxyResponse>.success(
      actionType: ResultActionType.fetch,
      data: WireguardHttpProxyResponse(
        statusCode: 200,
        headers: const <String, List<String>>{
          'content-type': <String>['application/json'],
        },
        bodyStream: Stream<List<int>>.value(const <int>[123, 125]),
      ),
    );
  }
}
