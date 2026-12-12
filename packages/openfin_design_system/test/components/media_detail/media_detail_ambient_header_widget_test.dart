import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('MediaDetailAmbientHeaderWidgetTest', () {
    // Context: Ambient header has video not yet ready (isVideoVisible: false).
    // Expected result: Keeps ambient video at opacity 0.0 over static backdrop, hides the Mute/Unmute toggle, and adds 0 BackdropFilter layers.
    testWidgets('build_videoHidden_rendersStaticBackdropAndHidesMuteToggle', (
      WidgetTester tester,
    ) async {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            body: MediaDetailAmbientHeaderWidget(
              ambientHeaderData: MediaDetailAmbientHeaderData(
                ambientVideoWidget: ColoredBox(
                  key: ValueKey<String>('ambient_video_surface'),
                  color: Colors.black,
                ),
                isVideoVisible: false,
                isMuted: true,
                showMuteToggle: true,
                muteTooltip: 'Mute preview',
                unmuteTooltip: 'Unmute preview',
              ),
            ),
          ),
        ),
      );

      final AnimatedOpacity animatedOpacity = tester.widget<AnimatedOpacity>(
        find.byType(AnimatedOpacity),
      );
      expect(animatedOpacity.opacity, equals(0.0));
      expect(find.byType(MediaDetailMuteToggleWidget), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
    });

    // Context: Ambient header video is visible with Mute/Unmute toggle enabled.
    // Expected result: Crossfades video to opacity 1.0, renders interactive Mute/Unmute toggle invoking onToggleMute, and uses 0 extra BackdropFilter layers over the video surface.
    testWidgets(
      'build_videoVisible_showsMuteToggleWithZeroExtraBackdropFilters',
      (WidgetTester tester) async {
        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );
        int muteToggleTaps = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: MediaDetailAmbientHeaderWidget(
                ambientHeaderData: MediaDetailAmbientHeaderData(
                  ambientVideoWidget: const ColoredBox(
                    key: ValueKey<String>('ambient_video_surface'),
                    color: Colors.black,
                  ),
                  isVideoVisible: true,
                  isMuted: true,
                  showMuteToggle: true,
                  muteTooltip: 'Mute preview',
                  unmuteTooltip: 'Unmute preview',
                  onToggleMute: () => muteToggleTaps += 1,
                ),
              ),
            ),
          ),
        );

        final AnimatedOpacity animatedOpacity = tester.widget<AnimatedOpacity>(
          find.byType(AnimatedOpacity),
        );
        expect(animatedOpacity.opacity, equals(1.0));
        expect(find.byType(MediaDetailMuteToggleWidget), findsOneWidget);
        expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
        // GPU blur budget invariant: 0 extra BackdropFilter layers over live video.
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(
          find.byKey(
            const ValueKey<String>('media_detail_ambient_mute_toggle'),
          ),
        );
        await tester.pump();
        expect(muteToggleTaps, equals(1));
      },
    );

    // Context: Ambient header renders with Reduced Transparency enabled in OpenfinThemeConfiguration.
    // Expected result: Mute/Unmute toggle paints opaque reducedTransparencyFillColor with 0 BackdropFilter layers.
    testWidgets('build_reducedTransparencyEnabled_usesOpaqueMuteToggleStyle', (
      WidgetTester tester,
    ) async {
      final ThemeData reducedTransparencyTheme =
          OpenfinThemeBuilder.buildThemeData(
            configuration: const OpenfinThemeConfiguration(
              reducedTransparency: true,
            ),
            brightness: Brightness.dark,
          );
      final OpenfinGlassThemeExtension glassExtension = reducedTransparencyTheme
          .extension<OpenfinGlassThemeExtension>()!;

      await tester.pumpWidget(
        MaterialApp(
          theme: reducedTransparencyTheme,
          home: const Scaffold(
            body: MediaDetailAmbientHeaderWidget(
              ambientHeaderData: MediaDetailAmbientHeaderData(
                ambientVideoWidget: ColoredBox(color: Colors.black),
                isVideoVisible: true,
                isMuted: false,
                showMuteToggle: true,
                muteTooltip: 'Mute preview',
                unmuteTooltip: 'Unmute preview',
              ),
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
      final DecoratedBox muteSurfaceBox = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.descendant(
            of: find.byType(MediaDetailMuteToggleWidget),
            matching: find.byType(ClipRRect),
          ),
          matching: find.byType(DecoratedBox),
        ),
      );
      final BoxDecoration decoration =
          muteSurfaceBox.decoration as BoxDecoration;
      expect(
        decoration.color,
        equals(
          glassExtension.elevatedSurface.resolveFillColor(
            isReducedTransparencyActive: true,
          ),
        ),
      );
    });

    // Context: Ambient header overlays MediaDetailPosterHeaderWidget (poster,
    // title, tagline, tags) on top of the backdrop/video in Light theme.
    // Expected result: Renders poster header inside the ambient header Stack
    // with zero extra BackdropFilter layers and white onDarkScrim title color.
    testWidgets(
      'build_withOverlayChildInLightTheme_overlaysPosterHeaderWithZeroBlur',
      (WidgetTester tester) async {
        final ThemeData lightTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.light,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: lightTheme,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: MediaDetailAmbientHeaderWidget(
                  ambientHeaderData: MediaDetailAmbientHeaderData(
                    ambientVideoWidget: ColoredBox(color: Colors.black),
                    isVideoVisible: true,
                    isMuted: true,
                    showMuteToggle: true,
                    muteTooltip: 'Mute preview',
                    unmuteTooltip: 'Unmute preview',
                  ),
                  overlayChild: MediaDetailPosterHeaderWidget(
                    title: 'Dune: Part Two',
                    tagline: 'Long live the fighters.',
                    primaryPills: <MediaDetailPillData>[
                      MediaDetailPillData(label: '2024'),
                      MediaDetailPillData(label: '2h 46m'),
                    ],
                    onDarkScrim: true,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Dune: Part Two'), findsOneWidget);
        expect(find.text('Long live the fighters.'), findsOneWidget);
        expect(find.text('2024'), findsOneWidget);
        expect(find.byType(MediaDetailMuteToggleWidget), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        final Text titleText = tester.widget<Text>(find.text('Dune: Part Two'));
        expect(titleText.style?.color, equals(const Color(0xFFF5F6FA)));
      },
    );
  });
}
