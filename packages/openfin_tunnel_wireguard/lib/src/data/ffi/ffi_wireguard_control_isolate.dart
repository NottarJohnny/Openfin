import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

import 'ffi_wireguard_library_cache.dart';
import 'ffi_wireguard_native_bindings.dart';

/// Lightweight persistent control-plane worker isolate executing blocking
/// WireGuard C-ABI commands (`start`, `startWithBridge`, `stop`, `getStats`,
/// `updateOrigins`, `networkChanged`) with cached FFI symbol bindings.
///
/// ### Why a Dedicated Control Isolate?
/// Spawning an ephemeral `Isolate.run` on every `getStats` poll, origin update,
/// or roaming `BindUpdate` repeatedly constructs isolates and re-opens FFI
/// handles. A single lazy persistent worker isolate amortizes isolate setup to
/// once per VPN session and keeps all blocking C/Go calls off the UI isolate.
final class FfiWireguardControlIsolate {
  /// Creates an [FfiWireguardControlIsolate] bound to an optional
  /// [overrideLibraryPath].
  FfiWireguardControlIsolate({String? overrideLibraryPath})
    : _overrideLibraryPath = overrideLibraryPath;

  static const String _commandStart = 'start';
  static const String _commandStartWithBridge = 'start_with_bridge';
  static const String _commandStop = 'stop';
  static const String _commandGetStats = 'get_stats';
  static const String _commandUpdateOrigins = 'update_origins';
  static const String _commandNetworkChanged = 'network_changed';
  static const String _commandStartCastRelay = 'start_cast_relay';
  static const String _commandUpdateCastRelayAllowlist =
      'update_cast_relay_allowlist';
  static const String _commandStopCastRelay = 'stop_cast_relay';
  static const String _commandShutdown = 'shutdown';

  final String? _overrideLibraryPath;

  Isolate? _workerIsolate;
  SendPort? _workerSendPort;
  Future<SendPort>? _pendingSpawn;

  /// Invokes `openfin_wg_start` (legacy mode without native loopback bridge).
  Future<String> startTunnel({
    required String uapiConfiguration,
    required String addressesCsv,
    required String dnsCsv,
    required int mtu,
    required int handshakeTimeoutMilliseconds,
  }) {
    return _sendCommand<String>(<Object?>[
      _commandStart,
      _overrideLibraryPath,
      uapiConfiguration,
      addressesCsv,
      dnsCsv,
      mtu,
      handshakeTimeoutMilliseconds,
    ]);
  }

  /// Invokes `openfin_wg_start_with_bridge` (native Go loopback capability
  /// bridge mode).
  Future<String> startTunnelWithBridge({
    required String uapiConfiguration,
    required String addressesCsv,
    required String dnsCsv,
    required int mtu,
    required int handshakeTimeoutMilliseconds,
    required String originsJson,
  }) {
    return _sendCommand<String>(<Object?>[
      _commandStartWithBridge,
      _overrideLibraryPath,
      uapiConfiguration,
      addressesCsv,
      dnsCsv,
      mtu,
      handshakeTimeoutMilliseconds,
      originsJson,
    ]);
  }

  /// Invokes `openfin_wg_stop` and shuts down the persistent control isolate
  /// once stopped so idle/disconnected sessions retain zero worker isolates.
  Future<void> stopTunnelAndClose() async {
    try {
      await _sendCommand<void>(<Object?>[_commandStop, _overrideLibraryPath]);
    } finally {
      await close();
    }
  }

  /// Invokes `openfin_wg_get_stats`.
  Future<String> getStats() {
    return _sendCommand<String>(<Object?>[
      _commandGetStats,
      _overrideLibraryPath,
    ]);
  }

  /// Invokes `openfin_wg_update_origins`.
  Future<String> updateOrigins({required String originsJson}) {
    return _sendCommand<String>(<Object?>[
      _commandUpdateOrigins,
      _overrideLibraryPath,
      originsJson,
    ]);
  }

  /// Invokes `openfin_wg_network_changed`.
  Future<String> notifyNetworkChanged({required int probeTimeoutMilliseconds}) {
    return _sendCommand<String>(<Object?>[
      _commandNetworkChanged,
      _overrideLibraryPath,
      probeTimeoutMilliseconds,
    ]);
  }

  /// Invokes `openfin_wg_start_cast_relay`.
  Future<String> startCastRelay({required String configJson}) {
    return _sendCommand<String>(<Object?>[
      _commandStartCastRelay,
      _overrideLibraryPath,
      configJson,
    ]);
  }

  /// Invokes `openfin_wg_update_cast_relay_allowlist`.
  Future<String> updateCastRelayAllowlist({required String allowlistJson}) {
    return _sendCommand<String>(<Object?>[
      _commandUpdateCastRelayAllowlist,
      _overrideLibraryPath,
      allowlistJson,
    ]);
  }

  /// Invokes `openfin_wg_stop_cast_relay`.
  Future<String> stopCastRelay() {
    return _sendCommand<String>(<Object?>[
      _commandStopCastRelay,
      _overrideLibraryPath,
    ]);
  }

  /// Shuts down the worker isolate if currently running.
  Future<void> close() async {
    final SendPort? sendPort = _workerSendPort;
    final Isolate? isolate = _workerIsolate;
    _workerSendPort = null;
    _workerIsolate = null;
    _pendingSpawn = null;

    if (sendPort != null) {
      final ReceivePort ackPort = ReceivePort();
      try {
        sendPort.send(<Object?>[_commandShutdown, ackPort.sendPort]);
        await ackPort.first.timeout(const Duration(seconds: 2));
      } on Object {
        isolate?.kill(priority: Isolate.immediate);
      } finally {
        ackPort.close();
      }
      return;
    }

    isolate?.kill(priority: Isolate.immediate);
  }

  Future<T> _sendCommand<T>(List<Object?> commandPayload) async {
    final SendPort sendPort = await _ensureWorkerSendPort();
    final ReceivePort responsePort = ReceivePort();
    try {
      sendPort.send(<Object?>[...commandPayload, responsePort.sendPort]);
      final Object? rawResponse = await responsePort.first;
      if (rawResponse is List<Object?> &&
          rawResponse.length == 2 &&
          rawResponse[0] == 'error') {
        throw StateError('${rawResponse[1]}');
      }
      return rawResponse as T;
    } finally {
      responsePort.close();
    }
  }

  Future<SendPort> _ensureWorkerSendPort() {
    final SendPort? existingPort = _workerSendPort;
    if (existingPort != null) {
      return Future<SendPort>.value(existingPort);
    }
    final Future<SendPort>? inFlight = _pendingSpawn;
    if (inFlight != null) {
      return inFlight;
    }

    final Future<SendPort> spawnFuture = _spawnWorker();
    _pendingSpawn = spawnFuture;
    return spawnFuture;
  }

  Future<SendPort> _spawnWorker() async {
    final ReceivePort handshakePort = ReceivePort();
    try {
      final Isolate isolate = await Isolate.spawn<SendPort>(
        _controlIsolateEntrypoint,
        handshakePort.sendPort,
        debugName: 'OpenfinWireguardControlIsolate',
      );
      final SendPort workerPort = (await handshakePort.first) as SendPort;
      _workerIsolate = isolate;
      _workerSendPort = workerPort;
      _pendingSpawn = null;
      return workerPort;
    } on Object {
      _pendingSpawn = null;
      rethrow;
    } finally {
      handshakePort.close();
    }
  }

  static void _controlIsolateEntrypoint(SendPort hostHandshakePort) {
    final ReceivePort commandPort = ReceivePort();
    hostHandshakePort.send(commandPort.sendPort);

    commandPort.listen((Object? rawMessage) {
      if (rawMessage is! List<Object?> || rawMessage.length < 2) {
        return;
      }
      final String command = rawMessage[0]! as String;
      final SendPort replyPort = rawMessage.last! as SendPort;

      if (command == _commandShutdown) {
        commandPort.close();
        replyPort.send(true);
        return;
      }

      try {
        final String? libraryPath = rawMessage[1] as String?;
        final FfiWireguardNativeBindings? bindings =
            FfiWireguardLibraryCache.tryGetBindings(
              overrideLibraryPath: libraryPath,
            );
        if (bindings == null) {
          replyPort.send(command == _commandStop ? null : '');
          return;
        }

        switch (command) {
          case _commandStart:
            replyPort.send(
              _executeStart(
                bindings: bindings,
                uapiConfiguration: rawMessage[2]! as String,
                addressesCsv: rawMessage[3]! as String,
                dnsCsv: rawMessage[4]! as String,
                mtu: rawMessage[5]! as int,
                handshakeTimeoutMilliseconds: rawMessage[6]! as int,
              ),
            );
          case _commandStartWithBridge:
            replyPort.send(
              _executeStartWithBridge(
                bindings: bindings,
                uapiConfiguration: rawMessage[2]! as String,
                addressesCsv: rawMessage[3]! as String,
                dnsCsv: rawMessage[4]! as String,
                mtu: rawMessage[5]! as int,
                handshakeTimeoutMilliseconds: rawMessage[6]! as int,
                originsJson: rawMessage[7]! as String,
              ),
            );
          case _commandStop:
            bindings.wgStop();
            replyPort.send(null);
          case _commandGetStats:
            replyPort.send(
              _readAndFreeNativeString(bindings, bindings.wgGetStats()),
            );
          case _commandUpdateOrigins:
            replyPort.send(
              _executeUpdateOrigins(
                bindings: bindings,
                originsJson: rawMessage[2]! as String,
              ),
            );
          case _commandNetworkChanged:
            replyPort.send(
              _executeNetworkChanged(
                bindings: bindings,
                probeTimeoutMilliseconds: rawMessage[2]! as int,
              ),
            );
          case _commandStartCastRelay:
            replyPort.send(
              _executeStartCastRelay(
                bindings: bindings,
                configJson: rawMessage[2]! as String,
              ),
            );
          case _commandUpdateCastRelayAllowlist:
            replyPort.send(
              _executeUpdateCastRelayAllowlist(
                bindings: bindings,
                allowlistJson: rawMessage[2]! as String,
              ),
            );
          case _commandStopCastRelay:
            replyPort.send(_executeStopCastRelay(bindings: bindings));
          default:
            replyPort.send(<Object?>['error', 'Unknown FFI command: $command']);
        }
      } on Object catch (caughtError) {
        replyPort.send(<Object?>['error', '${caughtError.runtimeType}']);
      }
    });
  }

  static String _executeStart({
    required FfiWireguardNativeBindings bindings,
    required String uapiConfiguration,
    required String addressesCsv,
    required String dnsCsv,
    required int mtu,
    required int handshakeTimeoutMilliseconds,
  }) {
    final Pointer<Utf8> uapiConfigPointer = uapiConfiguration.toNativeUtf8();
    final Pointer<Utf8> addressesCsvPointer = addressesCsv.toNativeUtf8();
    final Pointer<Utf8> dnsCsvPointer = dnsCsv.toNativeUtf8();
    try {
      return _readAndFreeNativeString(
        bindings,
        bindings.wgStart(
          uapiConfigPointer,
          addressesCsvPointer,
          dnsCsvPointer,
          mtu,
          handshakeTimeoutMilliseconds,
        ),
      );
    } finally {
      malloc
        ..free(uapiConfigPointer)
        ..free(addressesCsvPointer)
        ..free(dnsCsvPointer);
    }
  }

  static String _executeStartWithBridge({
    required FfiWireguardNativeBindings bindings,
    required String uapiConfiguration,
    required String addressesCsv,
    required String dnsCsv,
    required int mtu,
    required int handshakeTimeoutMilliseconds,
    required String originsJson,
  }) {
    final Pointer<Utf8> Function(
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      int,
      int,
      Pointer<Utf8>,
    )?
    wgStartWithBridge = bindings.wgStartWithBridge;
    if (wgStartWithBridge == null) {
      return _executeStart(
        bindings: bindings,
        uapiConfiguration: uapiConfiguration,
        addressesCsv: addressesCsv,
        dnsCsv: dnsCsv,
        mtu: mtu,
        handshakeTimeoutMilliseconds: handshakeTimeoutMilliseconds,
      );
    }

    final Pointer<Utf8> uapiConfigPointer = uapiConfiguration.toNativeUtf8();
    final Pointer<Utf8> addressesCsvPointer = addressesCsv.toNativeUtf8();
    final Pointer<Utf8> dnsCsvPointer = dnsCsv.toNativeUtf8();
    final Pointer<Utf8> originsJsonPointer = originsJson.toNativeUtf8();
    try {
      return _readAndFreeNativeString(
        bindings,
        wgStartWithBridge(
          uapiConfigPointer,
          addressesCsvPointer,
          dnsCsvPointer,
          mtu,
          handshakeTimeoutMilliseconds,
          originsJsonPointer,
        ),
      );
    } finally {
      malloc
        ..free(uapiConfigPointer)
        ..free(addressesCsvPointer)
        ..free(dnsCsvPointer)
        ..free(originsJsonPointer);
    }
  }

  static String _executeUpdateOrigins({
    required FfiWireguardNativeBindings bindings,
    required String originsJson,
  }) {
    final Pointer<Utf8> Function(Pointer<Utf8>)? wgUpdateOrigins =
        bindings.wgUpdateOrigins;
    if (wgUpdateOrigins == null) {
      return '{"ok":true}';
    }
    final Pointer<Utf8> originsJsonPointer = originsJson.toNativeUtf8();
    try {
      return _readAndFreeNativeString(
        bindings,
        wgUpdateOrigins(originsJsonPointer),
      );
    } finally {
      malloc.free(originsJsonPointer);
    }
  }

  static String _executeNetworkChanged({
    required FfiWireguardNativeBindings bindings,
    required int probeTimeoutMilliseconds,
  }) {
    final Pointer<Utf8> Function(int)? wgNetworkChanged =
        bindings.wgNetworkChanged;
    if (wgNetworkChanged == null) {
      return '{"ok":false,"errorCode":"OPENFIN_WIREGUARD_HANDSHAKE_TIMEOUT",'
          '"message":"Loaded openfin_wg_netstack library does not export '
          'openfin_wg_network_changed."}';
    }
    return _readAndFreeNativeString(
      bindings,
      wgNetworkChanged(probeTimeoutMilliseconds),
    );
  }

  static String _executeStartCastRelay({
    required FfiWireguardNativeBindings bindings,
    required String configJson,
  }) {
    final Pointer<Utf8> Function(Pointer<Utf8>)? wgStartCastRelay =
        bindings.wgStartCastRelay;
    if (wgStartCastRelay == null) {
      return '{"ok":false,"errorCode":"OPENFIN_PLAYER_CAST_VPN_RELAY_UNAVAILABLE",'
          '"message":"Loaded openfin_wg_netstack library does not export '
          'openfin_wg_start_cast_relay."}';
    }
    final Pointer<Utf8> configJsonPointer = configJson.toNativeUtf8();
    try {
      return _readAndFreeNativeString(
        bindings,
        wgStartCastRelay(configJsonPointer),
      );
    } finally {
      malloc.free(configJsonPointer);
    }
  }

  static String _executeUpdateCastRelayAllowlist({
    required FfiWireguardNativeBindings bindings,
    required String allowlistJson,
  }) {
    final Pointer<Utf8> Function(Pointer<Utf8>)? wgUpdateCastRelayAllowlist =
        bindings.wgUpdateCastRelayAllowlist;
    if (wgUpdateCastRelayAllowlist == null) {
      return '{"ok":false,"errorCode":"OPENFIN_PLAYER_CAST_VPN_RELAY_UNAVAILABLE",'
          '"message":"Loaded openfin_wg_netstack library does not export '
          'openfin_wg_update_cast_relay_allowlist."}';
    }
    final Pointer<Utf8> allowlistJsonPointer = allowlistJson.toNativeUtf8();
    try {
      return _readAndFreeNativeString(
        bindings,
        wgUpdateCastRelayAllowlist(allowlistJsonPointer),
      );
    } finally {
      malloc.free(allowlistJsonPointer);
    }
  }

  static String _executeStopCastRelay({
    required FfiWireguardNativeBindings bindings,
  }) {
    final Pointer<Utf8> Function()? wgStopCastRelay = bindings.wgStopCastRelay;
    if (wgStopCastRelay == null) {
      return '{"ok":true}';
    }
    return _readAndFreeNativeString(bindings, wgStopCastRelay());
  }

  static String _readAndFreeNativeString(
    FfiWireguardNativeBindings bindings,
    Pointer<Utf8> nativeResultPointer,
  ) {
    if (nativeResultPointer == nullptr) {
      return '';
    }
    try {
      return nativeResultPointer.toDartString();
    } finally {
      bindings.wgFreeString(nativeResultPointer);
    }
  }
}
