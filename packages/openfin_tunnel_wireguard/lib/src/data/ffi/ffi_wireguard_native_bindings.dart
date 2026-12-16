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
  /// Resolves all required C-ABI entrypoints from [library].
  FfiWireguardNativeBindings(DynamicLibrary library)
    : wgStart = library.lookupFunction<_NativeWgStartC, _NativeWgStartDart>(
        'openfin_wg_start',
      ),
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
