import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_player/openfin_player.dart';

void main() {
  group('MediaKitEngineProfileTest', () {
    // Context: Fullscreen playback uses MediaKitEngineProfile.fullPlayback.
    // Expected result: Configures 24 MiB forward buffer, 6 MiB back-buffer, and 30 s demuxer readahead.
    test('fullPlayback_profileConstants_matches24MiB6MiB30sBudget', () {
      const MediaKitEngineProfile profile = MediaKitEngineProfile.fullPlayback;

      expect(profile.forwardBufferBytes, 24 * 1024 * 1024);
      expect(profile.backBufferBytes, 6 * 1024 * 1024);
      expect(profile.readaheadSeconds, 30);
    });

    // Context: Ambient detail-header trailer playback uses MediaKitEngineProfile.ambientTrailer.
    // Expected result: Configures lightweight 6 MiB forward buffer, 1 MiB back-buffer, and 10 s demuxer readahead.
    test('ambientTrailer_profileConstants_matches6MiB1MiB10sBudget', () {
      const MediaKitEngineProfile profile =
          MediaKitEngineProfile.ambientTrailer;

      expect(profile.forwardBufferBytes, 6 * 1024 * 1024);
      expect(profile.backBufferBytes, 1 * 1024 * 1024);
      expect(profile.readaheadSeconds, 10);
      expect(
        profile.forwardBufferBytes,
        lessThan(MediaKitEngineProfile.fullPlayback.forwardBufferBytes),
      );
      expect(
        profile.backBufferBytes,
        lessThan(MediaKitEngineProfile.fullPlayback.backBufferBytes),
      );
      expect(
        profile.readaheadSeconds,
        lessThan(MediaKitEngineProfile.fullPlayback.readaheadSeconds),
      );
    });
  });
}
