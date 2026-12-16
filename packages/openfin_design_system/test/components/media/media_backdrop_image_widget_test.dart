import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Minimal valid 1x1 transparent PNG payload for deterministic in-memory
/// image decoding without live HTTP calls.
final Uint8List _valid1x1PngBytes = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR chunk
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, // 1x1
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, // IDAT chunk
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, // IEND chunk
  0x42, 0x60, 0x82,
]);

/// Deterministic [ImageProvider] that always fails with an async load error
/// to simulate HTTP 404 or unreachable artwork in widget tests.
final class _FailingTestImageProvider
    extends ImageProvider<_FailingTestImageProvider> {
  const _FailingTestImageProvider(this.url);

  final String url;

  @override
  Future<_FailingTestImageProvider> obtainKey(
    ImageConfiguration configuration,
  ) {
    return SynchronousFuture<_FailingTestImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _FailingTestImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(
      Future<ImageInfo>.error(StateError('Simulated 404 for $url')),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is _FailingTestImageProvider && other.url == url;
  }

  @override
  int get hashCode => url.hashCode;
}

void main() {
  group('MediaBackdropImageWidgetTest', () {
    // Context: Primary backdrop URL fails while the second candidate succeeds,
    // and in a separate tree all candidates fail.
    // Expected result: Advances silently to the second candidate without a
    // broken-image icon; when all candidates fail, renders a clean opaque
    // Colors.black ColoredBox with zero broken-image icons.
    testWidgets(
      'build_fallbackChain_advancesSilentlyAndFallsBackToBlackCanvas',
      (WidgetTester tester) async {
        final List<String> requestedUrls = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MediaBackdropImageWidget(
                imageUrls: const <String>[
                  'https://media.example.com/fail-primary',
                  'https://media.example.com/ok-thumb',
                ],
                imageProviderBuilder: (String url) {
                  requestedUrls.add(url);
                  if (url.contains('fail-')) {
                    return _FailingTestImageProvider(url);
                  }
                  return MemoryImage(_valid1x1PngBytes);
                },
              ),
            ),
          ),
        );

        // Allow primary errorBuilder + post-frame fallback advance to settle.
        await tester.pump();
        await tester.pump();

        expect(requestedUrls, <String>[
          'https://media.example.com/fail-primary',
          'https://media.example.com/ok-thumb',
        ]);
        expect(find.byType(Image), findsOneWidget);
        expect(find.byType(Icon), findsNothing);
        expect(find.byType(BackdropFilter), findsNothing);

        // Now verify full exhaustion when every candidate fails.
        final List<String> failingRequests = <String>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MediaBackdropImageWidget(
                imageUrls: const <String>[
                  'https://media.example.com/fail-1',
                  'https://media.example.com/fail-2',
                ],
                imageProviderBuilder: (String url) {
                  failingRequests.add(url);
                  return _FailingTestImageProvider(url);
                },
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump();
        await tester.pump();

        expect(failingRequests, <String>[
          'https://media.example.com/fail-1',
          'https://media.example.com/fail-2',
        ]);
        expect(find.byType(Image), findsNothing);
        expect(find.byType(Icon), findsNothing);

        final ColoredBox fallbackBox = tester.widget<ColoredBox>(
          find.descendant(
            of: find.byType(MediaBackdropImageWidget),
            matching: find.byType(ColoredBox),
          ),
        );
        expect(fallbackBox.color, Colors.black);
      },
    );

    // Context: MediaBackdropImageWidget receives an empty URL list.
    // Expected result: Renders a clean opaque Colors.black canvas without
    // mounting an Image widget or displaying any broken-image icon.
    testWidgets('build_emptyUrlList_rendersCleanDarkCanvas', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MediaBackdropImageWidget(imageUrls: <String>[])),
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(find.byType(Icon), findsNothing);
      final ColoredBox fallbackBox = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byType(MediaBackdropImageWidget),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(fallbackBox.color, Colors.black);
    });

    // Context: MediaBackdropImageWidget exhausts a failing URL list and then
    // receives a new URL list via didUpdateWidget (e.g., episode transition).
    // Expected result: Resets the candidate index back to 0 for the new list
    // and configures Image with gaplessPlayback=true and BoxFit.cover.
    testWidgets(
      'didUpdateWidget_newUrlList_resetsCandidateIndexAndUsesGaplessPlayback',
      (WidgetTester tester) async {
        final List<String> requestedUrls = <String>[];

        Widget buildHost(List<String> urls) {
          return MaterialApp(
            home: Scaffold(
              body: MediaBackdropImageWidget(
                imageUrls: urls,
                imageProviderBuilder: (String url) {
                  requestedUrls.add(url);
                  if (url.contains('fail')) {
                    return _FailingTestImageProvider(url);
                  }
                  return MemoryImage(_valid1x1PngBytes);
                },
              ),
            ),
          );
        }

        await tester.pumpWidget(
          buildHost(const <String>['https://media.example.com/fail-ep1']),
        );
        await tester.pump();
        await tester.pump();
        expect(find.byType(Image), findsNothing);

        await tester.pumpWidget(
          buildHost(const <String>['https://media.example.com/ok-ep2']),
        );
        await tester.pump();

        expect(requestedUrls, <String>[
          'https://media.example.com/fail-ep1',
          'https://media.example.com/ok-ep2',
        ]);

        final Image renderedImage = tester.widget<Image>(find.byType(Image));
        expect(renderedImage.gaplessPlayback, isTrue);
        expect(renderedImage.fit, BoxFit.cover);
      },
    );
  });
}
