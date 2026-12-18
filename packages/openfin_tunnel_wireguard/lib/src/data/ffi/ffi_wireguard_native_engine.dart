import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../domain/wireguard_engine_stats_snapshot.dart';
import '../../domain/wireguard_http_proxy_request.dart';
import '../../domain/wireguard_http_proxy_response.dart';
import '../../domain/wireguard_native_engine.dart';
import 'ffi_wireguard_library_loader.dart';
import 'ffi_wireguard_native_bindings.dart';

/// Production [WireguardNativeEngine] bridging Dart to `openfin_wg_netstack`
/// (`wireguard-go` + `gVisor netstack`) via `dart:ffi`.
///
/// Executes blocking FFI calls (`openfin_wg_start`, `openfin_wg_http_open`,
/// and 64 KiB `openfin_wg_http_read_chunk` reads) on background worker isolates
/// via [Isolate.run] so the Flutter UI isolate never stalls during handshake
/// verification or high-bitrate video streaming.
final class FfiWireguardNativeEngine implements WireguardNativeEngine {
  /// Creates an [FfiWireguardNativeEngine] with an optional
  /// [overrideLibraryPath].
  FfiWireguardNativeEngine({String? overrideLibraryPath})
    : _overrideLibraryPath = overrideLibraryPath;

  static const int _streamChunkSizeBytes = 64 * 1024;

  final String? _overrideLibraryPath;

  @override
  bool get isNativeLibraryAvailable =>
      FfiWireguardLibraryLoader.tryOpen(
        overrideLibraryPath: _overrideLibraryPath,
      ) !=
      null;

  @override
  Future<ObjectResult<WireguardEngineStatsSnapshot>> startTunnel({
    required WireguardTunnelProfile profile,
    required String uapiConfiguration,
    required Duration handshakeTimeout,
  }) async {
    if (!isNativeLibraryAvailable) {
      return ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: ResultActionType.command,
        error: _unavailableEngineError(),
      );
    }

    final String? libraryPath = _overrideLibraryPath;
    final String addressesCsv = profile.interfaceConfig.addresses.join(',');
    final String dnsCsv = profile.interfaceConfig.dnsServers.join(',');
    final int mtu = profile.interfaceConfig.mtu;
    final int timeoutMilliseconds = handshakeTimeout.inMilliseconds;

    try {
      final String rawJson = await _runStartTunnelIsolate(
        libraryPath: libraryPath,
        uapiConfiguration: uapiConfiguration,
        addressesCsv: addressesCsv,
        dnsCsv: dnsCsv,
        mtu: mtu,
        timeoutMilliseconds: timeoutMilliseconds,
      );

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
  Future<ActionResult> stopTunnel() async {
    final DynamicLibrary? library = FfiWireguardLibraryLoader.tryOpen(
      overrideLibraryPath: _overrideLibraryPath,
    );
    if (library == null) {
      return const ActionResult.success(actionType: ResultActionType.command);
    }

    final String? libraryPath = _overrideLibraryPath;
    try {
      await _runStopTunnelIsolate(libraryPath: libraryPath);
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

    final String? libraryPath = _overrideLibraryPath;
    try {
      final String rawJson = await _runReadStatsIsolate(
        libraryPath: libraryPath,
      );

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
      return ObjectResult<WireguardEngineStatsSnapshot>.failure(
        actionType: actionType,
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

    return ObjectResult<WireguardEngineStatsSnapshot>.success(
      actionType: actionType,
      data: WireguardEngineStatsSnapshot(
        lastHandshakeEpochSeconds: lastHandshake,
        rxBytes: rxBytes,
        txBytes: txBytes,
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

  /// Executes `openfin_wg_start` inside a dedicated isolate with strictly
  /// sendable primitive arguments so no outer instance or `StreamController`
  /// closure context is captured.
  static Future<String> _runStartTunnelIsolate({
    required String? libraryPath,
    required String uapiConfiguration,
    required String addressesCsv,
    required String dnsCsv,
    required int mtu,
    required int timeoutMilliseconds,
  }) {
    return Isolate.run<String>(() {
      final DynamicLibrary? library = FfiWireguardLibraryLoader.tryOpen(
        overrideLibraryPath: libraryPath,
      );
      if (library == null) {
        return '';
      }
      final FfiWireguardNativeBindings bindings = FfiWireguardNativeBindings(
        library,
      );
      final Pointer<Utf8> uapiConfigPointer = uapiConfiguration.toNativeUtf8();
      final Pointer<Utf8> addressesCsvPointer = addressesCsv.toNativeUtf8();
      final Pointer<Utf8> dnsCsvPointer = dnsCsv.toNativeUtf8();
      try {
        final Pointer<Utf8> nativeResultPointer = bindings.wgStart(
          uapiConfigPointer,
          addressesCsvPointer,
          dnsCsvPointer,
          mtu,
          timeoutMilliseconds,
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
        malloc
          ..free(uapiConfigPointer)
          ..free(addressesCsvPointer)
          ..free(dnsCsvPointer);
      }
    });
  }

  /// Executes `openfin_wg_stop` inside a dedicated isolate with strictly
  /// sendable arguments.
  static Future<void> _runStopTunnelIsolate({required String? libraryPath}) {
    return Isolate.run<void>(() {
      final DynamicLibrary? workerLibrary = FfiWireguardLibraryLoader.tryOpen(
        overrideLibraryPath: libraryPath,
      );
      if (workerLibrary == null) {
        return;
      }
      FfiWireguardNativeBindings(workerLibrary).wgStop();
    });
  }

  /// Executes `openfin_wg_get_stats` inside a dedicated isolate with strictly
  /// sendable arguments.
  static Future<String> _runReadStatsIsolate({required String? libraryPath}) {
    return Isolate.run<String>(() {
      final DynamicLibrary? library = FfiWireguardLibraryLoader.tryOpen(
        overrideLibraryPath: libraryPath,
      );
      if (library == null) {
        return '';
      }
      final FfiWireguardNativeBindings bindings = FfiWireguardNativeBindings(
        library,
      );
      final Pointer<Utf8> nativeResultPointer = bindings.wgGetStats();
      try {
        return nativeResultPointer == nullptr
            ? ''
            : nativeResultPointer.toDartString();
      } finally {
        if (nativeResultPointer != nullptr) {
          bindings.wgFreeString(nativeResultPointer);
        }
      }
    });
  }

  /// Executes `openfin_wg_http_open` inside a dedicated isolate with strictly
  /// sendable arguments.
  static Future<String> _runHttpOpenIsolate({
    required String? libraryPath,
    required String requestDescriptorJson,
    required Uint8List bodyBytes,
  }) {
    return Isolate.run<String>(() {
      final DynamicLibrary? library = FfiWireguardLibraryLoader.tryOpen(
        overrideLibraryPath: libraryPath,
      );
      if (library == null) {
        return '';
      }
      final FfiWireguardNativeBindings bindings = FfiWireguardNativeBindings(
        library,
      );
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

  /// Reads one up-to-64 KiB body chunk from `openfin_wg_http_read_chunk`
  /// inside a dedicated isolate with strictly sendable primitive arguments.
  static Future<Uint8List?> _runReadHttpChunkIsolate({
    required int handle,
    required String? libraryPath,
  }) {
    return Isolate.run<Uint8List?>(() {
      final DynamicLibrary? library = FfiWireguardLibraryLoader.tryOpen(
        overrideLibraryPath: libraryPath,
      );
      if (library == null) {
        return null;
      }
      final FfiWireguardNativeBindings bindings = FfiWireguardNativeBindings(
        library,
      );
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

  /// Closes a native HTTP response body handle inside a dedicated isolate with
  /// strictly sendable primitive arguments.
  static Future<void> _runCloseHttpHandleIsolate({
    required int handle,
    required String? libraryPath,
  }) {
    return Isolate.run<void>(() {
      final DynamicLibrary? library = FfiWireguardLibraryLoader.tryOpen(
        overrideLibraryPath: libraryPath,
      );
      if (library == null) {
        return;
      }
      FfiWireguardNativeBindings(library).wgHttpClose(handle);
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
      _ => OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
    };
  }
}
