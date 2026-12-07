import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('OpenfinBreakpointTest', () {
    // Context: Viewport widths strictly below the compact upper threshold (600dp) are evaluated.
    // Expected result: Classifies every width as OpenfinBreakpoint.compact with supportsSplitWidth false.
    test('fromWidth_belowCompactThreshold_returnsCompact', () {
      expect(OpenfinBreakpoint.fromWidth(0.0), OpenfinBreakpoint.compact);
      expect(OpenfinBreakpoint.fromWidth(360.0), OpenfinBreakpoint.compact);
      expect(OpenfinBreakpoint.fromWidth(599.9), OpenfinBreakpoint.compact);
      expect(OpenfinBreakpoint.compact.supportsSplitWidth, isFalse);
    });

    // Context: Viewport widths from 600dp inclusive up to 1024dp exclusive are evaluated.
    // Expected result: Classifies every width as OpenfinBreakpoint.medium with supportsSplitWidth true.
    test('fromWidth_withinMediumRange_returnsMedium', () {
      expect(
        OpenfinBreakpoint.fromWidth(OpenfinBreakpoint.compactMaxWidth),
        OpenfinBreakpoint.medium,
      );
      expect(OpenfinBreakpoint.fromWidth(800.0), OpenfinBreakpoint.medium);
      expect(OpenfinBreakpoint.fromWidth(1023.9), OpenfinBreakpoint.medium);
      expect(OpenfinBreakpoint.medium.supportsSplitWidth, isTrue);
    });

    // Context: Viewport widths at or above the expanded threshold (1024dp) are evaluated.
    // Expected result: Classifies every width as OpenfinBreakpoint.expanded with supportsSplitWidth true.
    test('fromWidth_atOrAboveExpandedThreshold_returnsExpanded', () {
      expect(
        OpenfinBreakpoint.fromWidth(OpenfinBreakpoint.mediumMaxWidth),
        OpenfinBreakpoint.expanded,
      );
      expect(OpenfinBreakpoint.fromWidth(1440.0), OpenfinBreakpoint.expanded);
      expect(OpenfinBreakpoint.expanded.supportsSplitWidth, isTrue);
    });

    // Context: Split-layout eligibility is evaluated across compact phones, portrait tablets, square viewports, and landscape tablets.
    // Expected result: Returns true exclusively for landscape viewports (width > height) with width >= 600dp; portrait tablets return false.
    test(
      'isSplitLayoutForViewport_portraitAndLandscapeViewports_allowsLandscapeMediumAndExpandedOnly',
      () {
        // Compact phones (portrait and narrow landscape < 600dp).
        expect(
          OpenfinBreakpoint.isSplitLayoutForViewport(
            viewportWidth: 390.0,
            viewportHeight: 844.0,
          ),
          isFalse,
        );
        expect(
          OpenfinBreakpoint.isSplitLayoutForViewport(
            viewportWidth: 560.0,
            viewportHeight: 360.0,
          ),
          isFalse,
        );

        // Portrait tablets (e.g., Xiaomi Pad Mini 768x1024) and square screens.
        expect(
          OpenfinBreakpoint.isSplitLayoutForViewport(
            viewportWidth: 768.0,
            viewportHeight: 1024.0,
          ),
          isFalse,
        );
        expect(
          OpenfinBreakpoint.isSplitLayoutForViewport(
            viewportWidth: 1024.0,
            viewportHeight: 1366.0,
          ),
          isFalse,
        );
        expect(
          OpenfinBreakpoint.isSplitLayoutForViewport(
            viewportWidth: 900.0,
            viewportHeight: 900.0,
          ),
          isFalse,
        );

        // Landscape medium & expanded viewports.
        expect(
          OpenfinBreakpoint.isSplitLayoutForViewport(
            viewportWidth: 900.0,
            viewportHeight: 600.0,
          ),
          isTrue,
        );
        expect(
          OpenfinBreakpoint.isSplitLayoutForViewport(
            viewportWidth: 1024.0,
            viewportHeight: 768.0,
          ),
          isTrue,
        );
        expect(
          OpenfinBreakpoint.isSplitLayoutForViewport(
            viewportWidth: 1280.0,
            viewportHeight: 800.0,
          ),
          isTrue,
        );
      },
    );
  });
}
