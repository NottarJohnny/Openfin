import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_player/src/presentation/media_kit_video_fit_mapper.dart';

void main() {
  group('MediaKitVideoFitMapperTest', () {
    // Context: Each PlayerVideoFitMode enum value is converted to Flutter's BoxFit.
    // Expected result: contain maps to BoxFit.contain, cover to BoxFit.cover, and stretch to BoxFit.fill.
    test('toBoxFit_allFitModes_mapsToCorrespondingBoxFit', () {
      expect(
        MediaKitVideoFitMapper.toBoxFit(PlayerVideoFitMode.contain),
        BoxFit.contain,
      );
      expect(
        MediaKitVideoFitMapper.toBoxFit(PlayerVideoFitMode.cover),
        BoxFit.cover,
      );
      expect(
        MediaKitVideoFitMapper.toBoxFit(PlayerVideoFitMode.stretch),
        BoxFit.fill,
      );
    });
  });
}
