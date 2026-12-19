import 'package:material_ui/material_ui.dart';

import 'image_decode_dimension_bucket_resolver.dart';

/// Reusable, zero-blur, edge-to-edge horizontal backdrop surface with an
/// ordered multi-URL fallback chain.
///
/// Attempts each non-empty URL in [imageUrls] sequentially using
/// `BoxFit.cover` and `gaplessPlayback: true`. When a candidate fails to load
/// (for example HTTP `404` or transient network failure), the widget silently
/// advances to the next candidate without displaying a broken-image icon. If
/// [imageUrls] is empty or every candidate fails, a clean opaque
/// [fallbackColor] canvas (default `Colors.black`) is rendered.
///
/// This component introduces **zero** `BackdropFilter` layers so it stays
/// strictly within Openfin's GPU blur budget and remains safe under Reduced
/// Transparency mode.
final class MediaBackdropImageWidget extends StatefulWidget {
  /// Creates a [MediaBackdropImageWidget].
  const MediaBackdropImageWidget({
    required this.imageUrls,
    this.fallbackColor = Colors.black,
    this.imageProviderBuilder,
    super.key,
  });

  /// Ordered priority list of remote horizontal backdrop image URLs to try.
  final List<String> imageUrls;

  /// Opaque background canvas color rendered beneath loading images and when
  /// [imageUrls] is empty or all candidates fail to load.
  final Color fallbackColor;

  /// Optional factory building an [ImageProvider] for a given URL.
  ///
  /// Defaults to `NetworkImage.new` in production; injectable in widget tests
  /// to exercise fallback progression deterministically without live HTTP.
  final ImageProvider<Object> Function(String url)? imageProviderBuilder;

  @override
  State<MediaBackdropImageWidget> createState() =>
      _MediaBackdropImageWidgetState();
}

final class _MediaBackdropImageWidgetState
    extends State<MediaBackdropImageWidget> {
  List<String> _normalizedUrls = const <String>[];
  int _currentCandidateIndex = 0;
  int _listGeneration = 0;
  int? _scheduledAdvanceFromIndex;

  @override
  void initState() {
    super.initState();
    _normalizedUrls = _normalizeUrls(widget.imageUrls);
  }

  @override
  void didUpdateWidget(covariant MediaBackdropImageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final List<String> nextNormalizedUrls = _normalizeUrls(widget.imageUrls);
    // WHY: Callers frequently pass a freshly allocated list literal on parent
    // rebuilds. Comparing normalized URL contents avoids resetting fallback
    // progress back to a known-failing candidate when the URLs did not change.
    if (!_areStringListsEqual(_normalizedUrls, nextNormalizedUrls)) {
      _normalizedUrls = nextNormalizedUrls;
      _currentCandidateIndex = 0;
      _listGeneration += 1;
      _scheduledAdvanceFromIndex = null;
    }
  }

  void _scheduleFallbackAdvance({
    required int failedIndex,
    required int listGeneration,
  }) {
    if (_scheduledAdvanceFromIndex == failedIndex) {
      return;
    }
    _scheduledAdvanceFromIndex = failedIndex;

    // WHY: `Image.errorBuilder` runs during build/paint, where synchronous
    // `setState` triggers a framework assertion. Advancing on a post-frame
    // callback guarded by `mounted`, `_listGeneration`, and the exact
    // `failedIndex` guarantees each failed candidate advances at most once and
    // never skips a valid candidate after a URL-list update.
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted ||
          listGeneration != _listGeneration ||
          _currentCandidateIndex != failedIndex) {
        return;
      }
      setState(() {
        _currentCandidateIndex = failedIndex + 1;
        _scheduledAdvanceFromIndex = null;
      });
    });
  }

  static List<String> _normalizeUrls(List<String> rawUrls) {
    final List<String> normalized = <String>[];
    for (final String candidate in rawUrls) {
      final String trimmed = candidate.trim();
      if (trimmed.isNotEmpty) {
        normalized.add(trimmed);
      }
    }
    return normalized;
  }

  static bool _areStringListsEqual(List<String> first, List<String> second) {
    if (first.length != second.length) {
      return false;
    }
    for (int index = 0; index < first.length; index += 1) {
      if (first[index] != second[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (_currentCandidateIndex >= _normalizedUrls.length) {
      return ColoredBox(
        color: widget.fallbackColor,
        child: const SizedBox.expand(),
      );
    }

    final int candidateIndex = _currentCandidateIndex;
    final int activeGeneration = _listGeneration;
    final String activeUrl = _normalizedUrls[candidateIndex];
    final ImageProvider<Object> Function(String url)? customProviderBuilder =
        widget.imageProviderBuilder;

    if (customProviderBuilder != null) {
      return ColoredBox(
        color: widget.fallbackColor,
        child: SizedBox.expand(
          child: Image(
            image: customProviderBuilder(activeUrl),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder:
                (
                  BuildContext imageContext,
                  Object error,
                  StackTrace? stackTrace,
                ) {
                  _scheduleFallbackAdvance(
                    failedIndex: candidateIndex,
                    listGeneration: activeGeneration,
                  );
                  return ColoredBox(color: widget.fallbackColor);
                },
          ),
        ),
      );
    }

    return ColoredBox(
      color: widget.fallbackColor,
      child: SizedBox.expand(
        child: LayoutBuilder(
          builder: (BuildContext layoutContext, BoxConstraints constraints) {
            // WHY: Apply bucketed decode resizing strictly on the default
            // `NetworkImage` path so wide backdrops stay bounded in RAM while
            // injected test `imageProviderBuilder` overrides remain untouched.
            final int? decodeWidth = ImageDecodeDimensionBucketResolver.resolve(
              logicalWidth: constraints.maxWidth,
              devicePixelRatio: MediaQuery.devicePixelRatioOf(layoutContext),
            );
            final ImageProvider<Object> imageProvider =
                ResizeImage.resizeIfNeeded(
                  decodeWidth,
                  null,
                  NetworkImage(activeUrl),
                );
            return Image(
              image: imageProvider,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              gaplessPlayback: true,
              excludeFromSemantics: true,
              errorBuilder:
                  (
                    BuildContext imageContext,
                    Object error,
                    StackTrace? stackTrace,
                  ) {
                    _scheduleFallbackAdvance(
                      failedIndex: candidateIndex,
                      listGeneration: activeGeneration,
                    );
                    return ColoredBox(color: widget.fallbackColor);
                  },
            );
          },
        ),
      ),
    );
  }
}
