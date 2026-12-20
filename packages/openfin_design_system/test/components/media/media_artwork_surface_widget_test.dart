import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('MediaArtworkSurfaceWidgetTest', () {
    // Context: MediaArtworkSurfaceWidget renders a remote image inside a 150dp card at 2.0 devicePixelRatio.
    // Expected result: Wraps the NetworkImage in ResizeImage with bucketed cacheWidth 320 and enables gaplessPlayback == true.
    testWidgets(
      'build_remoteImageUrl_appliesBucketedCacheWidthAndGaplessPlayback',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: OpenfinThemeBuilder.buildThemeData(
              configuration: const OpenfinThemeConfiguration(),
              brightness: Brightness.dark,
            ),
            home: const MediaQuery(
              data: MediaQueryData(size: Size(400, 800), devicePixelRatio: 2.0),
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 150,
                    height: 225,
                    child: MediaArtworkSurfaceWidget(
                      imageUrl: 'https://cdn.example.com/posters/dune.jpg',
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        final Image renderedImage = tester.widget<Image>(find.byType(Image));
        expect(renderedImage.gaplessPlayback, isTrue);
        expect(renderedImage.image, isA<ResizeImage>());
        final ResizeImage resizedProvider = renderedImage.image as ResizeImage;
        expect(resizedProvider.width, 320);
        expect(resizedProvider.imageProvider, isA<NetworkImage>());
      },
    );

    // Context: MediaArtworkSurfaceWidget is rendered without an imageUrl.
    // Expected result: Renders the zero-blur themed fallback icon surface without mounting Image.network.
    testWidgets('build_missingImageUrl_rendersZeroBlurFallbackIcon', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: OpenfinThemeBuilder.buildThemeData(
            configuration: const OpenfinThemeConfiguration(),
            brightness: Brightness.dark,
          ),
          home: const Scaffold(
            body: SizedBox(
              width: 150,
              height: 225,
              child: MediaArtworkSurfaceWidget(fallbackIcon: Icons.tv_outlined),
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(find.byIcon(Icons.tv_outlined), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
    });
  });
}
