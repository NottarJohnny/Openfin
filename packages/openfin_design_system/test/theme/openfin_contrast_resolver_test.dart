import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('OpenfinContrastResolverTest', () {
    // Context: Contrast ratio is computed between pure black and pure white.
    // Expected result: Returns the maximum WCAG 2.1 contrast ratio of 21.0.
    test('calculateContrastRatio_blackAndWhite_returnsTwentyOne', () {
      final double contrastRatio =
          OpenfinContrastResolver.calculateContrastRatio(
            const Color(0xFF000000),
            const Color(0xFFFFFFFF),
          );

      expect(contrastRatio, closeTo(21.0, 0.001));
    });

    // Context: Accessible foreground ink is resolved for a deep dark cinema fill.
    // Expected result: Returns pure white lightInkForeground with WCAG AA contrast.
    test('selectAccessibleForegroundColor_darkBackground_returnsLightInk', () {
      const Color darkBackground = Color(0xFF09090D);
      final Color resolvedForeground =
          OpenfinContrastResolver.selectAccessibleForegroundColor(
            darkBackground,
          );

      expect(resolvedForeground, OpenfinContrastResolver.lightInkForeground);
      expect(
        OpenfinContrastResolver.calculateContrastRatio(
          darkBackground,
          resolvedForeground,
        ),
        greaterThanOrEqualTo(
          OpenfinContrastResolver.wcagAaMinimumContrastRatio,
        ),
      );
    });

    // Context: Accessible foreground ink is resolved for a bright pearlescent fill.
    // Expected result: Returns midnight-slate darkInkForeground with WCAG AA contrast.
    test('selectAccessibleForegroundColor_lightBackground_returnsDarkInk', () {
      const Color lightBackground = Color(0xFFF2F5FA);
      final Color resolvedForeground =
          OpenfinContrastResolver.selectAccessibleForegroundColor(
            lightBackground,
          );

      expect(resolvedForeground, OpenfinContrastResolver.darkInkForeground);
      expect(
        OpenfinContrastResolver.calculateContrastRatio(
          lightBackground,
          resolvedForeground,
        ),
        greaterThanOrEqualTo(
          OpenfinContrastResolver.wcagAaMinimumContrastRatio,
        ),
      );
    });

    // Context: Accessible foreground ink is resolved for a mid-luminance gray (#7A7A7A) where neither white nor midnight-slate reaches 4.5:1.
    // Expected result: Falls back to pureBlackInkForeground (#000000) achieving >= 4.5:1 contrast.
    test(
      'selectAccessibleForegroundColor_midLuminanceGray_fallsBackToPureBlackInk',
      () {
        const Color midLuminanceBackground = Color(0xFF7A7A7A);
        final Color resolvedForeground =
            OpenfinContrastResolver.selectAccessibleForegroundColor(
              midLuminanceBackground,
            );

        expect(
          resolvedForeground,
          OpenfinContrastResolver.pureBlackInkForeground,
        );
        expect(
          OpenfinContrastResolver.calculateContrastRatio(
            midLuminanceBackground,
            resolvedForeground,
          ),
          greaterThanOrEqualTo(
            OpenfinContrastResolver.wcagAaMinimumContrastRatio,
          ),
        );
      },
    );

    // Context: Every opaque grayscale luminance level from 0 through 255 is evaluated by selectAccessibleForegroundColor.
    // Expected result: All 256 grayscale levels strictly achieve WCAG 2.1 AA (>= 4.5:1) contrast.
    test(
      'selectAccessibleForegroundColor_all256GrayscaleLevels_satisfiesWcagAa',
      () {
        for (int grayChannel = 0; grayChannel <= 255; grayChannel++) {
          final Color grayscaleBackground = Color.fromARGB(
            255,
            grayChannel,
            grayChannel,
            grayChannel,
          );
          final Color resolvedForeground =
              OpenfinContrastResolver.selectAccessibleForegroundColor(
                grayscaleBackground,
              );
          final double contrastRatio =
              OpenfinContrastResolver.calculateContrastRatio(
                grayscaleBackground,
                resolvedForeground,
              );

          expect(
            contrastRatio,
            greaterThanOrEqualTo(
              OpenfinContrastResolver.wcagAaMinimumContrastRatio,
            ),
            reason:
                'Grayscale channel $grayChannel failed WCAG 2.1 AA '
                '(contrast: $contrastRatio).',
          );
        }
      },
    );
  });
}
