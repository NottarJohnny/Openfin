import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_player/src/presentation/media_kit_subtitle_configuration_mapper.dart';

void main() {
  group('MediaKitSubtitleConfigurationMapperTest', () {
    // Context: SubtitleAppearancePreferences has showBackground enabled with custom opacity and fontSize.
    // Expected result: Produces a SubtitleViewConfiguration with matching fontSize and dark background using the configured opacity.
    test(
      'toSubtitleViewConfiguration_backgroundEnabled_appliesOpacityAndFontSize',
      () {
        const SubtitleAppearancePreferences preferences =
            SubtitleAppearancePreferences(
              backgroundOpacity: 0.7,
              fontSize: 28.0,
            );

        final SubtitleViewConfiguration config =
            MediaKitSubtitleConfigurationMapper.toSubtitleViewConfiguration(
              preferences,
            );

        expect(config.style.fontSize, 28.0);
        expect(config.style.backgroundColor, isNotNull);
        expect(config.style.backgroundColor!.a, closeTo(0.7, 0.01));
      },
    );

    // Context: SubtitleAppearancePreferences has showBackground disabled and out-of-range fontSize.
    // Expected result: Uses a fully transparent backgroundColor and clamps fontSize into 14.0..40.0.
    test(
      'toSubtitleViewConfiguration_backgroundDisabledAndOutOfRangeFontSize_usesTransparentAndClamps',
      () {
        const SubtitleAppearancePreferences preferences =
            SubtitleAppearancePreferences(
              showBackground: false,
              backgroundOpacity: 0.85,
              fontSize: 64.0,
            );

        final SubtitleViewConfiguration config =
            MediaKitSubtitleConfigurationMapper.toSubtitleViewConfiguration(
              preferences,
            );

        expect(
          config.style.fontSize,
          SubtitleAppearancePreferences.maxFontSize,
        );
        expect(config.style.backgroundColor, const Color(0x00000000));
        expect(config.visible, isTrue);
      },
    );

    // Context: Active subtitle is a native libmpv-rendered ASS/SSA or PGS
    // track so Flutter's SubtitleView must be hidden to avoid duplicate text.
    // Expected result: Returns SubtitleViewConfiguration with visible == false.
    test(
      'toSubtitleViewConfiguration_visibleFalse_hidesFlutterSubtitleOverlay',
      () {
        const SubtitleAppearancePreferences preferences =
            SubtitleAppearancePreferences();

        final SubtitleViewConfiguration config =
            MediaKitSubtitleConfigurationMapper.toSubtitleViewConfiguration(
              preferences,
              visible: false,
            );

        expect(config.visible, isFalse);
      },
    );
  });
}
