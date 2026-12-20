import 'dart:ffi';

import 'package:ffi/ffi.dart';

typedef _NativeWgStartC =
    Pointer<Utf8> Function(
      Pointer<Utf8> uapiConfig,
      Pointer<Utf8> addressesCsv,
      Pointer<Utf8> dnsCsv,
      Int32 mtu,
      Int32 handshakeTimeoutMilliseconds,
    );
typedef _NativeWgStartDart =
    Pointer<Utf8> Function(
      Pointer<Utf8> uapiConfig,
      Pointer<Utf8> addressesCsv,
      Pointer<Utf8> dnsCsv,
      int mtu,
      int handshakeTimeoutMilliseconds,
    );

typedef _NativeWgStartWithBridgeC =
    Pointer<Utf8> Function(
      Pointer<Utf8> uapiConfig,
      Pointer<Utf8> addressesCsv,
      Pointer<Utf8> dnsCsv,
      Int32 mtu,
      Int32 handshakeTimeoutMilliseconds,
      Pointer<Utf8> originsJson,
    );
typedef _NativeWgStartWithBridgeDart =
    Pointer<Utf8> Function(
      Pointer<Utf8> uapiConfig,
      Pointer<Utf8> addressesCsv,
      Pointer<Utf8> dnsCsv,
      int mtu,
      int handshakeTimeoutMilliseconds,
      Pointer<Utf8> originsJson,
    );

typedef _NativeWgUpdateOriginsC =
    Pointer<Utf8> Function(Pointer<Utf8> originsJson);
typedef _NativeWgUpdateOriginsDart =
    Pointer<Utf8> Function(Pointer<Utf8> originsJson);

typedef _NativeWgNetworkChangedC =
    Pointer<Utf8> Function(Int32 probeTimeoutMilliseconds);
typedef _NativeWgNetworkChangedDart =
    Pointer<Utf8> Function(int probeTimeoutMilliseconds);

typedef _NativeWgStartCastRelayC =
    Pointer<Utf8> Function(Pointer<Utf8> configJson);
typedef _NativeWgStartCastRelayDart =
    Pointer<Utf8> Function(Pointer<Utf8> configJson);

typedef _NativeWgUpdateCastRelayAllowlistC =
    Pointer<Utf8> Function(Pointer<Utf8> allowlistJson);
typedef _NativeWgUpdateCastRelayAllowlistDart =
    Pointer<Utf8> Function(Pointer<Utf8> allowlistJson);

typedef _NativeWgStopCastRelayC = Pointer<Utf8> Function();
typedef _NativeWgStopCastRelayDart = Pointer<Utf8> Function();

typedef _NativeWgStopC = Void Function();
typedef _NativeWgStopDart = void Function();

typedef _NativeWgGetStatsC = Pointer<Utf8> Function();
typedef _NativeWgGetStatsDart = Pointer<Utf8> Function();

typedef _NativeWgHttpOpenC =
    Pointer<Utf8> Function(
      Pointer<Utf8> requestJson,
      Pointer<Uint8> requestBodyPointer,
      Int32 requestBodyLength,
    );
typedef _NativeWgHttpOpenDart =
    Pointer<Utf8> Function(
      Pointer<Utf8> requestJson,
      Pointer<Uint8> requestBodyPointer,
      int requestBodyLength,
    );

typedef _NativeWgHttpReadChunkC =
    Int32 Function(
      Int64 handle,
      Pointer<Uint8> chunkBufferPointer,
      Int32 bufferCapacity,
    );
typedef _NativeWgHttpReadChunkDart =
    int Function(
      int handle,
      Pointer<Uint8> chunkBufferPointer,
      int bufferCapacity,
    );

typedef _NativeWgHttpCloseC = Void Function(Int64 handle);
typedef _NativeWgHttpCloseDart = void Function(int handle);

typedef _NativeWgFreeStringC = Void Function(Pointer<Utf8> nativeStringPointer);
typedef _NativeWgFreeStringDart =
    void Function(Pointer<Utf8> nativeStringPointer);

/// Typed `dart:ffi` symbol bindings for `openfin_wg_netstack`.
final class FfiWireguardNativeBindings {
  /// Resolves all required C-ABI entrypoints from [library], plus optional
  /// Issue #54 native-bridge and roaming entrypoints via `providesSymbol(...)`
  /// so older prebuilt binaries continue to load cleanly with Dart loopback
  /// fallback.
  FfiWireguardNativeBindings(DynamicLibrary library)
    : wgStart = library.lookupFunction<_NativeWgStartC, _NativeWgStartDart>(
        'openfin_wg_start',
      ),
      wgStartWithBridge = library.providesSymbol('openfin_wg_start_with_bridge')
          ? library.lookupFunction<
              _NativeWgStartWithBridgeC,
              _NativeWgStartWithBridgeDart
            >('openfin_wg_start_with_bridge')
          : null,
      wgUpdateOrigins = library.providesSymbol('openfin_wg_update_origins')
          ? library.lookupFunction<
              _NativeWgUpdateOriginsC,
              _NativeWgUpdateOriginsDart
            >('openfin_wg_update_origins')
          : null,
      wgNetworkChanged = library.providesSymbol('openfin_wg_network_changed')
          ? library.lookupFunction<
              _NativeWgNetworkChangedC,
              _NativeWgNetworkChangedDart
            >('openfin_wg_network_changed')
          : null,
      wgStartCastRelay = library.providesSymbol('openfin_wg_start_cast_relay')
          ? library.lookupFunction<
              _NativeWgStartCastRelayC,
              _NativeWgStartCastRelayDart
            >('openfin_wg_start_cast_relay')
          : null,
      wgUpdateCastRelayAllowlist =
          library.providesSymbol('openfin_wg_update_cast_relay_allowlist')
          ? library.lookupFunction<
              _NativeWgUpdateCastRelayAllowlistC,
              _NativeWgUpdateCastRelayAllowlistDart
            >('openfin_wg_update_cast_relay_allowlist')
          : null,
      wgStopCastRelay = library.providesSymbol('openfin_wg_stop_cast_relay')
          ? library.lookupFunction<
              _NativeWgStopCastRelayC,
              _NativeWgStopCastRelayDart
            >('openfin_wg_stop_cast_relay')
          : null,
      wgStop = library.lookupFunction<_NativeWgStopC, _NativeWgStopDart>(
        'openfin_wg_stop',
      ),
      wgGetStats = library
          .lookupFunction<_NativeWgGetStatsC, _NativeWgGetStatsDart>(
            'openfin_wg_get_stats',
          ),
      wgHttpOpen = library
          .lookupFunction<_NativeWgHttpOpenC, _NativeWgHttpOpenDart>(
            'openfin_wg_http_open',
          ),
      wgHttpReadChunk = library
          .lookupFunction<_NativeWgHttpReadChunkC, _NativeWgHttpReadChunkDart>(
            'openfin_wg_http_read_chunk',
          ),
      wgHttpClose = library
          .lookupFunction<_NativeWgHttpCloseC, _NativeWgHttpCloseDart>(
            'openfin_wg_http_close',
          ),
      wgFreeString = library
          .lookupFunction<_NativeWgFreeStringC, _NativeWgFreeStringDart>(
            'openfin_wg_free_string',
          );

  /// Starts userspace `wireguard-go` + `gVisor netstack` and verifies peer handshake.
  final Pointer<Utf8> Function(
    Pointer<Utf8> uapiConfig,
    Pointer<Utf8> addressesCsv,
    Pointer<Utf8> dnsCsv,
    int mtu,
    int handshakeTimeoutMilliseconds,
  )
  wgStart;

  /// Optional native bridge startup symbol (`openfin_wg_start_with_bridge`).
  final Pointer<Utf8> Function(
    Pointer<Utf8> uapiConfig,
    Pointer<Utf8> addressesCsv,
    Pointer<Utf8> dnsCsv,
    int mtu,
    int handshakeTimeoutMilliseconds,
    Pointer<Utf8> originsJson,
  )?
  wgStartWithBridge;

  /// Optional native bridge atomic allowlist update symbol
  /// (`openfin_wg_update_origins`).
  final Pointer<Utf8> Function(Pointer<Utf8> originsJson)? wgUpdateOrigins;

  /// Optional non-destructive roaming UDP rebind & liveness probe symbol
  /// (`openfin_wg_network_changed`).
  final Pointer<Utf8> Function(int probeTimeoutMilliseconds)? wgNetworkChanged;

  /// Optional embedded LAN Cast relay start symbol
  /// (`openfin_wg_start_cast_relay`).
  final Pointer<Utf8> Function(Pointer<Utf8> configJson)? wgStartCastRelay;

  /// Optional embedded LAN Cast relay allowlist update symbol
  /// (`openfin_wg_update_cast_relay_allowlist`).
  final Pointer<Utf8> Function(Pointer<Utf8> allowlistJson)?
  wgUpdateCastRelayAllowlist;

  /// Optional embedded LAN Cast relay stop symbol
  /// (`openfin_wg_stop_cast_relay`).
  final Pointer<Utf8> Function()? wgStopCastRelay;

  /// Returns `true` when the loaded shared library exports both
  /// `openfin_wg_start_with_bridge` and `openfin_wg_update_origins`.
  bool get supportsNativeLoopbackBridge =>
      wgStartWithBridge != null && wgUpdateOrigins != null;

  /// Returns `true` when the loaded shared library exports
  /// `openfin_wg_network_changed`.
  bool get supportsNetworkChanged => wgNetworkChanged != null;

  /// Returns `true` when the loaded shared library exports all three embedded
  /// LAN Cast relay C-ABI symbols.
  bool get supportsLanCastRelay =>
      wgStartCastRelay != null &&
      wgUpdateCastRelayAllowlist != null &&
      wgStopCastRelay != null;

  /// Stops the active userspace WireGuard runtime.
  final void Function() wgStop;

  /// Reads live UAPI handshake and RX/TX byte counters.
  final Pointer<Utf8> Function() wgGetStats;

  /// Opens an HTTP request inside `gVisor netstack` and returns a stream handle.
  final Pointer<Utf8> Function(
    Pointer<Utf8> requestJson,
    Pointer<Uint8> requestBodyPointer,
    int requestBodyLength,
  )
  wgHttpOpen;

  /// Reads up to `bufferCapacity` bytes from an open `netstack` response handle.
  final int Function(
    int handle,
    Pointer<Uint8> chunkBufferPointer,
    int bufferCapacity,
  )
  wgHttpReadChunk;

  /// Closes an open `netstack` HTTP response stream handle.
  final void Function(int handle) wgHttpClose;

  /// Frees a `C.CString` allocated by the Go shared library.
  final void Function(Pointer<Utf8> nativeStringPointer) wgFreeString;
}
