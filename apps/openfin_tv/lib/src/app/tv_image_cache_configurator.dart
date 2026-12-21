import 'package:flutter/painting.dart';

/// Configures deterministic RAM bounds on Flutter's global decoded-image cache
/// (`PaintingBinding.instance.imageCache`) tuned for living-room Android TV and
/// entry-level 32-bit Amazon Fire TV sticks (1–2 GiB system RAM).
abstract final class TvImageCacheConfigurator {
  /// Maximum number of decoded image entries retained in TV RAM (`160`).
  static const int defaultMaxEntries = 160;

  /// Maximum decoded bitmap memory retained in TV RAM (`48 MiB`).
  static const int defaultMaxBytes = 48 * 1024 * 1024;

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
