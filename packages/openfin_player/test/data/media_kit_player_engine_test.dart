import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_player/openfin_player.dart';

void main() {
  group('MediaKitPlayerEngineTest', () {
    // Context: Raw libmpv error strings frequently include the failing stream
    // or subtitle URL with embedded Jellyfin api_key or Authorization headers.
    // Expected result: sanitizeDiagnosticMessage redacts api_key, token, and
    // Authorization values while keeping the surrounding diagnostic context.
    test(
      'sanitizeDiagnosticMessage_withApiKeyAndAuthHeaders_redactsSecrets',
      () {
        const String rawError =
            'Failed to open https://media.example.com/Videos/42/stream'
            '?static=true&api_key=super-secret-token-99&token=abc123 '
            '(Authorization: MediaBrowser Token="live-secret", '
            'X-Emby-Token: another-secret)';

        final String sanitized = MediaKitPlayerEngine.sanitizeDiagnosticMessage(
          rawError,
        );

        expect(sanitized, isNot(contains('super-secret-token-99')));
        expect(sanitized, isNot(contains('abc123')));
        expect(sanitized, isNot(contains('live-secret')));
        expect(sanitized, isNot(contains('another-secret')));
        expect(sanitized, contains('api_key=[REDACTED]'));
        expect(sanitized, contains('token=[REDACTED]'));
        expect(sanitized, contains('Authorization: [REDACTED]'));
        expect(sanitized, contains('X-Emby-Token: [REDACTED]'));
      },
    );

    // Context: PlayerEngineState transitions between text (SRT) and native
    // styled/bitmap (ASS/PGS) subtitles and resets video dimensions on open.
    // Expected result: copyWith accurately updates isActiveSubtitleText and
    // clears stale videoWidth/videoHeight when clearVideoDimensions is true.
    test(
      'playerEngineState_subtitleModeAndDimensionReset_updatesImmutableFields',
      () {
        final PlayerEngineState initial = PlayerEngineState.initial.copyWith(
          videoWidth: 1920,
          videoHeight: 1080,
          isActiveSubtitleText: false,
        );

        expect(initial.videoWidth, 1920);
        expect(initial.videoHeight, 1080);
        expect(initial.isActiveSubtitleText, isFalse);

        final PlayerEngineState reset = initial.copyWith(
          clearVideoDimensions: true,
          isActiveSubtitleText: true,
        );

        expect(reset.videoWidth, isNull);
        expect(reset.videoHeight, isNull);
        expect(reset.isActiveSubtitleText, isTrue);
      },
    );

    // Context: PlayerEngineState tracks whether the video decoder has rendered
    // the first frame of the currently opened media item.
    // Expected result: hasRenderedFirstFrame defaults to false, updates via
    // copyWith, and participates in value equality and hashCode.
    test(
      'playerEngineState_hasRenderedFirstFrame_defaultsFalseUpdatesCopyWithAndEquality',
      () {
        final PlayerEngineState initial = PlayerEngineState.initial;
        expect(initial.hasRenderedFirstFrame, isFalse);

        final PlayerEngineState rendered = initial.copyWith(
          hasRenderedFirstFrame: true,
        );
        expect(rendered.hasRenderedFirstFrame, isTrue);
        expect(rendered, isNot(equals(initial)));

        final PlayerEngineState renderedDuplicate = initial.copyWith(
          hasRenderedFirstFrame: true,
        );
        expect(rendered, equals(renderedDuplicate));
        expect(rendered.hashCode, equals(renderedDuplicate.hashCode));

        final PlayerEngineState reset = rendered.copyWith(
          hasRenderedFirstFrame: false,
        );
        expect(reset.hasRenderedFirstFrame, isFalse);
        expect(reset, equals(initial));
      },
    );

    // Context: libmpv emits a diagnostic error containing a 256-bit loopback capability token path segment and api_key query parameter.
    // Expected result: sanitizeDiagnosticMessage scrubs /t/<64-hex>/ to /t/<redacted-bridge-token>/ alongside api_key=[REDACTED].
    test('sanitizeDiagnosticMessage_loopbackBridgeToken_redactsTokenSegment', () {
      const String liveBridgeToken =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      const String rawDiagnostic =
          'tcp: Connection refused for http://127.0.0.1:54321/t/$liveBridgeToken/jellyfin/Videos/99/stream?api_key=jf-secret';

      final String sanitized = MediaKitPlayerEngine.sanitizeDiagnosticMessage(
        rawDiagnostic,
      );

      expect(sanitized, isNot(contains(liveBridgeToken)));
      expect(sanitized, isNot(contains('jf-secret')));
      expect(
        sanitized,
        contains(
          'http://127.0.0.1:54321/t/<redacted-bridge-token>/jellyfin/Videos/99/stream',
        ),
      );
      expect(sanitized, contains('api_key=[REDACTED]'));
    });
  });
}
