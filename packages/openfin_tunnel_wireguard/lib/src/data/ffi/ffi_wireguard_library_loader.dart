import 'dart:ffi';
import 'dart:io';

/// Resolves and opens the compiled `openfin_wg_netstack` C-ABI native shared
/// library across Windows, Android, Linux, macOS, and iOS.
///
/// Safely catches missing-binary errors on unbuilt developer hosts or CI
/// runners without crashing the Dart VM.
abstract final class FfiWireguardLibraryLoader {
  static const String _requiredEntrySymbol = 'openfin_wg_start';

  /// Attempts to load `openfin_wg_netstack` from [overrideLibraryPath] (when
  /// supplied) or standard platform shared-library locations, returning `null`
  /// when no compiled binary is available on the current host ABI.
  static DynamicLibrary? tryOpen({String? overrideLibraryPath}) {
    final String trimmedOverride = (overrideLibraryPath ?? '').trim();
    if (trimmedOverride.isNotEmpty) {
      return _tryOpenCandidate(trimmedOverride);
    }

    if (Platform.isIOS) {
      try {
        final DynamicLibrary processLibrary = DynamicLibrary.process();
        if (processLibrary.providesSymbol(_requiredEntrySymbol)) {
          return processLibrary;
        }
      } on Object {
        return null;
      }
      return null;
    }

    for (final String candidate in _platformCandidatePaths()) {
      final DynamicLibrary? opened = _tryOpenCandidate(candidate);
      if (opened != null) {
        return opened;
      }
    }

    return null;
  }

  static List<String> _platformCandidatePaths() {
    if (Platform.isWindows) {
      return const <String>[
        'openfin_wg_netstack.dll',
        'packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/prebuilt/windows-x64/openfin_wg_netstack.dll',
      ];
    }
    if (Platform.isMacOS) {
      return const <String>[
        'libopenfin_wg_netstack.dylib',
        'packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/prebuilt/macos/libopenfin_wg_netstack.dylib',
      ];
    }
    if (Platform.isAndroid || Platform.isLinux) {
      return const <String>[
        'libopenfin_wg_netstack.so',
        'packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/prebuilt/linux/libopenfin_wg_netstack.so',
      ];
    }
    return const <String>[];
  }

  static DynamicLibrary? _tryOpenCandidate(String libraryPath) {
    try {
      final DynamicLibrary library = DynamicLibrary.open(libraryPath);
      if (library.providesSymbol(_requiredEntrySymbol)) {
        return library;
      }
    } on Object {
      return null;
    }
    return null;
  }
}
