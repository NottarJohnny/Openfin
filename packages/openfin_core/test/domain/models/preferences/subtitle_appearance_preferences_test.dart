import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SubtitleAppearancePreferencesTest', () {
    // Context: The canonical default SubtitleAppearancePreferences constant is inspected.
    // Expected result: Defaults match showBackground=true, backgroundOpacity=0.65, and fontSize=24.0.
    test('defaults_returnsCanonicalSubtitleDefaults', () {
      const SubtitleAppearancePreferences defaults =
          SubtitleAppearancePreferences.defaults;

      expect(defaults.showBackground, isTrue);
      expect(defaults.backgroundOpacity, 0.65);
      expect(defaults.fontSize, 24.0);
    });

    // Context: SubtitleAppearancePreferences holds out-of-range backgroundOpacity and fontSize values.
    // Expected result: toRenderStyle clamps backgroundOpacity into 0.0..1.0 and fontSize into 14.0..40.0.
    test('toRenderStyle_outOfRangeValues_clampsToValidBounds', () {
      const SubtitleAppearancePreferences belowMin =
          SubtitleAppearancePreferences(
            showBackground: false,
            backgroundOpacity: -0.5,
            fontSize: 4.0,
          );
      const SubtitleAppearancePreferences aboveMax =
          SubtitleAppearancePreferences(backgroundOpacity: 1.8, fontSize: 80.0);

      final PlayerSubtitleRenderStyle lowStyle = belowMin.toRenderStyle();
      final PlayerSubtitleRenderStyle highStyle = aboveMax.toRenderStyle();

      expect(lowStyle.showBackground, isFalse);
      expect(
        lowStyle.backgroundOpacity,
        SubtitleAppearancePreferences.minBackgroundOpacity,
      );
      expect(lowStyle.fontSize, SubtitleAppearancePreferences.minFontSize);

      expect(highStyle.showBackground, isTrue);
      expect(
        highStyle.backgroundOpacity,
        SubtitleAppearancePreferences.maxBackgroundOpacity,
      );
      expect(highStyle.fontSize, SubtitleAppearancePreferences.maxFontSize);
    });

    // Context: Two SubtitleAppearancePreferences instances share identical values while a copyWith instance modifies one field.
    // Expected result: Identical instances compare equal with matching hashCode, whereas modified copies compare unequal.
    test('equalityAndCopyWith_matchesValueSemantics', () {
      const SubtitleAppearancePreferences first = SubtitleAppearancePreferences(
        backgroundOpacity: 0.75,
        fontSize: 28.0,
      );
      const SubtitleAppearancePreferences second =
          SubtitleAppearancePreferences(
            backgroundOpacity: 0.75,
            fontSize: 28.0,
          );
      final SubtitleAppearancePreferences updated = first.copyWith(
        showBackground: false,
        fontSize: 32.0,
      );

      expect(first, equals(second));
      expect(first.hashCode, equals(second.hashCode));
      expect(updated.showBackground, isFalse);
      expect(updated.backgroundOpacity, 0.75);
      expect(updated.fontSize, 32.0);
      expect(updated, isNot(equals(first)));
    });
  });
}
