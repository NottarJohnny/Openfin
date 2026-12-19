import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_player/openfin_player.dart';

void main() {
  group('YoutubeEmbedScriptBuilder.extractVideoIdFromEmbedUrl', () {
    test('extracts valid YouTube video ID from standard embed URL', () {
      expect(
        YoutubeEmbedScriptBuilder.extractVideoIdFromEmbedUrl(
          'https://www.youtube.com/embed/dQw4w9WgXcQ',
        ),
        'dQw4w9WgXcQ',
      );
    });

    test('extracts valid YouTube video ID from nocookie embed URL', () {
      expect(
        YoutubeEmbedScriptBuilder.extractVideoIdFromEmbedUrl(
          'https://www.youtube-nocookie.com/embed/abcDEF_1234?autoplay=1',
        ),
        'abcDEF_1234',
      );
    });

    test('returns null for non-HTTPS, non-YouTube, or non-embed URLs', () {
      expect(
        YoutubeEmbedScriptBuilder.extractVideoIdFromEmbedUrl(
          'http://www.youtube.com/embed/dQw4w9WgXcQ',
        ),
        isNull,
      );
      expect(
        YoutubeEmbedScriptBuilder.extractVideoIdFromEmbedUrl(
          'https://jellyfin.example.com/Videos/123/stream?Static=true',
        ),
        isNull,
      );
      expect(
        YoutubeEmbedScriptBuilder.extractVideoIdFromEmbedUrl(
          'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        ),
        isNull,
      );
      expect(
        YoutubeEmbedScriptBuilder.extractVideoIdFromEmbedUrl(
          'https://www.youtube.com/embed/bad!id',
        ),
        isNull,
      );
    });
  });

  group('YoutubeEmbedScriptBuilder.buildEmbedUri', () {
    test('builds direct youtube.com/embed URI with ambient loop params', () {
      final Uri uri = YoutubeEmbedScriptBuilder.buildEmbedUri(
        videoId: 'dQw4w9WgXcQ',
        autoPlay: true,
        initialMuted: true,
        loop: true,
      );

      expect(uri.scheme, 'https');
      expect(uri.host, 'www.youtube.com');
      expect(uri.path, '/embed/dQw4w9WgXcQ');
      expect(uri.queryParameters['autoplay'], '1');
      expect(uri.queryParameters['mute'], '1');
      expect(uri.queryParameters['controls'], '0');
      expect(uri.queryParameters['playsinline'], '1');
      expect(uri.queryParameters['loop'], '1');
      expect(uri.queryParameters['playlist'], 'dQw4w9WgXcQ');
    });

    test('omits playlist param when loop is false', () {
      final Uri uri = YoutubeEmbedScriptBuilder.buildEmbedUri(
        videoId: 'dQw4w9WgXcQ',
        autoPlay: true,
        initialMuted: false,
        loop: false,
      );

      expect(uri.queryParameters['mute'], '0');
      expect(uri.queryParameters['loop'], '0');
      expect(uri.queryParameters.containsKey('playlist'), isFalse);
    });

    test('throws ArgumentError on invalid video ID', () {
      expect(
        () => YoutubeEmbedScriptBuilder.buildEmbedUri(
          videoId: 'bad/id',
          autoPlay: true,
          initialMuted: true,
          loop: false,
        ),
        throwsArgumentError,
      );
    });
  });

  group('YoutubeEmbedScriptBuilder.buildInjectionScript', () {
    test(
      'isolates raw video element with cover object-fit for ambient mode',
      () {
        final String script = YoutubeEmbedScriptBuilder.buildInjectionScript(
          coverMode: true,
          loop: true,
          autoPlay: true,
          initialMuted: true,
        );

        expect(script, contains('data-openfin-keep="1"'));
        expect(script, contains('body *:not([data-openfin-keep="1"])'));
        expect(script, contains('display: none !important'));
        expect(script, contains('object-fit: cover !important'));
        expect(script, contains('window.openfinSetVolume'));
        expect(script, contains('.ytp-error'));
        expect(script, contains(YoutubeEmbedScriptBuilder.bridgeChannelName));
      },
    );

    test('uses contain object-fit for fullscreen trailer mode', () {
      final String script = YoutubeEmbedScriptBuilder.buildInjectionScript(
        coverMode: false,
        loop: false,
        autoPlay: true,
        initialMuted: false,
      );

      expect(script, contains('object-fit: contain !important'));
      expect(script, contains('var openfinLoop = false;'));
      expect(script, contains('var openfinInitialMuted = false;'));
    });

    // Context: buildInjectionScript is called with emitProgressEvents: false (ambient trailer) vs emitProgressEvents: true (fullscreen trailer).
    // Expected result: Both include observer.disconnect() cleanup, while emitProgressEvents: false omits the 4 Hz timeupdate listener and emitProgressEvents: true includes it.
    test(
      'buildInjectionScript_observerCleanupAndAmbientProgressSuppression_emitsExpectedScript',
      () {
        final String ambientScript =
            YoutubeEmbedScriptBuilder.buildInjectionScript(
              coverMode: true,
              loop: true,
              autoPlay: true,
              initialMuted: true,
              emitProgressEvents: false,
            );
        final String fullscreenScript =
            YoutubeEmbedScriptBuilder.buildInjectionScript(
              coverMode: false,
              loop: false,
              autoPlay: true,
              initialMuted: false,
            );

        expect(ambientScript, contains('observer.disconnect()'));
        expect(ambientScript, isNot(contains("addEventListener('timeupdate'")));
        expect(fullscreenScript, contains('observer.disconnect()'));
        expect(fullscreenScript, contains("addEventListener('timeupdate'"));
      },
    );
  });
}
