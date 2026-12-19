/// Resolves container logical widths and device pixel ratios into discrete
/// image decode width buckets for Flutter's `ImageCache` (`cacheWidth` /
/// `ResizeImage`).
///
/// ### Why Discrete Buckets?
/// Decoding remote posters and backdrops at raw 2K/4K resolution wastes
/// significant RAM and GPU texture upload bandwidth, while passing unrounded
/// exact pixel widths fragments `ImageCache` keys across minor responsive
/// viewport changes. Rounding `(logicalWidth * devicePixelRatio).ceil()` up
/// into a small set of canonical buckets maximizes cache reuse while capping
/// decoded bitmap memory.
abstract final class ImageDecodeDimensionBucketResolver {
  /// Ordered discrete physical-pixel width buckets covering compact poster
  /// tiles through widescreen tablet/desktop hero backdrops.
  static const List<int> decodeWidthBuckets = <int>[
    180,
    320,
    480,
    720,
    1080,
    1440,
  ];

  /// Rounds `(logicalWidth * devicePixelRatio).ceil()` up to the nearest bucket
  /// in [decodeWidthBuckets], capped at `1440`.
  ///
  /// Returns `null` when [logicalWidth] or [devicePixelRatio] is non-finite or
  /// `<= 0` (for example inside an unbounded layout constraint), allowing
  /// callers to fall back gracefully without crashing.
  static int? resolve({
    required double logicalWidth,
    required double devicePixelRatio,
  }) {
    if (!logicalWidth.isFinite ||
        logicalWidth <= 0 ||
        !devicePixelRatio.isFinite ||
        devicePixelRatio <= 0) {
      return null;
    }

    final double rawPhysicalWidth = logicalWidth * devicePixelRatio;
    if (!rawPhysicalWidth.isFinite || rawPhysicalWidth <= 0) {
      return null;
    }

    final int physicalPixelWidth = rawPhysicalWidth.ceil();
    for (final int bucketWidth in decodeWidthBuckets) {
      if (physicalPixelWidth <= bucketWidth) {
        return bucketWidth;
      }
    }

    // WHY: Cap decode width at the largest bucket (`1440`) so ultra-dense
    // displays never allocate multi-megabyte 4K textures for UI artwork.
    return decodeWidthBuckets.last;
  }
}
