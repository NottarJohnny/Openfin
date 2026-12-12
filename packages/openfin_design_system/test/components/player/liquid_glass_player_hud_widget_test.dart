import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('LiquidGlassPlayerHudWidgetTest', () {
    PlayerHudContract buildContract({
      bool isHudVisible = true,
      bool isPlaying = true,
      bool isBuffering = false,
      bool isControlsLocked = false,
      bool isUnlockHintVisible = false,
      bool isPipSupported = true,
      PlayerHudPopoverType? activePopover,
      VoidCallback? onBack,
      VoidCallback? onTogglePlayPause,
      VoidCallback? onToggleLock,
      VoidCallback? onTapLockedScreen,
      VoidCallback? onEnterPip,
      bool showEpisodeNavigation = false,
      VoidCallback? onPreviousEpisode,
      VoidCallback? onNextEpisode,
    }) {
      return PlayerHudContract(
        title: 'S02E05 — The Journey',
        isHudVisible: isHudVisible,
        isPlaying: isPlaying,
        isBuffering: isBuffering,
        isControlsLocked: isControlsLocked,
        isUnlockHintVisible: isUnlockHintVisible,
        isPipSupported: isPipSupported,
        progressFraction: 0.35,
        bufferedFraction: 0.6,
        elapsedLabel: '12:34',
        remainingLabel: '-24:10',
        backTooltip: 'Back',
        playTooltip: 'Play',
        pauseTooltip: 'Pause',
        rewindTooltip: 'Rewind 10s',
        forwardTooltip: 'Forward 10s',
        lockTooltip: 'Lock controls',
        unlockTooltip: 'Unlock controls',
        pipTooltip: 'Picture-in-Picture',
        qualityTooltip: 'Quality',
        audioTooltip: 'Audio',
        subtitlesTooltip: 'Subtitles',
        moreTooltip: 'More',
        controlsLockedMessage: 'Controls locked',
        onBack: onBack ?? () {},
        onTogglePlayPause: onTogglePlayPause ?? () {},
        onRewind10: () {},
        onForward10: () {},
        onToggleLock: onToggleLock ?? () {},
        onTapLockedScreen: onTapLockedScreen ?? () {},
        onEnterPip: onEnterPip ?? () {},
        onScrubStart: () {},
        onScrubUpdate: (_) {},
        onScrubEnd: (_) {},
        onSelectPopover: (_) {},
        onDismissPopover: () {},
        activePopover: activePopover,
        activePopoverTitle: activePopover != null ? 'Audio' : null,
        activePopoverOptions: activePopover != null
            ? <PlayerHudPopoverOptionData>[
                PlayerHudPopoverOptionData(
                  id: 'eng',
                  label: 'English 5.1',
                  isSelected: true,
                  onSelected: () {},
                ),
              ]
            : const <PlayerHudPopoverOptionData>[],
        showEpisodeNavigation: showEpisodeNavigation,
        previousEpisodeTooltip: 'Previous episode',
        nextEpisodeTooltip: 'Next episode',
        onPreviousEpisode: onPreviousEpisode,
        onNextEpisode: onNextEpisode,
      );
    }

    Widget wrapWithTheme(Widget child, {bool reducedTransparency = false}) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: OpenfinThemeConfiguration(
          reducedTransparency: reducedTransparency,
        ),
        brightness: Brightness.dark,
      );
      return MaterialApp(
        theme: darkTheme,
        home: Scaffold(body: SizedBox(width: 840, height: 390, child: child)),
      );
    }

    // Context: HUD is auto-hidden (isHudVisible == false) with no transient overlays.
    // Expected result: Mounts zero BackdropFilter layers and hides top/center/bottom controls.
    testWidgets('build_hudHidden_mountsZeroBackdropFilters', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          LiquidGlassPlayerHudWidget(
            contract: buildContract(isHudVisible: false),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('S02E05 — The Journey'), findsNothing);
      expect(find.text('12:34'), findsNothing);
    });

    // Context: HUD is visible with PiP supported and then with PiP unsupported.
    // Expected result: Renders Top Bar title, timestamps, and shows/hides the PiP button according to isPipSupported.
    testWidgets('build_hudVisible_rendersLayoutAndRespectsPipSupport', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(LiquidGlassPlayerHudWidget(contract: buildContract())),
      );

      expect(find.text('S02E05 — The Journey'), findsOneWidget);
      expect(find.text('12:34'), findsOneWidget);
      expect(find.text('-24:10'), findsOneWidget);
      expect(find.byTooltip('Picture-in-Picture'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);

      await tester.pumpWidget(
        wrapWithTheme(
          LiquidGlassPlayerHudWidget(
            contract: buildContract(isPipSupported: false),
          ),
        ),
      );

      expect(find.byTooltip('Picture-in-Picture'), findsNothing);
    });

    // Context: Control Lock is active with unlock hint visible.
    // Expected result: Hides standard HUD bars, shows locked message + unlock button, and invokes onToggleLock when tapped.
    testWidgets('build_controlsLocked_rendersUnlockOverlayAndInvokesCallback', (
      WidgetTester tester,
    ) async {
      bool unlockCalled = false;
      await tester.pumpWidget(
        wrapWithTheme(
          LiquidGlassPlayerHudWidget(
            contract: buildContract(
              isControlsLocked: true,
              isUnlockHintVisible: true,
              onToggleLock: () => unlockCalled = true,
            ),
          ),
        ),
      );

      expect(find.text('S02E05 — The Journey'), findsNothing);
      expect(find.text('Controls locked'), findsOneWidget);
      await tester.tap(find.byTooltip('Unlock controls'));
      await tester.pump();
      expect(unlockCalled, isTrue);
    });

    // Context: Reduced Transparency mode is enabled while HUD and an anchored popover are visible.
    // Expected result: Renders the popover cleanly with zero BackdropFilter blur layers.
    testWidgets(
      'build_reducedTransparencyModeWithPopover_mountsZeroBackdropFilters',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapWithTheme(
            LiquidGlassPlayerHudWidget(
              contract: buildContract(
                activePopover: PlayerHudPopoverType.audio,
              ),
            ),
            reducedTransparency: true,
          ),
        );

        expect(find.text('English 5.1'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    // Context: Playing a movie (showEpisodeNavigation == false).
    // Expected result: Previous Episode and Next Episode controls are completely omitted from the bottom bar.
    testWidgets('build_movieContract_omitsPreviousAndNextEpisodeButtons', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(LiquidGlassPlayerHudWidget(contract: buildContract())),
      );

      expect(
        find.byKey(const ValueKey<String>('player_previous_episode_button')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('player_next_episode_button')),
        findsNothing,
      );
    });

    // Context: Playing a TV series episode with Previous disabled (S01E01 boundary) and Next enabled, then both enabled.
    // Expected result: Renders both buttons, keeps disabled button non-interactive, and invokes enabled callbacks on tap.
    testWidgets(
      'build_seriesEpisodeNavigation_rendersEnabledAndDisabledBoundaries',
      (WidgetTester tester) async {
        int previousTapCount = 0;
        int nextTapCount = 0;

        await tester.pumpWidget(
          wrapWithTheme(
            LiquidGlassPlayerHudWidget(
              contract: buildContract(
                showEpisodeNavigation: true,
                onNextEpisode: () => nextTapCount += 1,
              ),
            ),
          ),
        );

        final Finder previousFinder = find.byKey(
          const ValueKey<String>('player_previous_episode_button'),
        );
        final Finder nextFinder = find.byKey(
          const ValueKey<String>('player_next_episode_button'),
        );

        expect(previousFinder, findsOneWidget);
        expect(nextFinder, findsOneWidget);

        final PlayerRoundIconButtonWidget disabledPrevButton = tester.widget(
          previousFinder,
        );
        expect(disabledPrevButton.onPressed, isNull);

        await tester.tap(nextFinder);
        await tester.pump();
        expect(nextTapCount, 1);

        await tester.pumpWidget(
          wrapWithTheme(
            LiquidGlassPlayerHudWidget(
              contract: buildContract(
                showEpisodeNavigation: true,
                onPreviousEpisode: () => previousTapCount += 1,
                onNextEpisode: () => nextTapCount += 1,
              ),
            ),
          ),
        );

        await tester.tap(previousFinder);
        await tester.pump();
        expect(previousTapCount, 1);
      },
    );

    // Context: Control Lock is active while watching a TV series episode.
    // Expected result: Hides Previous Episode and Next Episode controls along with the rest of the HUD.
    testWidgets(
      'build_controlsLockedOnSeries_hidesPreviousAndNextEpisodeButtons',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapWithTheme(
            LiquidGlassPlayerHudWidget(
              contract: buildContract(
                isControlsLocked: true,
                isUnlockHintVisible: true,
                showEpisodeNavigation: true,
                onPreviousEpisode: () {},
                onNextEpisode: () {},
              ),
            ),
          ),
        );

        expect(
          find.byKey(const ValueKey<String>('player_previous_episode_button')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('player_next_episode_button')),
          findsNothing,
        );
      },
    );
  });
}
