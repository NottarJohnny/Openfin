import 'dart:ffi';

import 'package:meta/meta.dart';

import 'ffi_wireguard_library_loader.dart';
import 'ffi_wireguard_native_bindings.dart';

/// Per-isolate cache of opened `openfin_wg_netstack` [DynamicLibrary] handles
/// and resolved [FfiWireguardNativeBindings] symbol tables keyed by normalized
/// library path.
///
/// ### Why This Exists (Issue #54)
/// Previously, every FFI helper called `DynamicLibrary.open` (`dlopen`) and
/// `library.lookupFunction` (`dlsym`) repeatedly on every telemetry check and
/// HTTP chunk read. Caching resolved symbol bindings per isolate eliminates
/// redundant dynamic linker lookups and keeps control-plane calls allocation-free.
abstract final class FfiWireguardLibraryCache {
  static final Map<
    String,
    ({DynamicLibrary library, FfiWireguardNativeBindings bindings})?
  >
  _entriesByPath =
      <
        String,
        ({DynamicLibrary library, FfiWireguardNativeBindings bindings})?
      >{};

  /// Returns cached [FfiWireguardNativeBindings] for [overrideLibraryPath],
  /// opening and resolving symbols once per isolate. Returns `null` when no
  /// compiled `openfin_wg_netstack` shared library is available on this ABI.
  static FfiWireguardNativeBindings? tryGetBindings({
    String? overrideLibraryPath,
  }) {
    return _resolveEntry(overrideLibraryPath)?.bindings;
  }

  /// Returns the cached [DynamicLibrary] handle for [overrideLibraryPath], or
  /// `null` when unavailable.
  static DynamicLibrary? tryGetLibrary({String? overrideLibraryPath}) {
    return _resolveEntry(overrideLibraryPath)?.library;
  }

  /// Clears the per-isolate cache so unit tests can exercise fresh lookup
  /// paths deterministically.
  @visibleForTesting
  static void clearCache() {
    _entriesByPath.clear();
  }

  static ({DynamicLibrary library, FfiWireguardNativeBindings bindings})?
  _resolveEntry(String? overrideLibraryPath) {
    final String cacheKey = (overrideLibraryPath ?? '').trim();
    if (_entriesByPath.containsKey(cacheKey)) {
      return _entriesByPath[cacheKey];
    }

    final DynamicLibrary? library = FfiWireguardLibraryLoader.tryOpen(
      overrideLibraryPath: cacheKey.isEmpty ? null : cacheKey,
    );
    if (library == null) {
      _entriesByPath[cacheKey] = null;
      return null;
    }

    final ({DynamicLibrary library, FfiWireguardNativeBindings bindings})
    entry = (library: library, bindings: FfiWireguardNativeBindings(library));
    _entriesByPath[cacheKey] = entry;
    return entry;
  }
}
