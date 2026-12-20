import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';

/// Deterministic in-memory [WireguardNativeEngine] test double for exercising
/// `UserspaceWireguardTunnelService` and `LoopbackCapabilityBridgeServer`
/// without requiring compiled C/Go FFI binaries.
final class FakeWireguardNativeEngine implements WireguardNativeEngine {
  /// Creates a [FakeWireguardNativeEngine] with configurable start, stats,
  /// native-bridge mode, roaming probe, and HTTP proxy responses.
  FakeWireguardNativeEngine({
    this.isNativeLibraryAvailable = true,
    this.supportsNativeLoopbackBridge = false,
    ObjectResult<WireguardEngineStatsSnapshot>? startResult,
    ObjectResult<WireguardEngineStatsSnapshot>? statsResult,
    ObjectResult<WireguardEngineStatsSnapshot>? networkChangedResult,
    this.startTunnelCallback,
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
           ),
       notifyNetworkChangedResult =
           networkChangedResult ??
           const ObjectResult<WireguardEngineStatsSnapshot>.success(
             actionType: ResultActionType.command,
             data: WireguardEngineStatsSnapshot(
               lastHandshakeEpochSeconds: 1765910060,
               rxBytes: 16384,
               txBytes: 8192,
             ),
           );

  @override
  bool isNativeLibraryAvailable;

  @override
  bool supportsNativeLoopbackBridge;

  /// Result returned when [startTunnel] is invoked (unless
  /// [startTunnelCallback] is supplied).
  ObjectResult<WireguardEngineStatsSnapshot> startTunnelResult;

  /// Result returned when [readStats] is invoked.
  ObjectResult<WireguardEngineStatsSnapshot> readStatsResult;

  /// Result returned when [notifyNetworkChanged] is invoked.
  ObjectResult<WireguardEngineStatsSnapshot> notifyNetworkChangedResult;

  /// Result returned when [updateAllowedOrigins] is invoked.
  ActionResult updateAllowedOriginsResult = const ActionResult.success(
    actionType: ResultActionType.update,
  );

  /// Result returned when [stopTunnel] is invoked.
  ActionResult stopTunnelResult = const ActionResult.success(
    actionType: ResultActionType.command,
  );

  /// Optional custom handler invoked per [startTunnel] attempt (useful for
  /// testing multi-candidate DDNS failover).
  Future<ObjectResult<WireguardEngineStatsSnapshot>> Function(
    String uapiConfiguration,
    Map<VpnOriginSlot, String> allowedOriginsBySlot,
  )?
  startTunnelCallback;

  /// Optional handler invoked for every forwarded [WireguardHttpProxyRequest].
  Future<ObjectResult<WireguardHttpProxyResponse>> Function(
    WireguardHttpProxyRequest proxyRequest,
  )?
  httpRequestCallback;

  /// Number of times [startTunnel] has been called.
  int startCallCount = 0;

  /// Number of times [stopTunnel] has been called.
  int stopCallCount = 0;

  /// Number of times [updateAllowedOrigins] has been called.
  int updateAllowedOriginsCallCount = 0;

  /// Number of times [notifyNetworkChanged] has been called.
  int notifyNetworkChangedCallCount = 0;

  /// Latest UAPI text payload passed to [startTunnel].
  String? lastUapiConfiguration;

  /// Ordered log of every UAPI configuration passed to [startTunnel].
  final List<String> recordedUapiConfigurations = <String>[];

  /// Latest allowed origin map passed to [startTunnel] or
  /// [updateAllowedOrigins].
  Map<VpnOriginSlot, String> lastAllowedOriginsBySlot =
      const <VpnOriginSlot, String>{};

  /// Ordered log of upstream HTTP requests forwarded by the loopback bridge.
  final List<WireguardHttpProxyRequest> recordedHttpRequests =
      <WireguardHttpProxyRequest>[];

  @override
  Future<ObjectResult<WireguardEngineStatsSnapshot>> startTunnel({
    required WireguardTunnelProfile profile,
    required String uapiConfiguration,
    required Duration handshakeTimeout,
    Map<VpnOriginSlot, String> allowedOriginsBySlot =
        const <VpnOriginSlot, String>{},
  }) async {
    startCallCount++;
    lastUapiConfiguration = uapiConfiguration;
    recordedUapiConfigurations.add(uapiConfiguration);
    lastAllowedOriginsBySlot = Map<VpnOriginSlot, String>.unmodifiable(
      allowedOriginsBySlot,
    );
    final Future<ObjectResult<WireguardEngineStatsSnapshot>> Function(
      String,
      Map<VpnOriginSlot, String>,
    )?
    callback = startTunnelCallback;
    if (callback != null) {
      return callback(uapiConfiguration, allowedOriginsBySlot);
    }
    return startTunnelResult;
  }

  @override
  Future<ActionResult> updateAllowedOrigins(
    Map<VpnOriginSlot, String> allowedOriginsBySlot,
  ) async {
    updateAllowedOriginsCallCount++;
    lastAllowedOriginsBySlot = Map<VpnOriginSlot, String>.unmodifiable(
      allowedOriginsBySlot,
    );
    return updateAllowedOriginsResult;
  }

  @override
  Future<ObjectResult<WireguardEngineStatsSnapshot>> notifyNetworkChanged({
    required Duration probeTimeout,
  }) async {
    notifyNetworkChangedCallCount++;
    return notifyNetworkChangedResult;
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
