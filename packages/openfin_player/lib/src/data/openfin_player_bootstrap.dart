import 'package:media_kit/media_kit.dart';

/// Bootstrap entry point initializing `media_kit` native `libmpv` bindings once
/// during application startup.
///
/// Invoked by composition roots (`apps/openfin_mobile`) prior to `runApp`, and
/// intentionally skipped in headless widget tests where native libraries are
/// not loaded.
abstract final class OpenfinPlayerBootstrap {
  static bool _isInitialized = false;

  /// Ensures `MediaKit.ensureInitialized()` has been called at least once.
  static void ensureInitialized({String? libmpv}) {
    if (_isInitialized) {
      return;
    }
    MediaKit.ensureInitialized(libmpv: libmpv);
    _isInitialized = true;
  }
}
