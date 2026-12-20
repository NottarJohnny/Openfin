import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('ImageDecodeDimensionBucketResolverTest', () {
    // Context: Valid logical widths and device pixel ratios span all bucket ranges including above the 1440px cap.
    // Expected result: Rounds (logicalWidth * devicePixelRatio).ceil() up into the discrete buckets 180, 320, 480, 720, 1080, and 1440.
    test('resolve_validDimensions_roundsIntoDiscreteBucketsAndCapsAt1440', () {
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: 50,
          devicePixelRatio: 2.0,
        ),
        180,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: 90,
          devicePixelRatio: 2.0,
        ),
        180,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: 100,
          devicePixelRatio: 2.0,
        ),
        320,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: 160,
          devicePixelRatio: 2.5,
        ),
        480,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: 250,
          devicePixelRatio: 2.5,
        ),
        720,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: 400,
          devicePixelRatio: 2.5,
        ),
        1080,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: 600,
          devicePixelRatio: 2.0,
        ),
        1440,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: 1200,
          devicePixelRatio: 3.0,
        ),
        1440,
      );
    });

    // Context: Logical width or device pixel ratio is non-finite (infinity/NaN) or non-positive (<= 0).
    // Expected result: Returns null gracefully so callers can fall back without throwing.
    test('resolve_nonFiniteOrNonPositiveInputs_returnsNull', () {
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: double.infinity,
          devicePixelRatio: 2.0,
        ),
        isNull,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: double.nan,
          devicePixelRatio: 2.0,
        ),
        isNull,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: 0,
          devicePixelRatio: 2.0,
        ),
        isNull,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: -120,
          devicePixelRatio: 2.0,
        ),
        isNull,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: 200,
          devicePixelRatio: 0,
        ),
        isNull,
      );
      expect(
        ImageDecodeDimensionBucketResolver.resolve(
          logicalWidth: 200,
          devicePixelRatio: double.infinity,
        ),
        isNull,
      );
    });
  });
}
