import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/wireguard_cast_relay_start_snapshot.dart';
import '../../domain/wireguard_engine_stats_snapshot.dart';
import '../../domain/wireguard_http_proxy_request.dart';
import '../../domain/wireguard_http_proxy_response.dart';
import '../../domain/wireguard_native_engine.dart';
import 'ffi_wireguard_control_isolate.dart';
import 'ffi_wireguard_library_cache.dart';
import 'ffi_wireguard_native_bindings.dart';

/// Production [WireguardNativeEngine] bridging Dart to `openfin_wg_netstack`
/// (`wireguard-go` + `gVisor netstack`) via `dart:ffi`.
///
/// ### Performance & Compatibility Architecture (Issue #54)
/// - Uses [FfiWireguardLibraryCache] so `DynamicLibrary.open` and FFI symbol
///   lookups occur at most once per isolate instead of per request or chunk.
/// - Routes blocking control-plane calls (`start`, `stop`, `getStats`,
///   `updateOrigins`, `networkChanged`) through a single lazy
///   [FfiWireguardControlIsolate] so the UI isolate never stalls.
/// - When the loaded native shared library exports `openfin_wg_start_with_bridge`
///   and `openfin_wg_update_origins`, [supportsNativeLoopbackBridge] returns
///   `true` and all HTTP/media streaming runs directly inside Go with zero
///   per-chunk Dart FFI overhead; legacy prebuilt binaries seamlessly fall back
///   to Dart's `LoopbackCapabilityBridgeServer`.
final class FfiWireguardNativeEngine implements WireguardNativeEngine {
  /// Creates an [FfiWireguardNativeEngine] with an optional
  /// [overrideLibraryPath].
  FfiWireguardNativeEngine({String? overrideLibraryPath})
    : _overrideLibraryPath = overrideLibraryPath,
      _controlIsolate = FfiWireguardControlIsolate(
        overrideLibraryPath: overrideLibraryPath,
      );

  static const int _streamChunkSizeBytes = 64 * 1024;

  final String? _overrideLibraryPath;
  final FfiWireguardControlIsolate _controlIsolate;

  @override
  bool get isNativeLibraryAvailable =>
      FfiWireguardLibraryCache.tryGetBindings(
        overrideLibraryPath: _overrideLibraryPath,
      ) !=
      null;

  @override
  bool get supportsNativeLoopbackBridge =>
      FfiWireguardLibraryCache.tryGetBindings(
        overrideLibraryPath: _overrideLibraryPath,
      )?.supportsNativeLoopbackBridge ??
      false;

  @override
  bool get supportsLanCastRelay =>
      FfiWireguardLibraryCache.tryGetBindings(
        overrideLibraryPath: _overrideLibraryPath,
      )?.supportsLanCastRelay ??
      false;

  @override
  Future<ObjectResult<WireguardEngineStatsSnapshot>> startTunnel({
    required WireguardTunnelProfile profile,
    required String uapiConfiguration,
    required Duration handshakeTimeout,
    Map<VpnOriginSlot, String> allowedOriginsBySlot =
        const <VpnOriginSlot, String>{},
  }) async {
    final FfiWireguardNativeBindings? bindings =
        FfiWireguardLibraryCache.tryGetBindings(
          overrideLibraryPath: _overrideLibraryPath,
        );
    if (bindings == null) {
      return ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: ResultActionType.command,
        error: _unavailableEngineError(),
      );
    }

    final String addressesCsv = profile.interfaceConfig.addresses.join(',');
    final String dnsCsv = profile.interfaceConfig.dnsServers.join(',');
    final int mtu = profile.interfaceConfig.mtu;
    final int timeoutMilliseconds = handshakeTimeout.inMilliseconds;

    try {
      final String rawJson;
      if (bindings.supportsNativeLoopbackBridge) {
        final String originsJson = _encodeOriginsJson(allowedOriginsBySlot);
        rawJson = await _controlIsolate.startTunnelWithBridge(
          uapiConfiguration: uapiConfiguration,
          addressesCsv: addressesCsv,
          dnsCsv: dnsCsv,
          mtu: mtu,
          handshakeTimeoutMilliseconds: timeoutMilliseconds,
          originsJson: originsJson,
        );
      } else {
        rawJson = await _controlIsolate.startTunnel(
          uapiConfiguration: uapiConfiguration,
          addressesCsv: addressesCsv,
          dnsCsv: dnsCsv,
          mtu: mtu,
          handshakeTimeoutMilliseconds: timeoutMilliseconds,
        );
      }

      return _decodeStatsResponse(
        rawJson,
        actionType: ResultActionType.command,
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: ResultActionType.command,
        error: OpenfinError(
          code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
          technicalMessage:
              'FFI userspace WireGuard engine threw while starting tunnel.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ActionResult> updateAllowedOrigins(
    Map<VpnOriginSlot, String> allowedOriginsBySlot,
  ) async {
    final FfiWireguardNativeBindings? bindings =
        FfiWireguardLibraryCache.tryGetBindings(
          overrideLibraryPath: _overrideLibraryPath,
        );
    if (bindings == null || !bindings.supportsNativeLoopbackBridge) {
      return const ActionResult.success(actionType: ResultActionType.update);
    }

    try {
      final String rawJson = await _controlIsolate.updateOrigins(
        originsJson: _encodeOriginsJson(allowedOriginsBySlot),
      );
      return _decodeActionResponse(
        rawJson,
        actionType: ResultActionType.update,
      );
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: ResultActionType.update,
        error: OpenfinError(
          code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
          technicalMessage:
              'FFI userspace WireGuard engine threw while updating allowed '
              'origins.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ObjectResult<WireguardEngineStatsSnapshot>> notifyNetworkChanged({
    required Duration probeTimeout,
  }) async {
    final FfiWireguardNativeBindings? bindings =
        FfiWireguardLibraryCache.tryGetBindings(
          overrideLibraryPath: _overrideLibraryPath,
        );
    if (bindings == null) {
      return ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: ResultActionType.command,
        error: _unavailableEngineError(),
      );
    }
    if (!bindings.supportsNetworkChanged) {
      return const ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: ResultActionType.command,
        status: ResultStatus.offline,
        error: OpenfinError(
          code: OpenfinErrorCodes.wireguardHandshakeTimeout,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout,
          technicalMessage:
              'Loaded openfin_wg_netstack library does not export '
              'openfin_wg_network_changed; caller should fall back to full '
              'reconnect.',
        ),
      );
    }

    try {
      final String rawJson = await _controlIsolate.notifyNetworkChanged(
        probeTimeoutMilliseconds: probeTimeout.inMilliseconds,
      );
      return _decodeStatsResponse(
        rawJson,
        actionType: ResultActionType.command,
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: ResultActionType.command,
        status: ResultStatus.offline,
        error: OpenfinError(
          code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
          technicalMessage:
              'FFI userspace WireGuard engine threw during network-change '
              'rebind probe.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ActionResult> stopTunnel() async {
    if (!isNativeLibraryAvailable) {
      await _controlIsolate.close();
      return const ActionResult.success(actionType: ResultActionType.command);
    }

    try {
      await _controlIsolate.stopTunnelAndClose();
      return const ActionResult.success(actionType: ResultActionType.command);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: ResultActionType.command,
        error: OpenfinError(
          code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
          technicalMessage:
              'FFI userspace WireGuard engine threw while stopping tunnel.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ObjectResult<WireguardEngineStatsSnapshot>> readStats() async {
    if (!isNativeLibraryAvailable) {
      return ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: ResultActionType.fetch,
        error: _unavailableEngineError(),
      );
    }

    try {
      final String rawJson = await _controlIsolate.getStats();
      return _decodeStatsResponse(rawJson, actionType: ResultActionType.fetch);
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: ResultActionType.fetch,
        error: OpenfinError(
          code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
          technicalMessage:
              'FFI userspace WireGuard engine failed to read telemetry stats.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ObjectResult<WireguardHttpProxyResponse>> sendHttpRequest(
    WireguardHttpProxyRequest request,
  ) async {
    if (!isNativeLibraryAvailable) {
      return ObjectResult<WireguardHttpProxyResponse>.failure(
        actionType: ResultActionType.fetch,
        error: _unavailableEngineError(),
      );
    }

    final String requestDescriptorJson = jsonEncode(<String, Object>{
      'method': request.method,
      'url': request.targetUri.toString(),
      'headers': request.headers,
    });
    final Uint8List bodyBytes = Uint8List.fromList(request.bodyBytes);
    final String? libraryPath = _overrideLibraryPath;

    try {
      final String openResponseJson = await _runHttpOpenIsolate(
        libraryPath: libraryPath,
        requestDescriptorJson: requestDescriptorJson,
        bodyBytes: bodyBytes,
      );

      return _decodeHttpOpenResponse(
        openResponseJson,
        overrideLibraryPath: libraryPath,
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<WireguardHttpProxyResponse>.failure(
        actionType: ResultActionType.fetch,
        error: OpenfinError(
          code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
          technicalMessage:
              'FFI userspace WireGuard HTTP proxy failed to open upstream '
              'stream.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ObjectResult<WireguardCastRelayStartSnapshot>> startCastRelay({
    required String bindIpv4,
    required String upstreamOrigin,
    required VpnCastRelayAllowlist allowlist,
    String? pinnedReceiverIpv4,
  }) async {
    final FfiWireguardNativeBindings? bindings =
        FfiWireguardLibraryCache.tryGetBindings(
          overrideLibraryPath: _overrideLibraryPath,
        );
    if (bindings == null || !bindings.supportsLanCastRelay) {
      return ObjectResult<WireguardCastRelayStartSnapshot>.failure(
        actionType: ResultActionType.command,
        error: _unavailableCastRelayError(),
      );
    }

    final Map<String, Object> configPayload = <String, Object>{
      'bindIpv4': bindIpv4,
      'upstreamOrigin': upstreamOrigin,
      'exactPaths': allowlist.exactPaths,
      'hlsDirectoryPrefixes': allowlist.hlsDirectoryPrefixes,
      if (pinnedReceiverIpv4 != null && pinnedReceiverIpv4.trim().isNotEmpty)
        'pinnedReceiverIpv4': pinnedReceiverIpv4.trim(),
    };

    try {
      final String rawJson = await _controlIsolate.startCastRelay(
        configJson: jsonEncode(configPayload),
      );
      return _decodeCastRelayStartResponse(rawJson);
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<WireguardCastRelayStartSnapshot>.failure(
        actionType: ResultActionType.command,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
          technicalMessage:
              'FFI userspace WireGuard engine threw while starting LAN Cast '
              'relay.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ActionResult> updateCastRelayAllowlist({
    required VpnCastRelayAllowlist allowlist,
  }) async {
    final FfiWireguardNativeBindings? bindings =
        FfiWireguardLibraryCache.tryGetBindings(
          overrideLibraryPath: _overrideLibraryPath,
        );
    if (bindings == null || !bindings.supportsLanCastRelay) {
      return ActionResult.failure(
        actionType: ResultActionType.update,
        error: _unavailableCastRelayError(),
      );
    }

    final Map<String, Object> allowlistPayload = <String, Object>{
      'exactPaths': allowlist.exactPaths,
      'hlsDirectoryPrefixes': allowlist.hlsDirectoryPrefixes,
    };

    try {
      final String rawJson = await _controlIsolate.updateCastRelayAllowlist(
        allowlistJson: jsonEncode(allowlistPayload),
      );
      return _decodeActionResponse(
        rawJson,
        actionType: ResultActionType.update,
      );
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: ResultActionType.update,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
          technicalMessage:
              'FFI userspace WireGuard engine threw while updating LAN Cast '
              'relay allowlist.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<ActionResult> stopCastRelay() async {
    final FfiWireguardNativeBindings? bindings =
        FfiWireguardLibraryCache.tryGetBindings(
          overrideLibraryPath: _overrideLibraryPath,
        );
    if (bindings == null || !bindings.supportsLanCastRelay) {
      return const ActionResult.success(actionType: ResultActionType.command);
    }

    try {
      final String rawJson = await _controlIsolate.stopCastRelay();
      return _decodeActionResponse(
        rawJson,
        actionType: ResultActionType.command,
      );
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: ResultActionType.command,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
          technicalMessage:
              'FFI userspace WireGuard engine threw while stopping LAN Cast '
              'relay.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  static String _encodeOriginsJson(
    Map<VpnOriginSlot, String> allowedOriginsBySlot,
  ) {
    return jsonEncode(<String, String>{
      for (final MapEntry<VpnOriginSlot, String> entry
          in allowedOriginsBySlot.entries)
        entry.key.pathSegment: entry.value,
    });
  }

  static ActionResult _decodeActionResponse(
    String rawJson, {
    required ResultActionType actionType,
  }) {
    if (rawJson.isEmpty) {
      return ActionResult.failure(
        actionType: actionType,
        error: _unavailableEngineError(),
      );
    }
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map<Object?, Object?>) {
      return ActionResult.failure(
        actionType: actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
          technicalMessage: 'Malformed JSON payload from openfin_wg_netstack.',
        ),
      );
    }
    if (decoded['ok'] == true) {
      return ActionResult.success(actionType: actionType);
    }
    final String errorCode =
        (decoded['errorCode'] as String?) ??
        OpenfinErrorCodes.wireguardTunnelConnectionFailed;
    final String message = OpenfinServerUrlValidator.redactCapabilityTokens(
      (decoded['message'] as String?) ??
          'Userspace WireGuard native engine reported an error.',
    );
    return ActionResult.failure(
      actionType: actionType,
      error: OpenfinError(
        code: errorCode,
        localizationKey: _localizationKeyForErrorCode(errorCode),
        technicalMessage: message,
      ),
    );
  }

  static ObjectResult<WireguardCastRelayStartSnapshot>
  _decodeCastRelayStartResponse(String rawJson) {
    if (rawJson.isEmpty) {
      return ObjectResult<WireguardCastRelayStartSnapshot>.failure(
        actionType: ResultActionType.command,
        error: _unavailableCastRelayError(),
      );
    }

    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map<Object?, Object?>) {
      return const ObjectResult<WireguardCastRelayStartSnapshot>.failure(
        actionType: ResultActionType.command,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
          technicalMessage:
              'Malformed LAN Cast relay JSON payload from openfin_wg_netstack.',
        ),
      );
    }

    if (decoded['ok'] != true) {
      final String errorCode =
          (decoded['errorCode'] as String?) ??
          OpenfinErrorCodes.playerCastVpnRelayStartFailed;
      final String message = OpenfinServerUrlValidator.redactCapabilityTokens(
        (decoded['message'] as String?) ??
            'Native LAN Cast relay reported an error while starting.',
      );
      return ObjectResult<WireguardCastRelayStartSnapshot>.failure(
        actionType: ResultActionType.command,
        error: OpenfinError(
          code: errorCode,
          localizationKey: _localizationKeyForErrorCode(errorCode),
          technicalMessage: message,
        ),
      );
    }

    final String? relayBaseUrl = (decoded['relayBaseUrl'] as String?)?.trim();
    final String? bindIpv4 = (decoded['bindIpv4'] as String?)?.trim();
    final int? port = (decoded['port'] as num?)?.toInt();
    if (relayBaseUrl == null ||
        relayBaseUrl.isEmpty ||
        bindIpv4 == null ||
        bindIpv4.isEmpty ||
        port == null ||
        port < 1 ||
        port > 65535) {
      return const ObjectResult<WireguardCastRelayStartSnapshot>.failure(
        actionType: ResultActionType.command,
        error: OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
          technicalMessage:
              'Native LAN Cast relay returned incomplete startup metadata.',
        ),
      );
    }

    return ObjectResult<WireguardCastRelayStartSnapshot>.success(
      actionType: ResultActionType.command,
      data: WireguardCastRelayStartSnapshot(
        relayBaseUrl: relayBaseUrl,
        bindIpv4: bindIpv4,
        port: port,
      ),
    );
  }

  static ObjectResult<WireguardEngineStatsSnapshot> _decodeStatsResponse(
    String rawJson, {
    required ResultActionType actionType,
  }) {
    if (rawJson.isEmpty) {
      return ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: actionType,
        error: _unavailableEngineError(),
      );
    }

    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map<Object?, Object?>) {
      return ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
          technicalMessage: 'Malformed JSON payload from openfin_wg_netstack.',
        ),
      );
    }

    final bool isOk = decoded['ok'] == true;
    if (!isOk) {
      final String errorCode =
          (decoded['errorCode'] as String?) ??
          OpenfinErrorCodes.wireguardTunnelConnectionFailed;
      final String message =
          (decoded['message'] as String?) ??
          'Userspace WireGuard native engine reported an error.';
      final ResultStatus failureStatus =
          errorCode == OpenfinErrorCodes.wireguardHandshakeTimeout
          ? ResultStatus.offline
          : ResultStatus.failure;
      return ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: actionType,
        status: failureStatus,
        error: OpenfinError(
          code: errorCode,
          localizationKey: _localizationKeyForErrorCode(errorCode),
          technicalMessage: message,
        ),
      );
    }

    final int lastHandshake =
        (decoded['lastHandshakeSec'] as num?)?.toInt() ?? 0;
    final int rxBytes = (decoded['rxBytes'] as num?)?.toInt() ?? 0;
    final int txBytes = (decoded['txBytes'] as num?)?.toInt() ?? 0;
    final String? nativeLoopbackBridgeBaseUrl =
        (decoded['loopbackBridgeBaseUrl'] as String?)?.trim().isNotEmpty == true
        ? (decoded['loopbackBridgeBaseUrl']! as String).trim()
        : null;

    return ObjectResult<WireguardEngineStatsSnapshot>.success(
      actionType: actionType,
      data: WireguardEngineStatsSnapshot(
        lastHandshakeEpochSeconds: lastHandshake,
        rxBytes: rxBytes,
        txBytes: txBytes,
        nativeLoopbackBridgeBaseUrl: nativeLoopbackBridgeBaseUrl,
      ),
    );
  }

  static ObjectResult<WireguardHttpProxyResponse> _decodeHttpOpenResponse(
    String rawJson, {
    required String? overrideLibraryPath,
  }) {
    if (rawJson.isEmpty) {
      return ObjectResult<WireguardHttpProxyResponse>.failure(
        actionType: ResultActionType.fetch,
        error: _unavailableEngineError(),
      );
    }

    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map<Object?, Object?> || decoded['ok'] != true) {
      final Map<Object?, Object?> errorMap = decoded is Map<Object?, Object?>
          ? decoded
          : const <Object?, Object?>{};
      final String errorCode =
          (errorMap['errorCode'] as String?) ??
          OpenfinErrorCodes.wireguardTunnelConnectionFailed;
      final String message =
          (errorMap['message'] as String?) ??
          'WireGuard netstack HTTP request failed.';
      return ObjectResult<WireguardHttpProxyResponse>.failure(
        actionType: ResultActionType.fetch,
        error: OpenfinError(
          code: errorCode,
          localizationKey: _localizationKeyForErrorCode(errorCode),
          technicalMessage: message,
        ),
      );
    }

    final int handle = (decoded['handle'] as num).toInt();
    final int statusCode = (decoded['statusCode'] as num).toInt();
    final Map<String, List<String>> parsedHeaders = <String, List<String>>{};
    final Object? rawHeaders = decoded['headers'];
    if (rawHeaders is Map<Object?, Object?>) {
      for (final MapEntry<Object?, Object?> entry in rawHeaders.entries) {
        final Object? rawHeaderName = entry.key;
        final Object? rawHeaderValueList = entry.value;
        if (rawHeaderName is String && rawHeaderValueList is List<Object?>) {
          parsedHeaders[rawHeaderName] = rawHeaderValueList
              .whereType<String>()
              .toList(growable: false);
        }
      }
    }

    final Stream<List<int>> bodyStream = _buildNativeChunkStream(
      handle: handle,
      overrideLibraryPath: overrideLibraryPath,
    );

    return ObjectResult<WireguardHttpProxyResponse>.success(
      actionType: ResultActionType.fetch,
      data: WireguardHttpProxyResponse(
        statusCode: statusCode,
        headers: parsedHeaders,
        bodyStream: bodyStream,
      ),
    );
  }

  /// Exposes [_buildNativeChunkStream] for regression testing of isolate
  /// closure sendability during chunk reading and handle cleanup.
  @visibleForTesting
  static Stream<List<int>> buildNativeChunkStreamForTesting({
    required int handle,
    required String? overrideLibraryPath,
  }) {
    return _buildNativeChunkStream(
      handle: handle,
      overrideLibraryPath: overrideLibraryPath,
    );
  }

  static Stream<List<int>> _buildNativeChunkStream({
    required int handle,
    required String? overrideLibraryPath,
  }) {
    bool isClosed = false;

    Future<void> closeHandleOnce() async {
      if (isClosed) {
        return;
      }
      isClosed = true;
      // WHY: Delegate every `Isolate.run` invocation to a dedicated static
      // helper whose lexical scope holds strictly primitive arguments
      // (`int`, `String?`). Defining the `Isolate.run` closure inline inside
      // `_buildNativeChunkStream` captures the shared Dart closure Context
      // containing `StreamController controller`, which throws
      // `Illegal argument in isolate message: object is unsendable` at runtime
      // and leaves the HTTP response stream hung until client timeout.
      await _runCloseHttpHandleIsolate(
        handle: handle,
        libraryPath: overrideLibraryPath,
      );
    }

    late final StreamController<List<int>> controller;
    controller = StreamController<List<int>>(
      onListen: () async {
        try {
          while (!isClosed && !controller.isClosed) {
            final Uint8List? chunk = await _runReadHttpChunkIsolate(
              handle: handle,
              libraryPath: overrideLibraryPath,
            );

            if (chunk == null) {
              if (!controller.isClosed) {
                controller.addError(
                  StateError('WireGuard netstack stream read aborted.'),
                );
              }
              break;
            }
            if (chunk.isEmpty) {
              break;
            }
            if (!controller.isClosed) {
              controller.add(chunk);
            }
          }
        } on Object catch (caughtError, stackTrace) {
          if (!controller.isClosed) {
            controller.addError(caughtError, stackTrace);
          }
        } finally {
          try {
            await closeHandleOnce();
          } finally {
            if (!controller.isClosed) {
              await controller.close();
            }
          }
        }
      },
      onCancel: () async {
        await closeHandleOnce();
      },
    );

    return controller.stream;
  }

  /// Executes legacy `openfin_wg_http_open` inside a dedicated isolate with
  /// cached symbol lookup and strictly sendable arguments.
  static Future<String> _runHttpOpenIsolate({
    required String? libraryPath,
    required String requestDescriptorJson,
    required Uint8List bodyBytes,
  }) {
    return Isolate.run<String>(() {
      final FfiWireguardNativeBindings? bindings =
          FfiWireguardLibraryCache.tryGetBindings(
            overrideLibraryPath: libraryPath,
          );
      if (bindings == null) {
        return '';
      }
      final Pointer<Utf8> requestDescriptorPointer = requestDescriptorJson
          .toNativeUtf8();
      Pointer<Uint8> requestBodyPointer = nullptr;
      if (bodyBytes.isNotEmpty) {
        requestBodyPointer = malloc.allocate<Uint8>(bodyBytes.length);
        requestBodyPointer.asTypedList(bodyBytes.length).setAll(0, bodyBytes);
      }
      try {
        final Pointer<Utf8> nativeResultPointer = bindings.wgHttpOpen(
          requestDescriptorPointer,
          requestBodyPointer,
          bodyBytes.length,
        );
        try {
          return nativeResultPointer == nullptr
              ? ''
              : nativeResultPointer.toDartString();
        } finally {
          if (nativeResultPointer != nullptr) {
            bindings.wgFreeString(nativeResultPointer);
          }
        }
      } finally {
        malloc.free(requestDescriptorPointer);
        if (requestBodyPointer != nullptr) {
          malloc.free(requestBodyPointer);
        }
      }
    });
  }

  /// Reads one up-to-64 KiB body chunk from legacy `openfin_wg_http_read_chunk`
  /// inside a dedicated isolate with cached symbol lookup.
  static Future<Uint8List?> _runReadHttpChunkIsolate({
    required int handle,
    required String? libraryPath,
  }) {
    return Isolate.run<Uint8List?>(() {
      final FfiWireguardNativeBindings? bindings =
          FfiWireguardLibraryCache.tryGetBindings(
            overrideLibraryPath: libraryPath,
          );
      if (bindings == null) {
        return null;
      }
      final Pointer<Uint8> chunkBufferPointer = malloc.allocate<Uint8>(
        _streamChunkSizeBytes,
      );
      try {
        final int bytesRead = bindings.wgHttpReadChunk(
          handle,
          chunkBufferPointer,
          _streamChunkSizeBytes,
        );
        if (bytesRead <= 0) {
          return bytesRead == 0 ? Uint8List(0) : null;
        }
        return Uint8List.fromList(chunkBufferPointer.asTypedList(bytesRead));
      } finally {
        malloc.free(chunkBufferPointer);
      }
    });
  }

  /// Closes a legacy native HTTP response body handle inside a dedicated
  /// isolate with cached symbol lookup.
  static Future<void> _runCloseHttpHandleIsolate({
    required int handle,
    required String? libraryPath,
  }) {
    return Isolate.run<void>(() {
      final FfiWireguardNativeBindings? bindings =
          FfiWireguardLibraryCache.tryGetBindings(
            overrideLibraryPath: libraryPath,
          );
      if (bindings == null) {
        return;
      }
      bindings.wgHttpClose(handle);
    });
  }

  static OpenfinError _unavailableEngineError() {
    return const OpenfinError(
      code: OpenfinErrorCodes.wireguardNativeEngineUnavailable,
      localizationKey:
          OpenfinErrorLocalizationKeys.wireguardNativeEngineUnavailable,
      technicalMessage:
          'Compiled openfin_wg_netstack shared library was not found on this '
          'host ABI. Run tool/build_wireguard_native.ps1 or '
          'tool/build_wireguard_native.sh with Go 1.23+.',
    );
  }

  static OpenfinError _unavailableCastRelayError() {
    return const OpenfinError(
      code: OpenfinErrorCodes.playerCastVpnRelayUnavailable,
      localizationKey:
          OpenfinErrorLocalizationKeys.playerCastVpnRelayUnavailable,
      technicalMessage:
          'Loaded openfin_wg_netstack shared library does not export embedded '
          'LAN Cast relay symbols.',
    );
  }

  static String _localizationKeyForErrorCode(String code) {
    return switch (code) {
      OpenfinErrorCodes.wireguardHandshakeTimeout =>
        OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout,
      OpenfinErrorCodes.wireguardTunnelDnsResolutionFailed =>
        OpenfinErrorLocalizationKeys.wireguardTunnelDnsResolutionFailed,
      OpenfinErrorCodes.wireguardNativeEngineUnavailable =>
        OpenfinErrorLocalizationKeys.wireguardNativeEngineUnavailable,
      OpenfinErrorCodes.wireguardNotConnected =>
        OpenfinErrorLocalizationKeys.wireguardNotConnected,
      OpenfinErrorCodes.wireguardInvalidAddressCidr =>
        OpenfinErrorLocalizationKeys.wireguardInvalidAddressCidr,
      OpenfinErrorCodes.wireguardInvalidDnsAddress =>
        OpenfinErrorLocalizationKeys.wireguardInvalidDnsAddress,
      OpenfinErrorCodes.wireguardInvalidConfigFormat =>
        OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat,
      OpenfinErrorCodes.playerCastVpnRelayNoLocalNetwork =>
        OpenfinErrorLocalizationKeys.playerCastVpnRelayNoLocalNetwork,
      OpenfinErrorCodes.playerCastVpnRelayUnavailable =>
        OpenfinErrorLocalizationKeys.playerCastVpnRelayUnavailable,
      OpenfinErrorCodes.playerCastVpnRelayStartFailed =>
        OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
      OpenfinErrorCodes.playerCastVpnRelayForegroundServiceFailed =>
        OpenfinErrorLocalizationKeys.playerCastVpnRelayForegroundServiceFailed,
      _ => OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
    };
  }
}
