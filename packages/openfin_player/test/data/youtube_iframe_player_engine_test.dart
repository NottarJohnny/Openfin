import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_player/openfin_player.dart';

import '../support/recording_web_view_controller.dart';

void main() {
  group('YoutubeIframePlayerEngineTest', () {
    // Context: YoutubeIframePlayerEngine is configured with YoutubeEmbedScriptBuilder.tvRefererHeaderValue for apps/openfin_tv and opens a YouTube embed URL.
    // Expected result: Calls WebViewController.loadRequest with the custom TV Referer header (`https://com.openfin.openfin_tv/`).
    test('openMedia_customTvRefererHeader_sendsConfiguredReferer', () async {
      final RecordingWebViewController webViewController =
          RecordingWebViewController();
      final YoutubeIframePlayerEngine engine = YoutubeIframePlayerEngine(
        webViewController: webViewController,
        refererHeaderValue: YoutubeEmbedScriptBuilder.tvRefererHeaderValue,
      );
      addTearDown(
        () => engine.disposeEngine(const PlayerPlaybackCommandRequest()),
      );

      final ActionResult result = await engine.openMedia(
        OpenPlayerMediaRequest(
          streamUrl: 'https://www.youtube.com/embed/dQw4w9WgXcQ',
        ),
      );

      expect(result.isSuccess, isTrue);
      expect(webViewController.loadedUris, hasLength(1));
      expect(webViewController.loadedUris.single.path, '/embed/dQw4w9WgXcQ');
      expect(webViewController.loadedHeaders, hasLength(1));
      expect(
        webViewController.loadedHeaders.single['Referer'],
        YoutubeEmbedScriptBuilder.tvRefererHeaderValue,
      );
    });

    // Context: YoutubeIframePlayerEngine is instantiated with default constructor parameters (mobile shell) and opens a YouTube embed URL.
    // Expected result: Preserves the default mobile Referer header (`https://com.openfin.openfin_mobile/`).
    test('openMedia_defaultRefererHeader_preservesMobileReferer', () async {
      final RecordingWebViewController webViewController =
          RecordingWebViewController();
      final YoutubeIframePlayerEngine engine = YoutubeIframePlayerEngine(
        webViewController: webViewController,
      );
      addTearDown(
        () => engine.disposeEngine(const PlayerPlaybackCommandRequest()),
      );

      final ActionResult result = await engine.openMedia(
        OpenPlayerMediaRequest(
          streamUrl: 'https://www.youtube.com/embed/abcDEF_1234',
        ),
      );

      expect(result.isSuccess, isTrue);
      expect(webViewController.loadedHeaders, hasLength(1));
      expect(
        webViewController.loadedHeaders.single['Referer'],
        YoutubeEmbedScriptBuilder.refererHeaderValue,
      );
    });
  });
}
