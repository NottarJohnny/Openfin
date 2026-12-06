import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('OpenfinBreakpointTest', () {
    // Context: Viewport widths strictly below the compact upper threshold (600dp) are evaluated.
    // Expected result: Classifies every width as OpenfinBreakpoint.compact with isSplitLayout false.
    test('fromWidth_belowCompactThreshold_returnsCompact', () {
      expect(OpenfinBreakpoint.fromWidth(0.0), OpenfinBreakpoint.compact);
      expect(OpenfinBreakpoint.fromWidth(360.0), OpenfinBreakpoint.compact);
      expect(OpenfinBreakpoint.fromWidth(599.9), OpenfinBreakpoint.compact);
      expect(OpenfinBreakpoint.compact.isSplitLayout, isFalse);
    });

    // Context: Viewport widths from 600dp inclusive up to 1024dp exclusive are evaluated.
    // Expected result: Classifies every width as OpenfinBreakpoint.medium with isSplitLayout true.
    test('fromWidth_withinMediumRange_returnsMedium', () {
      expect(
        OpenfinBreakpoint.fromWidth(OpenfinBreakpoint.compactMaxWidth),
        OpenfinBreakpoint.medium,
      );
      expect(OpenfinBreakpoint.fromWidth(800.0), OpenfinBreakpoint.medium);
      expect(OpenfinBreakpoint.fromWidth(1023.9), OpenfinBreakpoint.medium);
      expect(OpenfinBreakpoint.medium.isSplitLayout, isTrue);
    });

    // Context: Viewport widths at or above the expanded threshold (1024dp) are evaluated.
    // Expected result: Classifies every width as OpenfinBreakpoint.expanded with isSplitLayout true.
    test('fromWidth_atOrAboveExpandedThreshold_returnsExpanded', () {
      expect(
        OpenfinBreakpoint.fromWidth(OpenfinBreakpoint.mediumMaxWidth),
        OpenfinBreakpoint.expanded,
      );
      expect(OpenfinBreakpoint.fromWidth(1440.0), OpenfinBreakpoint.expanded);
      expect(OpenfinBreakpoint.expanded.isSplitLayout, isTrue);
    });
  });
}
