import 'package:flutter/painting.dart';

/// Configures deterministic RAM bounds on Flutter's global decoded-image cache
/// (`PaintingBinding.instance.imageCache`).
///
/// ### Why Bounded `ImageCache`? (Issue #54)
/// Flutter's default `ImageCache` allows up to `1000` decoded bitmaps and
/// `100 MiB` of uncompressed RGBA memory. Combined with dense poster grids,
/// `16:9` spotlight backdrops, and high-DPI mobile screens, unbounded retention
/// raises mobile RSS pressure and triggers OS OOM kills during long Catalogue
/// and Library browsing sessions. Pairing `250` entries / `64 MiB` with
/// bucketed `cacheWidth` decode sizing keeps image memory bounded without
/// causing visible eviction thrashing.
abstract final class OpenfinImageCacheConfigurator {
  /// Maximum number of decoded image entries retained in RAM (`250`).
  static const int defaultMaxEntries = 250;

  /// Maximum decoded bitmap memory retained in RAM (`64 MiB`).
  static const int defaultMaxBytes = 64 * 1024 * 1024;

  /// Applies [maxEntries] and [maxBytes] to `PaintingBinding.instance.imageCache`.
  ///
  /// Must be called after `WidgetsFlutterBinding.ensureInitialized()`.
  static void configure({
    int maxEntries = defaultMaxEntries,
    int maxBytes = defaultMaxBytes,
  }) {
    final ImageCache imageCache = PaintingBinding.instance.imageCache;
    imageCache.maximumSize = maxEntries;
    imageCache.maximumSizeBytes = maxBytes;
  }
}
