import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/library_season_watched_policy.dart';
import '../../../l10n/generated/feature_library_localizations.dart';
import '../../providers/library_media_detail_view_state.dart';
import 'library_media_credits_contract_mapper.dart';

/// Pure presentation mapper translating [LibraryMediaDetailViewState], live
/// [MediaDetailDisplayPreferences], and [FeatureLibraryLocalizations] into
/// Openfin's headless [MediaDetailContract] consumed by injectable
/// `ComponentSlotIds.mediaDetail` layout variants.
abstract final class LibraryMediaDetailContractMapper {
  /// Builds a [MediaDetailContract] for the loaded Jellyfin movie or series.
  static MediaDetailContract mapToContract({
    required LibraryMediaDetailViewState state,
    required MediaDetailDisplayPreferences preferences,
    required FeatureLibraryLocalizations localizations,
    required ValueChanged<MediaPlaybackIntent> onTriggerPlayback,
    required VoidCallback onToggleFavorite,
    required VoidCallback onTogglePlayed,
    required ValueChanged<int> onSelectSeason,
    required VoidCallback onRetryEpisodes,
    required ValueChanged<JellyfinEpisodeItem> onToggleEpisodePlayed,
    ValueChanged<JellyfinSeasonItem>? onToggleSeasonPlayed,
    void Function(String itemId, String mediaSourceId)? onSelectMediaSource,
    bool isPlayerEnabled = true,
    bool isCreditsEnabled = true,
    VoidCallback? onWatchTrailer,
    MediaDetailAmbientHeaderData? ambientTrailerHeader,
    Widget? feedbackBannerWidget,
  }) {
    final JellyfinMediaDetail detail = state.detail!;

    final List<MediaDetailPillData> primaryPills = _buildPrimaryPills(
      detail: detail,
      seasons: state.seasons,
      preferences: preferences,
      localizations: localizations,
    );

    final List<MediaDetailPillData> genrePills = preferences.showGenres
        ? <MediaDetailPillData>[
            for (final String genre in detail.genres)
              MediaDetailPillData(label: genre),
          ]
        : const <MediaDetailPillData>[];

    final List<MediaDetailPillData> technicalPills = _buildTechnicalPills(
      mediaStreams: detail.mediaStreams,
      preferences: preferences,
    );

    final List<MediaDetailLanguagePillData> audioLanguagePills =
        preferences.showAudioLanguages
        ? <MediaDetailLanguagePillData>[
            for (final JellyfinLanguageTrack track
                in detail.mediaStreams.audioLanguages)
              MediaDetailLanguagePillData(
                languageCode: track.languageCode,
                semanticsLabel:
                    '${localizations.libraryDetailAudioLanguagesLabel}: '
                    '${track.displayTitle ?? track.languageCode.toUpperCase()}',
              ),
          ]
        : const <MediaDetailLanguagePillData>[];

    final List<MediaDetailLanguagePillData> subtitleLanguagePills =
        preferences.showSubtitleLanguages
        ? <MediaDetailLanguagePillData>[
            for (final JellyfinLanguageTrack track
                in detail.mediaStreams.subtitleLanguages)
              MediaDetailLanguagePillData(
                languageCode: track.languageCode,
                semanticsLabel:
                    '${localizations.libraryDetailSubtitleLanguagesLabel}: '
                    '${track.displayTitle ?? track.languageCode.toUpperCase()}',
                isSubtitle: true,
              ),
          ]
        : const <MediaDetailLanguagePillData>[];

    final MediaDetailActionData? primaryAction = isPlayerEnabled
        ? _buildPrimaryAction(
            state: state,
            detail: detail,
            localizations: localizations,
            onTriggerPlayback: onTriggerPlayback,
          )
        : null;

    final MediaDetailVersionSelectorData? mediaVersionSelector =
        (isPlayerEnabled && !detail.isSeries && detail.mediaSources.length > 1)
        ? _buildVersionSelector(
            itemId: detail.id,
            sources: detail.mediaSources,
            selectedSourceId: state.selectedMediaSourceIdFor(
              detail.id,
              detail.mediaSources,
            ),
            localizations: localizations,
            onSelectMediaSource: onSelectMediaSource,
          )
        : null;

    final List<MediaDetailSecondaryActionData> secondaryActions =
        <MediaDetailSecondaryActionData>[
          MediaDetailSecondaryActionData(
            tooltip: detail.isFavorite
                ? localizations.libraryDetailTooltipFavoriteRemove
                : localizations.libraryDetailTooltipFavoriteAdd,
            icon: detail.isFavorite
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            isActive: detail.isFavorite,
            isLoading: state.isTogglingFavorite,
            tone: detail.isFavorite
                ? GlassStatusTone.danger
                : GlassStatusTone.neutral,
            onPressed: onToggleFavorite,
          ),
          MediaDetailSecondaryActionData(
            tooltip: detail.isPlayed
                ? localizations.libraryDetailTooltipMarkUnwatched
                : localizations.libraryDetailTooltipMarkWatched,
            icon: detail.isPlayed
                ? Icons.check_circle_rounded
                : Icons.check_circle_outline_rounded,
            isActive: detail.isPlayed,
            isLoading: state.isTogglingPlayed,
            tone: detail.isPlayed
                ? GlassStatusTone.positive
                : GlassStatusTone.neutral,
            onPressed: onTogglePlayed,
          ),
          // Restart-from-beginning icon button appears exclusively for
          // partially watched Jellyfin movies when the player capability is
          // enabled.
          if (isPlayerEnabled && !detail.isSeries && detail.hasResumeProgress)
            MediaDetailSecondaryActionData(
              tooltip: localizations.libraryDetailTooltipRestart,
              icon: Icons.replay_rounded,
              onPressed: () => onTriggerPlayback(
                MediaPlaybackIntent(
                  itemId: detail.id,
                  title: detail.title,
                  isSeries: false,
                  restartFromBeginning: true,
                  mediaSourceId: state.selectedMediaSourceIdFor(
                    detail.id,
                    detail.mediaSources,
                  ),
                  backdropUrl: detail.backdropUrl,
                ),
              ),
            ),
        ];

    final MediaDetailCreditsSectionData? creditsSection =
        LibraryMediaCreditsContractMapper.mapToSectionData(
          credits: detail.credits,
          preferences: preferences,
          isCreditsCapabilityEnabled: isCreditsEnabled,
          localizations: localizations,
        );

    final MediaDetailEpisodesSectionData? episodesSection = detail.isSeries
        ? _buildEpisodesSection(
            state: state,
            detail: detail,
            localizations: localizations,
            onSelectSeason: onSelectSeason,
            onRetryEpisodes: onRetryEpisodes,
            onTriggerPlayback: onTriggerPlayback,
            onToggleEpisodePlayed: onToggleEpisodePlayed,
            onToggleSeasonPlayed: onToggleSeasonPlayed,
            onSelectMediaSource: onSelectMediaSource,
            isPlayerEnabled: isPlayerEnabled,
          )
        : null;

    final double? resumeProgressFraction = detail.hasResumeProgress
        ? detail.playbackProgressFraction
        : null;
    final String? resumeProgressSemanticsLabel = resumeProgressFraction != null
        ? localizations.libraryPosterResumeSemanticLabel(
            (resumeProgressFraction * 100).round(),
          )
        : null;

    final List<MediaDetailActionData> secondaryLabeledActions =
        <MediaDetailActionData>[
          if (onWatchTrailer != null)
            MediaDetailActionData(
              label: localizations.libraryDetailActionWatchTrailer,
              icon: Icons.smart_display_outlined,
              variant: GlassButtonVariant.secondary,
              onPressed: onWatchTrailer,
            ),
        ];

    return MediaDetailContract(
      title: detail.title,
      posterUrl: detail.posterUrl,
      backdropUrl: detail.backdropUrl,
      fallbackIcon: detail.isSeries ? Icons.tv_outlined : Icons.movie_outlined,
      tagline: detail.tagline,
      overview: detail.overview,
      seeMoreLabel: localizations.libraryDetailSeeMore,
      seeLessLabel: localizations.libraryDetailSeeLess,
      resumeProgressFraction: resumeProgressFraction,
      resumeProgressSemanticsLabel: resumeProgressSemanticsLabel,
      primaryPills: primaryPills,
      genrePills: genrePills,
      technicalPills: technicalPills,
      audioLanguagePills: audioLanguagePills,
      audioLanguagesSemanticsLabel:
          localizations.libraryDetailAudioLanguagesLabel,
      subtitleLanguagePills: subtitleLanguagePills,
      subtitleLanguagesSemanticsLabel:
          localizations.libraryDetailSubtitleLanguagesLabel,
      primaryAction: primaryAction,
      secondaryLabeledActions: secondaryLabeledActions,
      mediaVersionSelector: mediaVersionSelector,
      secondaryActions: secondaryActions,
      ambientTrailerHeader: ambientTrailerHeader,
      feedbackBannerWidget: feedbackBannerWidget,
      creditsSection: creditsSection,
      episodesSection: episodesSection,
    );
  }

  static List<MediaDetailPillData> _buildPrimaryPills({
    required JellyfinMediaDetail detail,
    required List<JellyfinSeasonItem> seasons,
    required MediaDetailDisplayPreferences preferences,
    required FeatureLibraryLocalizations localizations,
  }) {
    final List<MediaDetailPillData> pills = <MediaDetailPillData>[];

    // 1. Release Year (movies) or Premiere-End Year Range (series).
    if (preferences.showReleaseYear && detail.releaseYear != null) {
      final String yearLabel;
      if (!detail.isSeries) {
        yearLabel = '${detail.releaseYear}';
      } else if (detail.endYear != null &&
          detail.endYear! != detail.releaseYear) {
        yearLabel = localizations.libraryDetailYearRange(
          detail.releaseYear!,
          detail.endYear!,
        );
      } else if (detail.seriesStatus == JellyfinSeriesStatus.continuing) {
        yearLabel = localizations.libraryDetailYearRangeOngoing(
          detail.releaseYear!,
        );
      } else {
        yearLabel = '${detail.releaseYear}';
      }
      pills.add(MediaDetailPillData(label: yearLabel));
    }

    // 2. Runtime (movies) or Season Count & Average Episode Duration (series).
    if (preferences.showRuntimeOrSeasons) {
      if (!detail.isSeries) {
        final int? runtimeMinutes = detail.runtimeMinutes;
        if (runtimeMinutes != null && runtimeMinutes > 0) {
          pills.add(
            MediaDetailPillData(
              label: _formatMinutes(runtimeMinutes, localizations),
              icon: Icons.schedule_rounded,
            ),
          );
        }
      } else {
        final int resolvedSeasonCount =
            detail.seasonCount ??
            seasons.where((JellyfinSeasonItem s) => !s.isSpecials).length;
        if (resolvedSeasonCount > 0) {
          pills.add(
            MediaDetailPillData(
              label: localizations.libraryDetailSeasonsCount(
                resolvedSeasonCount,
              ),
            ),
          );
        }
        final int? averageMinutes = detail.averageEpisodeRuntimeMinutes;
        if (averageMinutes != null && averageMinutes > 0) {
          pills.add(
            MediaDetailPillData(
              label: localizations.libraryDetailAvgEpisodeDuration(
                averageMinutes,
              ),
              icon: Icons.schedule_rounded,
            ),
          );
        }
      }
    }

    // 3. Community Rating.
    if (preferences.showRating &&
        detail.communityRating != null &&
        detail.communityRating! > 0.0) {
      pills.add(
        MediaDetailPillData(
          label: detail.communityRating!.toStringAsFixed(1),
          icon: Icons.star_rounded,
          tone: GlassStatusTone.warning,
        ),
      );
    }

    // 4. Content Rating / Age Certification.
    if (preferences.showContentRating &&
        detail.officialRating != null &&
        detail.officialRating!.trim().isNotEmpty) {
      pills.add(MediaDetailPillData(label: detail.officialRating!.trim()));
    }

    // 5. Contextual Status (series broadcast + watched / in-progress / unplayed).
    if (preferences.showStatus) {
      if (detail.isSeries) {
        if (detail.seriesStatus == JellyfinSeriesStatus.continuing) {
          pills.add(
            MediaDetailPillData(
              label: localizations.libraryDetailSeriesStatusContinuing,
              tone: GlassStatusTone.info,
            ),
          );
        } else if (detail.seriesStatus == JellyfinSeriesStatus.ended) {
          pills.add(
            MediaDetailPillData(
              label: localizations.libraryDetailSeriesStatusEnded,
            ),
          );
        }
        if (detail.isPlayed) {
          pills.add(
            MediaDetailPillData(
              label: localizations.libraryDetailStatusWatched,
              icon: Icons.check_circle_rounded,
              tone: GlassStatusTone.positive,
            ),
          );
        } else if (detail.unplayedEpisodeCount > 0) {
          pills.add(
            MediaDetailPillData(
              label: localizations.libraryDetailSeriesUnplayedSummary(
                detail.unplayedEpisodeCount,
              ),
              tone: GlassStatusTone.info,
            ),
          );
        }
      } else {
        if (detail.isPlayed) {
          pills.add(
            MediaDetailPillData(
              label: localizations.libraryDetailStatusWatched,
              icon: Icons.check_circle_rounded,
              tone: GlassStatusTone.positive,
            ),
          );
        } else if (detail.hasResumeProgress) {
          pills.add(
            MediaDetailPillData(
              label: localizations.libraryDetailStatusInProgress(
                (detail.playbackProgressFraction! * 100).round(),
              ),
              tone: GlassStatusTone.info,
            ),
          );
        }
      }
    }

    return pills;
  }

  static List<MediaDetailPillData> _buildTechnicalPills({
    required JellyfinMediaStreamSummary mediaStreams,
    required MediaDetailDisplayPreferences preferences,
  }) {
    final List<MediaDetailPillData> pills = <MediaDetailPillData>[];

    if (preferences.showVideoQuality && mediaStreams.videoQuality != null) {
      final JellyfinVideoQualityInfo video = mediaStreams.videoQuality!;
      if (video.resolutionLabel != null) {
        pills.add(
          MediaDetailPillData(
            label: video.resolutionLabel!,
            icon: Icons.hd_outlined,
          ),
        );
      }
      if (video.dynamicRangeLabel != null) {
        pills.add(
          MediaDetailPillData(
            label: video.dynamicRangeLabel!,
            tone: GlassStatusTone.info,
          ),
        );
      }
      if (video.codecLabel != null) {
        pills.add(MediaDetailPillData(label: video.codecLabel!));
      }
    }

    if (preferences.showAudioQuality && mediaStreams.audioQuality != null) {
      final JellyfinAudioQualityInfo audio = mediaStreams.audioQuality!;
      if (audio.formatLabel != null) {
        pills.add(
          MediaDetailPillData(
            label: audio.formatLabel!,
            icon: Icons.surround_sound_outlined,
          ),
        );
      }
      if (audio.channelLayoutLabel != null) {
        pills.add(MediaDetailPillData(label: audio.channelLayoutLabel!));
      }
    }

    return pills;
  }

  static MediaDetailActionData _buildPrimaryAction({
    required LibraryMediaDetailViewState state,
    required JellyfinMediaDetail detail,
    required FeatureLibraryLocalizations localizations,
    required ValueChanged<MediaPlaybackIntent> onTriggerPlayback,
  }) {
    if (!detail.isSeries) {
      final bool isResume = detail.hasResumeProgress;
      final int? remainingMinutes = detail.remainingMinutes;
      final String label;
      if (isResume && remainingMinutes != null) {
        label = localizations.libraryDetailActionResumeWithRemaining(
          _formatMinutes(remainingMinutes, localizations),
        );
      } else if (isResume) {
        label = localizations.libraryDetailActionResume;
      } else {
        label = localizations.libraryDetailActionWatch;
      }

      return MediaDetailActionData(
        label: label,
        icon: Icons.play_arrow_rounded,
        onPressed: () => onTriggerPlayback(
          MediaPlaybackIntent(
            itemId: detail.id,
            title: detail.title,
            isSeries: false,
            resumePositionTicks: isResume ? detail.playbackPositionTicks : 0,
            mediaSourceId: state.selectedMediaSourceIdFor(
              detail.id,
              detail.mediaSources,
            ),
            backdropUrl: detail.backdropUrl,
          ),
        ),
      );
    }

    // Series primary CTA resolves from Jellyfin NextUp first, falling back to
    // the first unwatched episode in the active season, then the first episode.
    final JellyfinEpisodeItem? targetEpisode = _resolveSeriesPlaybackTarget(
      state,
    );
    if (targetEpisode != null) {
      final String episodeCode = _formatSeasonEpisodeCode(
        targetEpisode.seasonNumber,
        targetEpisode.episodeNumber,
      );
      final bool isResume = targetEpisode.hasResumeProgress;
      return MediaDetailActionData(
        label: isResume
            ? localizations.libraryDetailActionResumeEpisode(episodeCode)
            : localizations.libraryDetailActionWatchEpisode(episodeCode),
        icon: Icons.play_arrow_rounded,
        onPressed: () => onTriggerPlayback(
          MediaPlaybackIntent(
            itemId: detail.id,
            title: targetEpisode.title,
            isSeries: true,
            episodeId: targetEpisode.id,
            seasonNumber: targetEpisode.seasonNumber,
            episodeNumber: targetEpisode.episodeNumber,
            resumePositionTicks: isResume
                ? targetEpisode.playbackPositionTicks
                : 0,
            mediaSourceId: state.selectedMediaSourceIdFor(
              targetEpisode.id,
              targetEpisode.mediaSources,
            ),
            backdropUrl: detail.backdropUrl,
          ),
        ),
      );
    }

    return MediaDetailActionData(
      label: localizations.libraryDetailActionWatch,
      icon: Icons.play_arrow_rounded,
      onPressed: () => onTriggerPlayback(
        MediaPlaybackIntent(
          itemId: detail.id,
          title: detail.title,
          isSeries: true,
          backdropUrl: detail.backdropUrl,
        ),
      ),
    );
  }

  static JellyfinEpisodeItem? _resolveSeriesPlaybackTarget(
    LibraryMediaDetailViewState state,
  ) {
    if (state.nextUpEpisode != null) {
      return state.nextUpEpisode;
    }
    final List<JellyfinEpisodeItem> episodes = state.activeSeasonEpisodes;
    for (final JellyfinEpisodeItem episode in episodes) {
      if (!episode.isPlayed && !episode.isUnreleased()) {
        return episode;
      }
    }
    for (final JellyfinEpisodeItem episode in episodes) {
      if (!episode.isUnreleased()) {
        return episode;
      }
    }
    return null;
  }

  static MediaDetailEpisodesSectionData _buildEpisodesSection({
    required LibraryMediaDetailViewState state,
    required JellyfinMediaDetail detail,
    required FeatureLibraryLocalizations localizations,
    required ValueChanged<int> onSelectSeason,
    required VoidCallback onRetryEpisodes,
    required ValueChanged<MediaPlaybackIntent> onTriggerPlayback,
    required ValueChanged<JellyfinEpisodeItem> onToggleEpisodePlayed,
    required ValueChanged<JellyfinSeasonItem>? onToggleSeasonPlayed,
    required void Function(String itemId, String mediaSourceId)?
    onSelectMediaSource,
    required bool isPlayerEnabled,
  }) {
    final List<MediaDetailSeasonData> seasonPills = <MediaDetailSeasonData>[
      for (final JellyfinSeasonItem season in state.seasons)
        MediaDetailSeasonData(
          seasonNumber: season.seasonNumber,
          label: season.isSpecials
              ? localizations.libraryDetailSpecialsLabel
              : localizations.libraryDetailSeasonLabel(season.seasonNumber),
          isSelected: state.selectedSeasonNumber == season.seasonNumber,
          isWatched: season.isPlayed,
          onSelected: () => onSelectSeason(season.seasonNumber),
        ),
    ];

    MediaDetailActionData? selectedSeasonQuickAction;
    if (onToggleSeasonPlayed != null &&
        !state.isLoadingEpisodes &&
        state.selectedSeasonNumber != null) {
      JellyfinSeasonItem? selectedSeason;
      for (final JellyfinSeasonItem season in state.seasons) {
        if (season.seasonNumber == state.selectedSeasonNumber) {
          selectedSeason = season;
          break;
        }
      }
      if (selectedSeason != null) {
        final bool? targetPlayed =
            LibrarySeasonWatchedPolicy.resolveTargetPlayedState(
              cachedEpisodes:
                  state.episodesBySeasonNumber[selectedSeason.seasonNumber],
            );
        if (targetPlayed != null) {
          final JellyfinSeasonItem targetSeason = selectedSeason;
          selectedSeasonQuickAction = MediaDetailActionData(
            label: targetPlayed
                ? localizations.libraryDetailActionMarkSeasonWatched
                : localizations.libraryDetailActionMarkSeasonUnwatched,
            icon: targetPlayed
                ? Icons.check_circle_outline_rounded
                : Icons.remove_done_rounded,
            variant: GlassButtonVariant.secondary,
            isLoading: state.togglingSeasonIds.contains(targetSeason.id),
            onPressed: () => onToggleSeasonPlayed(targetSeason),
          );
        }
      }
    }

    final List<MediaDetailEpisodeData> episodeCards = <MediaDetailEpisodeData>[
      for (final JellyfinEpisodeItem episode in state.activeSeasonEpisodes)
        _mapEpisodeCard(
          state: state,
          detail: detail,
          episode: episode,
          isTogglingWatched: state.togglingEpisodeIds.contains(episode.id),
          localizations: localizations,
          onTriggerPlayback: onTriggerPlayback,
          onToggleEpisodePlayed: onToggleEpisodePlayed,
          onSelectMediaSource: onSelectMediaSource,
          isPlayerEnabled: isPlayerEnabled,
        ),
    ];

    return MediaDetailEpisodesSectionData(
      seasons: seasonPills,
      selectedSeasonQuickAction: selectedSeasonQuickAction,
      episodes: episodeCards,
      isLoadingEpisodes: state.isLoadingEpisodes,
      emptySeasonsMessage: localizations.libraryDetailNoSeasons,
      emptyEpisodesMessage: localizations.libraryDetailNoEpisodes,
      episodesErrorMessage: state.episodesError != null
          ? localizations.libraryDetailEpisodesErrorTitle
          : null,
      retryLabel: localizations.libraryRetryAction,
      onRetryEpisodes: onRetryEpisodes,
    );
  }

  static MediaDetailEpisodeData _mapEpisodeCard({
    required LibraryMediaDetailViewState state,
    required JellyfinMediaDetail detail,
    required JellyfinEpisodeItem episode,
    required bool isTogglingWatched,
    required FeatureLibraryLocalizations localizations,
    required ValueChanged<MediaPlaybackIntent> onTriggerPlayback,
    required ValueChanged<JellyfinEpisodeItem> onToggleEpisodePlayed,
    required void Function(String itemId, String mediaSourceId)?
    onSelectMediaSource,
    required bool isPlayerEnabled,
  }) {
    final bool isUnreleased = episode.isUnreleased();
    final bool isPlayable = isPlayerEnabled && !isUnreleased;
    final bool hasResumeProgress = episode.hasResumeProgress;
    final String episodeCode =
        'E${episode.episodeNumber.toString().padLeft(2, '0')}';
    final String? selectedSourceId = state.selectedMediaSourceIdFor(
      episode.id,
      episode.mediaSources,
    );
    final MediaDetailVersionSelectorData? episodeVersionSelector =
        (isPlayerEnabled && episode.mediaSources.length > 1)
        ? _buildVersionSelector(
            itemId: episode.id,
            sources: episode.mediaSources,
            selectedSourceId: selectedSourceId,
            localizations: localizations,
            onSelectMediaSource: onSelectMediaSource,
          )
        : null;

    final List<GlassPopoverMenuItemData> menuActions =
        <GlassPopoverMenuItemData>[
          GlassPopoverMenuItemData(
            id: 'toggle_watched_${episode.id}',
            label: episode.isPlayed
                ? localizations.libraryDetailTooltipMarkUnwatched
                : localizations.libraryDetailTooltipMarkWatched,
            icon: episode.isPlayed
                ? Icons.check_circle_outline_rounded
                : Icons.check_circle_rounded,
            isLoading: isTogglingWatched,
            tone: episode.isPlayed ? null : GlassStatusTone.positive,
            onSelected: () => onToggleEpisodePlayed(episode),
          ),
          if (isPlayable && hasResumeProgress)
            GlassPopoverMenuItemData(
              id: 'restart_episode_${episode.id}',
              label: localizations.libraryDetailTooltipRestart,
              icon: Icons.replay_rounded,
              onSelected: () => onTriggerPlayback(
                MediaPlaybackIntent(
                  itemId: detail.id,
                  title: episode.title,
                  isSeries: true,
                  episodeId: episode.id,
                  seasonNumber: episode.seasonNumber,
                  episodeNumber: episode.episodeNumber,
                  restartFromBeginning: true,
                  mediaSourceId: selectedSourceId,
                  backdropUrl: detail.backdropUrl,
                ),
              ),
            ),
        ];

    return MediaDetailEpisodeData(
      episodeKey: episode.id,
      episodeNumberLabel: episodeCode,
      title: episode.title,
      seeMoreLabel: localizations.libraryDetailSeeMore,
      seeLessLabel: localizations.libraryDetailSeeLess,
      thumbnailUrl: episode.thumbnailUrl,
      durationLabel:
          episode.runtimeMinutes != null && episode.runtimeMinutes! > 0
          ? _formatMinutes(episode.runtimeMinutes!, localizations)
          : null,
      airDateLabel: episode.premiereDate != null
          ? _formatIsoDate(episode.premiereDate!)
          : null,
      upcomingBadgeLabel: isUnreleased
          ? localizations.libraryDetailUpcomingBadge
          : null,
      overview: episode.overview,
      isWatched: episode.isPlayed,
      progressFraction: hasResumeProgress
          ? episode.playbackProgressFraction
          : null,
      canWatch: isPlayable,
      watchTooltip: hasResumeProgress
          ? localizations.libraryDetailTooltipResumeEpisode
          : localizations.libraryDetailTooltipWatchEpisode,
      onWatchPressed: !isPlayable
          ? null
          : () => onTriggerPlayback(
              MediaPlaybackIntent(
                itemId: detail.id,
                title: episode.title,
                isSeries: true,
                episodeId: episode.id,
                seasonNumber: episode.seasonNumber,
                episodeNumber: episode.episodeNumber,
                resumePositionTicks: hasResumeProgress
                    ? episode.playbackPositionTicks
                    : 0,
                mediaSourceId: selectedSourceId,
                backdropUrl: detail.backdropUrl,
              ),
            ),
      moreActionsTooltip: localizations.libraryDetailTooltipEpisodeMoreOptions,
      menuActions: menuActions,
      isActionLoading: isTogglingWatched,
      versionSelector: episodeVersionSelector,
    );
  }

  static MediaDetailVersionSelectorData _buildVersionSelector({
    required String itemId,
    required List<JellyfinMediaSourceOption> sources,
    required String? selectedSourceId,
    required FeatureLibraryLocalizations localizations,
    required void Function(String itemId, String mediaSourceId)?
    onSelectMediaSource,
  }) {
    final List<MediaDetailVersionOptionData> options =
        <MediaDetailVersionOptionData>[
          for (int index = 0; index < sources.length; index += 1)
            _mapVersionOption(
              source: sources[index],
              fallbackIndex: index + 1,
              localizations: localizations,
            ),
        ];

    return MediaDetailVersionSelectorData(
      label: localizations.libraryDetailVersionLabel,
      pickerTitle: localizations.libraryDetailVersionPickerTitle,
      closeTooltip: localizations.libraryDetailCloseLabel,
      tooltip: localizations.libraryDetailVersionTooltip,
      selectedOptionId: selectedSourceId ?? sources.first.id,
      options: options,
      onSelected: (String mediaSourceId) {
        onSelectMediaSource?.call(itemId, mediaSourceId);
      },
    );
  }

  static MediaDetailVersionOptionData _mapVersionOption({
    required JellyfinMediaSourceOption source,
    required int fallbackIndex,
    required FeatureLibraryLocalizations localizations,
  }) {
    final JellyfinMediaSourceFormattedLabel formatted =
        JellyfinMediaSourceLabelFormatter.formatOption(
          source,
          fallbackTitle: localizations.libraryDetailVersionFallback(
            fallbackIndex,
          ),
        );
    return MediaDetailVersionOptionData(
      id: source.id,
      label: formatted.title,
      subtitle: formatted.subtitle,
    );
  }

  static String _formatMinutes(
    int totalMinutes,
    FeatureLibraryLocalizations localizations,
  ) {
    final int hours = totalMinutes ~/ 60;
    final int remainingMinutes = totalMinutes % 60;
    if (hours > 0 && remainingMinutes > 0) {
      return localizations.libraryDetailRuntimeHoursMinutes(
        hours,
        remainingMinutes,
      );
    }
    if (hours > 0) {
      return localizations.libraryDetailRuntimeHoursMinutes(hours, 0);
    }
    return localizations.libraryDetailRuntimeMinutesOnly(totalMinutes);
  }

  static String _formatSeasonEpisodeCode(int seasonNumber, int episodeNumber) {
    final String seasonPart = seasonNumber.toString().padLeft(2, '0');
    final String episodePart = episodeNumber.toString().padLeft(2, '0');
    return 'S${seasonPart}E$episodePart';
  }

  static String _formatIsoDate(DateTime date) {
    final String year = date.year.toString().padLeft(4, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
