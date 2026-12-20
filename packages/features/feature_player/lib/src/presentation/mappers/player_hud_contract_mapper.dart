import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../domain/player_quality_preset.dart';
import '../../domain/player_quality_preset_catalog.dart';
import '../../domain/player_transient_notice_kind.dart';
import '../../l10n/generated/feature_player_localizations.dart';
import '../../l10n/player_time_formatter.dart';
import '../../l10n/player_title_formatter.dart';
import '../state/player_session_view_state.dart';

/// Pure mapper transforming [PlayerSessionViewState] +
/// [FeaturePlayerLocalizations] into `openfin_design_system`'s domain-agnostic
/// [PlayerHudContract].
abstract final class PlayerHudContractMapper {
  /// Standard playback speed presets exposed in the `More (⋮)` popover.
  static const List<double> supportedPlaybackSpeeds = <double>[
    0.5,
    0.75,
    1.0,
    1.25,
    1.5,
    2.0,
  ];

  /// Builds an immutable [PlayerHudContract] from [state] and [l10n].
  static PlayerHudContract map({
    required PlayerSessionViewState state,
    required FeaturePlayerLocalizations l10n,
    required VoidCallback onBack,
    required VoidCallback onTogglePlayPause,
    required VoidCallback onRewind10,
    required VoidCallback onForward10,
    required VoidCallback onToggleLock,
    required VoidCallback onTapLockedScreen,
    required VoidCallback onScrubStart,
    required ValueChanged<double> onScrubUpdate,
    required ValueChanged<double> onScrubEnd,
    required ValueChanged<PlayerHudPopoverType> onSelectPopover,
    required VoidCallback onDismissPopover,
    required ValueChanged<int> onSelectAudioTrack,
    required ValueChanged<int?> onSelectSubtitleTrack,
    required ValueChanged<PlayerVideoFitMode> onSelectVideoFitMode,
    required ValueChanged<double> onSelectPlaybackSpeed,
    required VoidCallback onSkipSegment,
    required VoidCallback onPlayNextEpisodeNow,
    required VoidCallback onCancelUpNext,
    VoidCallback? onPlayPreviousEpisodeNow,
    ValueChanged<PlayerQualityPreset?>? onSelectQualityPreset,
    ValueChanged<String>? onSelectMediaSource,
    VoidCallback? onDismissTransientNotice,
    VoidCallback? onEnterPip,
    VoidCallback? onOpenCastPicker,
    ValueListenable<PlayerTimelineProgressData>? timelineProgressListenable,
  }) {
    final Duration position = state.effectivePosition;
    final Duration duration = state.effectiveDuration;
    final Duration buffered = state.effectiveBufferedPosition;

    final double progressFraction = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final double bufferedFraction = duration.inMilliseconds > 0
        ? (buffered.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    final String formattedTitle = PlayerTitleFormatter.formatTitle(
      title: state.activeIntent.title,
      isSeries: state.activeIntent.isSeries,
      seasonNumber: state.activeIntent.seasonNumber,
      episodeNumber: state.activeIntent.episodeNumber,
    );

    final PlayerHudPopoverType? activePopover = state.activePopover;
    final String? popoverTitle = activePopover != null
        ? _resolvePopoverTitle(activePopover, l10n)
        : null;
    final List<PlayerHudPopoverOptionData> popoverOptions =
        activePopover != null
        ? _buildPopoverOptions(
            popoverType: activePopover,
            state: state,
            l10n: l10n,
            onSelectAudioTrack: onSelectAudioTrack,
            onSelectSubtitleTrack: onSelectSubtitleTrack,
            onSelectVideoFitMode: onSelectVideoFitMode,
            onSelectPlaybackSpeed: onSelectPlaybackSpeed,
            onSelectQualityPreset: onSelectQualityPreset,
            onSelectMediaSource: onSelectMediaSource,
          )
        : const <PlayerHudPopoverOptionData>[];

    final PlayerHudFeedbackPillData? feedbackPill = _buildFeedbackPill(
      state: state,
      l10n: l10n,
    );

    final JellyfinMediaSegment? activeSkipSegment = state.activeSkipSegment;
    final String? skipSegmentLabel = activeSkipSegment != null
        ? _resolveSkipLabel(activeSkipSegment.type, l10n)
        : null;

    final JellyfinNextEpisodeTarget? nextEpisode = state.nextEpisode;
    final PlayerHudUpNextData? upNextData =
        state.isUpNextVisible && nextEpisode != null
        ? PlayerHudUpNextData(
            headingLabel: l10n.playerUpNextHeading,
            episodeTitle: PlayerTitleFormatter.formatTitle(
              title: nextEpisode.title,
              isSeries: true,
              seasonNumber: nextEpisode.seasonNumber,
              episodeNumber: nextEpisode.episodeNumber,
            ),
            countdownLabel: l10n.playerUpNextCountdown(
              state.upNextCountdownSeconds,
            ),
            playNowLabel: l10n.playerUpNextPlayNow,
            cancelLabel: l10n.playerUpNextCancel,
            thumbnailUrl: nextEpisode.thumbnailUrl,
            onPlayNow: onPlayNextEpisodeNow,
            onCancel: onCancelUpNext,
          )
        : null;

    final PlayerTransientNoticeKind? noticeKind = state.transientNoticeKind;
    final String? transientNoticeMessage =
        (!state.isInPipMode && noticeKind != null)
        ? _resolveTransientNoticeMessage(noticeKind, l10n)
        : null;

    final String? connectedDeviceName =
        state.castSessionState.connectedDevice?.name;
    final PlayerHudCastData? castData =
        (state.isCastButtonVisible && onOpenCastPicker != null)
        ? PlayerHudCastData(
            isCastEnabled: true,
            isCasting: state.isCasting,
            isConnecting: state.isCastConnecting,
            connectedDeviceName: connectedDeviceName,
            tooltip: state.isCasting && connectedDeviceName != null
                ? l10n.playerTooltipCastConnected(connectedDeviceName)
                : l10n.playerTooltipCast,
            onPressed: onOpenCastPicker,
          )
        : null;

    return PlayerHudContract(
      title: formattedTitle,
      isHudVisible: state.isHudVisible && !state.isInPipMode,
      isPlaying: state.effectiveIsPlaying,
      isBuffering: state.effectiveIsBuffering,
      isControlsLocked: state.isControlsLocked,
      isUnlockHintVisible: state.isUnlockHintVisible,
      isPipSupported: state.isPipSupported && !state.isCasting,
      progressFraction: progressFraction,
      bufferedFraction: bufferedFraction,
      elapsedLabel: PlayerTimeFormatter.formatDuration(position),
      remainingLabel: PlayerTimeFormatter.formatRemaining(
        position: position,
        duration: duration,
      ),
      backTooltip: l10n.playerTooltipBack,
      playTooltip: l10n.playerTooltipPlay,
      pauseTooltip: l10n.playerTooltipPause,
      rewindTooltip: l10n.playerTooltipRewind10,
      forwardTooltip: l10n.playerTooltipForward10,
      lockTooltip: l10n.playerTooltipLock,
      unlockTooltip: l10n.playerTooltipUnlock,
      pipTooltip: l10n.playerTooltipPip,
      qualityTooltip: l10n.playerTooltipQuality,
      audioTooltip: l10n.playerTooltipAudio,
      subtitlesTooltip: l10n.playerTooltipSubtitles,
      moreTooltip: l10n.playerTooltipMore,
      controlsLockedMessage: l10n.playerControlsLockedMessage,
      onBack: onBack,
      onTogglePlayPause: onTogglePlayPause,
      onRewind10: onRewind10,
      onForward10: onForward10,
      onToggleLock: onToggleLock,
      onTapLockedScreen: onTapLockedScreen,
      onEnterPip: onEnterPip,
      onScrubStart: onScrubStart,
      onScrubUpdate: onScrubUpdate,
      onScrubEnd: onScrubEnd,
      onSelectPopover: onSelectPopover,
      onDismissPopover: onDismissPopover,
      activePopover: activePopover,
      activePopoverTitle: popoverTitle,
      activePopoverOptions: popoverOptions,
      gestureIndicator: state.isInPipMode ? null : state.gestureIndicator,
      feedbackPill: state.isInPipMode ? null : feedbackPill,
      skipSegmentLabel: state.isInPipMode ? null : skipSegmentLabel,
      onSkipSegment: skipSegmentLabel != null ? onSkipSegment : null,
      upNext: state.isInPipMode ? null : upNextData,
      showEpisodeNavigation: state.activeIntent.isSeries,
      previousEpisodeTooltip: l10n.playerTooltipPreviousEpisode,
      nextEpisodeTooltip: l10n.playerTooltipNextEpisode,
      onPreviousEpisode:
          state.activeIntent.isSeries && state.previousEpisode != null
          ? onPlayPreviousEpisodeNow
          : null,
      onNextEpisode: state.activeIntent.isSeries && state.nextEpisode != null
          ? onPlayNextEpisodeNow
          : null,
      transientNoticeMessage: transientNoticeMessage,
      transientNoticeDismissTooltip: l10n.playerNoticeDismissTooltip,
      onDismissTransientNotice: transientNoticeMessage != null
          ? onDismissTransientNotice
          : null,
      castData: castData,
      timelineProgressListenable: timelineProgressListenable,
    );
  }

  static String _resolvePopoverTitle(
    PlayerHudPopoverType popoverType,
    FeaturePlayerLocalizations l10n,
  ) {
    return switch (popoverType) {
      PlayerHudPopoverType.quality => l10n.playerPopoverQualityTitle,
      PlayerHudPopoverType.audio => l10n.playerPopoverAudioTitle,
      PlayerHudPopoverType.subtitles => l10n.playerPopoverSubtitlesTitle,
      PlayerHudPopoverType.more => l10n.playerPopoverMoreTitle,
    };
  }

  static List<PlayerHudPopoverOptionData> _buildPopoverOptions({
    required PlayerHudPopoverType popoverType,
    required PlayerSessionViewState state,
    required FeaturePlayerLocalizations l10n,
    required ValueChanged<int> onSelectAudioTrack,
    required ValueChanged<int?> onSelectSubtitleTrack,
    required ValueChanged<PlayerVideoFitMode> onSelectVideoFitMode,
    required ValueChanged<double> onSelectPlaybackSpeed,
    required ValueChanged<PlayerQualityPreset?>? onSelectQualityPreset,
    required ValueChanged<String>? onSelectMediaSource,
  }) {
    final JellyfinPlaybackSource? source = state.activeSource;

    switch (popoverType) {
      case PlayerHudPopoverType.quality:
        final JellyfinPlaybackMethod method =
            source?.resolvedPlayMethod ?? JellyfinPlaybackMethod.directPlay;
        final String deliveryModeLabel = switch (method) {
          JellyfinPlaybackMethod.directPlay => l10n.playerQualityModeDirectPlay,
          JellyfinPlaybackMethod.directStream =>
            l10n.playerQualityModeDirectStream,
          JellyfinPlaybackMethod.transcode =>
            l10n.playerQualityModeHlsTranscode,
        };
        final List<PlayerQualityPreset> filteredPresets =
            PlayerQualityPresetCatalog.filterForSource(source);
        final List<JellyfinPlaybackSource> availableSources =
            state.playbackInfo?.sources ?? const <JellyfinPlaybackSource>[];
        final PlayerQualityPreset? activePreset = state.selectedQualityPreset;

        final List<PlayerHudPopoverOptionData> options =
            <PlayerHudPopoverOptionData>[
              PlayerHudPopoverOptionData(
                id: 'quality_auto',
                sectionHeader: l10n.playerQualitySectionTitle,
                label: l10n.playerQualityAutoOriginal,
                subtitle: activePreset == null ? deliveryModeLabel : null,
                isSelected: activePreset == null,
                onSelected: onSelectQualityPreset != null
                    ? () => onSelectQualityPreset(null)
                    : null,
              ),
              for (final PlayerQualityPreset preset in filteredPresets)
                PlayerHudPopoverOptionData(
                  id: 'quality_${preset.id}',
                  label: preset.displayLabel,
                  subtitle: activePreset?.id == preset.id
                      ? deliveryModeLabel
                      : null,
                  isSelected: activePreset?.id == preset.id,
                  onSelected: onSelectQualityPreset != null
                      ? () => onSelectQualityPreset(preset)
                      : null,
                ),
            ];

        if (availableSources.length > 1) {
          for (
            int sourceIndex = 0;
            sourceIndex < availableSources.length;
            sourceIndex += 1
          ) {
            final JellyfinPlaybackSource candidate =
                availableSources[sourceIndex];
            final JellyfinMediaSourceFormattedLabel formatted =
                JellyfinMediaSourceLabelFormatter.formatPlaybackSource(
                  candidate,
                  fallbackTitle: l10n.playerVersionFallbackLabel(
                    sourceIndex + 1,
                  ),
                );
            options.add(
              PlayerHudPopoverOptionData(
                id: 'version_${candidate.mediaSourceId}',
                sectionHeader: sourceIndex == 0
                    ? l10n.playerVersionSectionTitle
                    : null,
                label: formatted.title,
                subtitle: formatted.subtitle,
                isSelected: source?.mediaSourceId == candidate.mediaSourceId,
                onSelected: onSelectMediaSource != null
                    ? () => onSelectMediaSource(candidate.mediaSourceId)
                    : null,
              ),
            );
          }
        }

        return options;

      case PlayerHudPopoverType.audio:
        final List<JellyfinMediaStreamTrack> audioTracks =
            source?.audioTracks ?? const <JellyfinMediaStreamTrack>[];
        return <PlayerHudPopoverOptionData>[
          for (final JellyfinMediaStreamTrack track in audioTracks)
            PlayerHudPopoverOptionData(
              id: 'audio_${track.index}',
              label: track.displayTitle.isNotEmpty
                  ? track.displayTitle
                  : l10n.playerTrackUnknownLanguage,
              subtitle: _buildTrackSubtitle(track, l10n),
              isSelected: state.activeAudioStreamIndex == track.index,
              onSelected: () => onSelectAudioTrack(track.index),
            ),
        ];

      case PlayerHudPopoverType.subtitles:
        final List<JellyfinMediaStreamTrack> subtitleTracks =
            source?.subtitleTracks ?? const <JellyfinMediaStreamTrack>[];
        return <PlayerHudPopoverOptionData>[
          PlayerHudPopoverOptionData(
            id: 'subtitle_off',
            label: l10n.playerSubtitleOff,
            isSelected: state.activeSubtitleStreamIndex == null,
            onSelected: () => onSelectSubtitleTrack(null),
          ),
          for (final JellyfinMediaStreamTrack track in subtitleTracks)
            PlayerHudPopoverOptionData(
              id: 'subtitle_${track.index}',
              label: track.displayTitle.isNotEmpty
                  ? track.displayTitle
                  : l10n.playerTrackUnknownLanguage,
              subtitle: _buildTrackSubtitle(track, l10n),
              isSelected: state.activeSubtitleStreamIndex == track.index,
              onSelected: () => onSelectSubtitleTrack(track.index),
            ),
        ];

      case PlayerHudPopoverType.more:
        return <PlayerHudPopoverOptionData>[
          if (!state.isCasting) ...<PlayerHudPopoverOptionData>[
            PlayerHudPopoverOptionData(
              id: 'fit_contain',
              sectionHeader: l10n.playerAspectRatioSectionTitle,
              label: l10n.playerFitContain,
              isSelected: state.videoFitMode == PlayerVideoFitMode.contain,
              onSelected: () =>
                  onSelectVideoFitMode(PlayerVideoFitMode.contain),
            ),
            PlayerHudPopoverOptionData(
              id: 'fit_cover',
              label: l10n.playerFitCover,
              isSelected: state.videoFitMode == PlayerVideoFitMode.cover,
              onSelected: () => onSelectVideoFitMode(PlayerVideoFitMode.cover),
            ),
            PlayerHudPopoverOptionData(
              id: 'fit_stretch',
              label: l10n.playerFitStretch,
              isSelected: state.videoFitMode == PlayerVideoFitMode.stretch,
              onSelected: () =>
                  onSelectVideoFitMode(PlayerVideoFitMode.stretch),
            ),
          ],
          for (int index = 0; index < supportedPlaybackSpeeds.length; index++)
            PlayerHudPopoverOptionData(
              id: 'speed_${supportedPlaybackSpeeds[index]}',
              sectionHeader: index == 0 ? l10n.playerSpeedSectionTitle : null,
              label: _formatSpeedLabel(supportedPlaybackSpeeds[index]),
              isSelected:
                  (state.playbackSpeed - supportedPlaybackSpeeds[index]).abs() <
                  0.01,
              onSelected: () =>
                  onSelectPlaybackSpeed(supportedPlaybackSpeeds[index]),
            ),
        ];
    }
  }

  static String? _buildTrackSubtitle(
    JellyfinMediaStreamTrack track,
    FeaturePlayerLocalizations l10n,
  ) {
    final List<String> badges = <String>[
      if (track.codec != null && track.codec!.isNotEmpty)
        track.codec!.toUpperCase(),
      if (track.channelLayout != null && track.channelLayout!.isNotEmpty)
        track.channelLayout!,
      if (track.isDefault) l10n.playerTrackDefaultBadge,
      if (track.isForced) l10n.playerTrackForcedBadge,
      if (track.isExternal) l10n.playerTrackExternalBadge,
    ];
    return badges.isEmpty ? null : badges.join(' · ');
  }

  static PlayerHudFeedbackPillData? _buildFeedbackPill({
    required PlayerSessionViewState state,
    required FeaturePlayerLocalizations l10n,
  }) {
    if (state.accumulatedSeekSeconds != 0) {
      final bool isForward = state.accumulatedSeekSeconds > 0;
      final String formattedSeconds = isForward
          ? '+${state.accumulatedSeekSeconds}s'
          : '${state.accumulatedSeekSeconds}s';
      return PlayerHudFeedbackPillData(
        label: formattedSeconds,
        icon: isForward ? Icons.forward_10_rounded : Icons.replay_10_rounded,
        alignment: isForward
            ? const Alignment(0.55, 0.0)
            : const Alignment(-0.55, 0.0),
      );
    }

    final PlayerVideoFitMode? zoomMode = state.zoomFeedbackFitMode;
    if (zoomMode != null) {
      final String fitLabel = switch (zoomMode) {
        PlayerVideoFitMode.contain => l10n.playerFitContain,
        PlayerVideoFitMode.cover => l10n.playerFitCover,
        PlayerVideoFitMode.stretch => l10n.playerFitStretch,
      };
      return PlayerHudFeedbackPillData(
        label: fitLabel,
        icon: zoomMode == PlayerVideoFitMode.cover
            ? Icons.zoom_out_map_rounded
            : Icons.fit_screen_rounded,
        alignment: Alignment.topCenter,
      );
    }

    return null;
  }

  static String? _resolveSkipLabel(
    JellyfinMediaSegmentType segmentType,
    FeaturePlayerLocalizations l10n,
  ) {
    return switch (segmentType) {
      JellyfinMediaSegmentType.intro => l10n.playerSkipIntro,
      JellyfinMediaSegmentType.outro => l10n.playerSkipOutro,
      JellyfinMediaSegmentType.recap => l10n.playerSkipRecap,
      JellyfinMediaSegmentType.commercial ||
      JellyfinMediaSegmentType.preview ||
      JellyfinMediaSegmentType.unknown => null,
    };
  }

  static String _resolveTransientNoticeMessage(
    PlayerTransientNoticeKind noticeKind,
    FeaturePlayerLocalizations l10n,
  ) {
    return switch (noticeKind) {
      PlayerTransientNoticeKind.qualitySwitchFailedRolledBack =>
        l10n.playerNoticeQualitySwitchFailed,
      PlayerTransientNoticeKind.versionSwitchFailedRolledBack =>
        l10n.playerNoticeVersionSwitchFailed,
      PlayerTransientNoticeKind.transcodingNotPermittedRolledBack =>
        l10n.playerNoticeTranscodingNotPermitted,
      PlayerTransientNoticeKind.qualityResetToAutoForVersion =>
        l10n.playerNoticeQualityResetToAuto,
      PlayerTransientNoticeKind.castConnectionFailed =>
        l10n.playerNoticeCastConnectionFailed,
      PlayerTransientNoticeKind.castMediaLoadFailed =>
        l10n.playerNoticeCastMediaLoadFailed,
      PlayerTransientNoticeKind.castDisconnectedResumedLocally =>
        l10n.playerNoticeCastDisconnectedResumedLocally,
      PlayerTransientNoticeKind.castPermissionDenied =>
        l10n.playerNoticeCastPermissionDenied,
      PlayerTransientNoticeKind.castDisabledResumedLocally =>
        l10n.playerNoticeCastDisabledResumedLocally,
      PlayerTransientNoticeKind.castUnavailableInVpnMode =>
        l10n.playerNoticeCastUnavailableInVpnMode,
      PlayerTransientNoticeKind.castDisconnectedForVpnMode =>
        l10n.playerNoticeCastDisconnectedForVpnMode,
      PlayerTransientNoticeKind.castVpnRelayDisabledResumedLocally =>
        l10n.playerNoticeCastVpnRelayDisabledResumedLocally,
      PlayerTransientNoticeKind.castDisconnectedForTransportSwitch =>
        l10n.playerNoticeCastDisconnectedForTransportSwitch,
      PlayerTransientNoticeKind.castVpnRelayNoLocalNetwork =>
        l10n.playerNoticeCastVpnRelayNoLocalNetwork,
      PlayerTransientNoticeKind.castVpnRelayUnavailable =>
        l10n.playerNoticeCastVpnRelayUnavailable,
      PlayerTransientNoticeKind.castVpnRelayStartFailed =>
        l10n.playerNoticeCastVpnRelayStartFailed,
    };
  }

  static String _formatSpeedLabel(double speed) {
    if (speed == speed.roundToDouble()) {
      return '${speed.toStringAsFixed(1)}x';
    }
    return '${speed}x';
  }
}
