import 'package:flutter/foundation.dart';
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
      String? activePopoverTitle,
      List<PlayerHudPopoverOptionData>? activePopoverOptions,
      String? transientNoticeMessage,
      String? transientNoticeDismissTooltip,
      VoidCallback? onDismissTransientNotice,
      VoidCallback? onBack,
      VoidCallback? onTogglePlayPause,
      VoidCallback? onToggleLock,
      VoidCallback? onTapLockedScreen,
      VoidCallback? onEnterPip,
      bool showEpisodeNavigation = false,
      VoidCallback? onPreviousEpisode,
      VoidCallback? onNextEpisode,
      PlayerHudCastData? castData,
      ValueListenable<PlayerTimelineProgressData>? timelineProgressListenable,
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
        activePopoverTitle:
            activePopoverTitle ?? (activePopover != null ? 'Audio' : null),
        activePopoverOptions:
            activePopoverOptions ??
            (activePopover != null
                ? <PlayerHudPopoverOptionData>[
                    PlayerHudPopoverOptionData(
                      id: 'eng',
                      label: 'English 5.1',
                      isSelected: true,
                      onSelected: () {},
                    ),
                  ]
                : const <PlayerHudPopoverOptionData>[]),
        showEpisodeNavigation: showEpisodeNavigation,
        previousEpisodeTooltip: 'Previous episode',
        nextEpisodeTooltip: 'Next episode',
        onPreviousEpisode: onPreviousEpisode,
        onNextEpisode: onNextEpisode,
        transientNoticeMessage: transientNoticeMessage,
        transientNoticeDismissTooltip: transientNoticeDismissTooltip,
        onDismissTransientNotice: onDismissTransientNotice,
        castData: castData,
        timelineProgressListenable: timelineProgressListenable,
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

    // Context: Quality popover is open with a long quality ladder followed by a Version section with multiple physical media sources.
    // Expected result: Renders the Quality section initially and scrolls cleanly to reveal the Version section and its options without overflow.
    testWidgets(
      'build_qualityPopoverWithVersionSection_rendersBothSectionsAndScrolls',
      (WidgetTester tester) async {
        String? selectedOptionId;
        final List<PlayerHudPopoverOptionData> options =
            <PlayerHudPopoverOptionData>[
              PlayerHudPopoverOptionData(
                id: 'quality_auto',
                sectionHeader: 'Quality',
                label: 'Auto (Original)',
                subtitle: 'Direct Play',
                isSelected: true,
                onSelected: () => selectedOptionId = 'quality_auto',
              ),
              PlayerHudPopoverOptionData(
                id: 'quality_2160p_80m',
                label: '4K · 80 Mbps',
                isSelected: false,
                onSelected: () => selectedOptionId = 'quality_2160p_80m',
              ),
              PlayerHudPopoverOptionData(
                id: 'quality_1080p_20m',
                label: '1080p · 20 Mbps',
                isSelected: false,
                onSelected: () => selectedOptionId = 'quality_1080p_20m',
              ),
              PlayerHudPopoverOptionData(
                id: 'quality_1080p_10m',
                label: '1080p · 10 Mbps',
                isSelected: false,
                onSelected: () => selectedOptionId = 'quality_1080p_10m',
              ),
              PlayerHudPopoverOptionData(
                id: 'quality_720p_4m',
                label: '720p · 4 Mbps',
                isSelected: false,
                onSelected: () => selectedOptionId = 'quality_720p_4m',
              ),
              PlayerHudPopoverOptionData(
                id: 'quality_480p_3m',
                label: '480p · 3 Mbps',
                isSelected: false,
                onSelected: () => selectedOptionId = 'quality_480p_3m',
              ),
              PlayerHudPopoverOptionData(
                id: 'version_src_4k',
                sectionHeader: 'Version',
                label: '4K Remux',
                subtitle: '4K · HDR10 · HEVC · MKV',
                isSelected: true,
                onSelected: () => selectedOptionId = 'version_src_4k',
              ),
              PlayerHudPopoverOptionData(
                id: 'version_src_1080p',
                label: '1080p Web-DL',
                subtitle: '1080p · H.264 · MP4',
                isSelected: false,
                onSelected: () => selectedOptionId = 'version_src_1080p',
              ),
            ];

        await tester.pumpWidget(
          wrapWithTheme(
            LiquidGlassPlayerHudWidget(
              contract: buildContract(
                activePopover: PlayerHudPopoverType.quality,
                activePopoverTitle: 'Quality & Version',
                activePopoverOptions: options,
              ),
            ),
          ),
        );

        expect(find.text('Quality & Version'), findsOneWidget);
        expect(find.text('Quality'), findsOneWidget);
        expect(find.text('Auto (Original)'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('1080p Web-DL'),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(find.text('Version'), findsOneWidget);
        expect(find.text('1080p Web-DL'), findsOneWidget);

        await tester.tap(find.text('1080p Web-DL'));
        await tester.pump();
        expect(selectedOptionId, 'version_src_1080p');
      },
    );

    // Context: A transient rollback notice is active while the standard HUD is hidden.
    // Expected result: Renders PlayerTransientNoticeWidget with the notice message and invokes onDismissTransientNotice when the dismiss button is tapped.
    testWidgets('build_transientNoticePresent_rendersNoticeAndInvokesDismiss', (
      WidgetTester tester,
    ) async {
      bool dismissed = false;
      await tester.pumpWidget(
        wrapWithTheme(
          LiquidGlassPlayerHudWidget(
            contract: buildContract(
              isHudVisible: false,
              transientNoticeMessage:
                  'Could not switch quality. Kept previous stream.',
              transientNoticeDismissTooltip: 'Dismiss notice',
              onDismissTransientNotice: () => dismissed = true,
            ),
          ),
        ),
      );

      expect(
        find.text('Could not switch quality. Kept previous stream.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Dismiss notice'));
      await tester.pump();
      expect(dismissed, isTrue);
    });

    // Context: HUD is auto-hidden (isHudVisible == false) while playback is actively buffering (isBuffering == true).
    // Expected result: Renders a centered PlayerBufferingIndicatorWidget with zero BackdropFilter layers and keeps HUD bars hidden.
    testWidgets(
      'build_hudHiddenWhileBuffering_rendersCenteredBufferingIndicatorWithZeroBlur',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapWithTheme(
            LiquidGlassPlayerHudWidget(
              contract: buildContract(isHudVisible: false, isBuffering: true),
            ),
          ),
        );

        expect(find.byType(PlayerBufferingIndicatorWidget), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('S02E05 — The Journey'), findsNothing);
      },
    );

    // Context: Controls are locked (isControlsLocked == true, unlock hint hidden) while playback is actively buffering.
    // Expected result: Renders a centered PlayerBufferingIndicatorWidget with zero BackdropFilter layers while keeping controls locked.
    testWidgets(
      'build_controlsLockedWhileBuffering_rendersCenteredBufferingIndicatorWithZeroBlur',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapWithTheme(
            LiquidGlassPlayerHudWidget(
              contract: buildContract(
                isControlsLocked: true,
                isBuffering: true,
              ),
            ),
          ),
        );

        expect(find.byType(PlayerBufferingIndicatorWidget), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('S02E05 — The Journey'), findsNothing);
      },
    );

    // Context: HUD is visible with Cast enabled and idle (not yet connected).
    // Expected result: Renders the Cast icon button at the far top-right (to the right of Lock) and invokes its callback on tap.
    testWidgets('build_castEnabledIdle_rendersFarTopRightCastButton', (
      WidgetTester tester,
    ) async {
      bool castTapped = false;
      await tester.pumpWidget(
        wrapWithTheme(
          LiquidGlassPlayerHudWidget(
            contract: buildContract(
              castData: PlayerHudCastData(
                isCastEnabled: true,
                isCasting: false,
                isConnecting: false,
                tooltip: 'Cast to device',
                onPressed: () => castTapped = true,
              ),
            ),
          ),
        ),
      );

      final Finder castButtonFinder = find.byTooltip('Cast to device');
      final Finder lockButtonFinder = find.byTooltip('Lock controls');
      expect(castButtonFinder, findsOneWidget);
      expect(find.byIcon(Icons.cast_rounded), findsOneWidget);
      expect(
        tester.getCenter(castButtonFinder).dx,
        greaterThan(tester.getCenter(lockButtonFinder).dx),
      );

      await tester.tap(castButtonFinder);
      await tester.pump();
      expect(castTapped, isTrue);
    });

    // Context: HUD is visible while actively casting to a connected receiver with isPipSupported == true on the contract.
    // Expected result: Hides the PiP button and renders the active cast_connected icon button highlighted.
    testWidgets(
      'build_castingActive_hidesPipAndHighlightsCastConnectedButton',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapWithTheme(
            LiquidGlassPlayerHudWidget(
              contract: buildContract(
                castData: PlayerHudCastData(
                  isCastEnabled: true,
                  isCasting: true,
                  isConnecting: false,
                  connectedDeviceName: 'Living Room TV',
                  tooltip: 'Casting to Living Room TV',
                  onPressed: () {},
                ),
              ),
            ),
          ),
        );

        expect(find.byTooltip('Picture-in-Picture'), findsNothing);
        expect(find.byTooltip('Casting to Living Room TV'), findsOneWidget);
        expect(find.byIcon(Icons.cast_connected_rounded), findsOneWidget);
        final PlayerRoundIconButtonWidget castButton = tester.widget(
          find.ancestor(
            of: find.byIcon(Icons.cast_connected_rounded),
            matching: find.byType(PlayerRoundIconButtonWidget),
          ),
        );
        expect(castButton.isActive, isTrue);
      },
    );

    // Context: HUD is visible both without and with an anchored popover open in standard translucent Glass mode.
    // Expected result: Strictly obeys Openfin's GPU blur budget (<= 1 BackdropFilter for HUD alone, <= 2 with popover open).
    testWidgets(
      'build_hudVisibleAndPopoverOpen_enforcesMaxTwoBackdropFilters',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapWithTheme(LiquidGlassPlayerHudWidget(contract: buildContract())),
        );

        final int hudOnlyBlurCount = tester
            .widgetList<BackdropFilter>(find.byType(BackdropFilter))
            .length;
        expect(hudOnlyBlurCount, lessThanOrEqualTo(1));

        await tester.pumpWidget(
          wrapWithTheme(
            LiquidGlassPlayerHudWidget(
              contract: buildContract(
                activePopover: PlayerHudPopoverType.audio,
              ),
            ),
          ),
        );

        final int hudWithPopoverBlurCount = tester
            .widgetList<BackdropFilter>(find.byType(BackdropFilter))
            .length;
        expect(hudWithPopoverBlurCount, lessThanOrEqualTo(2));
      },
    );

    // Context: A ValueNotifier<PlayerTimelineProgressData> is passed via contract.timelineProgressListenable and updated repeatedly.
    // Expected result: Updates elapsed/remaining labels in the scrubber without rebuilding the parent widget hosting LiquidGlassPlayerHudWidget.
    testWidgets(
      'build_timelineProgressListenableUpdates_updatesScrubberWithoutRebuildingParentHud',
      (WidgetTester tester) async {
        final ValueNotifier<PlayerTimelineProgressData> timelineNotifier =
            ValueNotifier<PlayerTimelineProgressData>(
              const PlayerTimelineProgressData(
                progressFraction: 0.2,
                bufferedFraction: 0.5,
                elapsedLabel: '05:00',
                remainingLabel: '-20:00',
              ),
            );
        addTearDown(timelineNotifier.dispose);

        int parentBuildCount = 0;
        await tester.pumpWidget(
          wrapWithTheme(
            Builder(
              builder: (BuildContext context) {
                parentBuildCount += 1;
                return LiquidGlassPlayerHudWidget(
                  contract: buildContract(
                    timelineProgressListenable: timelineNotifier,
                  ),
                );
              },
            ),
          ),
        );

        expect(parentBuildCount, 1);
        expect(find.text('05:00'), findsOneWidget);
        expect(find.text('-20:00'), findsOneWidget);

        timelineNotifier.value = const PlayerTimelineProgressData(
          progressFraction: 0.4,
          bufferedFraction: 0.7,
          elapsedLabel: '10:00',
          remainingLabel: '-15:00',
        );
        await tester.pump();

        expect(parentBuildCount, 1);
        expect(find.text('10:00'), findsOneWidget);
        expect(find.text('-15:00'), findsOneWidget);
      },
    );
  });
}
