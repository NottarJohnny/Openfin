import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/catalogue_default_season_resolver.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';
import '../../providers/catalogue_media_detail_view_state.dart';
import '../../providers/catalogue_seerr_session_state.dart';
import 'catalogue_media_credits_contract_mapper.dart';

/// Pure presentation mapper translating [CatalogueMediaDetailViewState], live
/// [MediaDetailDisplayPreferences], [CatalogueSeerrSessionState], and
/// [FeatureCatalogueLocalizations] into Openfin's headless
/// [MediaDetailContract] consumed by injectable `ComponentSlotIds.mediaDetail`
/// layout variants.
abstract final class CatalogueMediaDetailContractMapper {
  /// Builds a [MediaDetailContract] for the loaded Seerr movie or TV series.
  static MediaDetailContract mapToContract({
    required CatalogueMediaDetailViewState state,
    required MediaDetailDisplayPreferences preferences,
    required CatalogueSeerrSessionState session,
    required FeatureCatalogueLocalizations localizations,
    required VoidCallback onRequestMedia,
    required ValueChanged<List<int>> onRequestSpecificSeasons,
    required ValueChanged<int> onCancelPendingRequest,
    required VoidCallback onRemoveMedia,
    required ValueChanged<int> onSelectSeason,
    required VoidCallback onRetryEpisodes,
    VoidCallback? onToggleWatchlist,
    bool isCreditsEnabled = true,
    VoidCallback? onWatchTrailer,
    MediaDetailAmbientHeaderData? ambientTrailerHeader,
    ValueChanged<JellyfinCrossLinkMatch>? onOpenOnJellyfin,
    List<Widget> trailingSlotActionWidgets = const <Widget>[],
    Widget? feedbackBannerWidget,
  }) {
    final SeerrMediaDetail detail = state.detail!;
    final List<SeerrSeasonSummary> orderedSeasons =
        CatalogueDefaultSeasonResolver.sortSeasons(detail.seasons);

    final List<MediaDetailPillData> primaryPills = _buildPrimaryPills(
      detail: detail,
      orderedSeasons: orderedSeasons,
      jellyfinMatch: state.jellyfinCrossLinkMatch,
      preferences: preferences,
      localizations: localizations,
    );

    final List<MediaDetailPillData> genrePills = preferences.showGenres
        ? <MediaDetailPillData>[
            for (final String genre in detail.genres)
              MediaDetailPillData(label: genre),
          ]
        : const <MediaDetailPillData>[];

    final List<MediaDetailLanguagePillData> audioLanguagePills =
        preferences.showAudioLanguages
        ? <MediaDetailLanguagePillData>[
            for (final String languageCode in detail.spokenLanguages)
              MediaDetailLanguagePillData(
                languageCode: languageCode,
                semanticsLabel:
                    '${localizations.catalogueDetailAudioLanguagesLabel}: '
                    '${languageCode.toUpperCase()}',
              ),
          ]
        : const <MediaDetailLanguagePillData>[];

    final MediaDetailActionData primaryAction = _buildPrimaryAction(
      state: state,
      detail: detail,
      localizations: localizations,
      onRequestMedia: onRequestMedia,
      onRequestSpecificSeasons: onRequestSpecificSeasons,
    );

    final List<MediaDetailSecondaryActionData> secondaryActions =
        _buildSecondaryActions(
          state: state,
          detail: detail,
          session: session,
          localizations: localizations,
          onCancelPendingRequest: onCancelPendingRequest,
          onRemoveMedia: onRemoveMedia,
          onToggleWatchlist: onToggleWatchlist,
        );

    final MediaDetailCreditsSectionData? creditsSection =
        CatalogueMediaCreditsContractMapper.mapToSectionData(
          credits: detail.credits,
          preferences: preferences,
          isCreditsCapabilityEnabled: isCreditsEnabled,
          localizations: localizations,
        );

    final MediaDetailEpisodesSectionData? episodesSection = detail.isSeries
        ? _buildEpisodesSection(
            state: state,
            detail: detail,
            orderedSeasons: orderedSeasons,
            localizations: localizations,
            onSelectSeason: onSelectSeason,
            onRetryEpisodes: onRetryEpisodes,
            onRequestSpecificSeasons: onRequestSpecificSeasons,
          )
        : null;

    final List<MediaDetailActionData> secondaryLabeledActions =
        <MediaDetailActionData>[
          if (onWatchTrailer != null)
            MediaDetailActionData(
              label: localizations.catalogueDetailActionWatchTrailer,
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
      seeMoreLabel: localizations.catalogueDetailSeeMore,
      seeLessLabel: localizations.catalogueDetailSeeLess,
      primaryPills: primaryPills,
      genrePills: genrePills,
      audioLanguagePills: audioLanguagePills,
      audioLanguagesSemanticsLabel:
          localizations.catalogueDetailAudioLanguagesLabel,
      primaryAction: primaryAction,
      secondaryLabeledActions: secondaryLabeledActions,
      secondaryActions: secondaryActions,
      trailingSlotActionWidgets: trailingSlotActionWidgets,
      ambientTrailerHeader: ambientTrailerHeader,
      feedbackBannerWidget: feedbackBannerWidget,
      creditsSection: creditsSection,
      episodesSection: episodesSection,
    );
  }

  static List<MediaDetailPillData> _buildPrimaryPills({
    required SeerrMediaDetail detail,
    required List<SeerrSeasonSummary> orderedSeasons,
    required JellyfinCrossLinkMatch? jellyfinMatch,
    required MediaDetailDisplayPreferences preferences,
    required FeatureCatalogueLocalizations localizations,
  }) {
    final List<MediaDetailPillData> pills = <MediaDetailPillData>[];

    // 1. Release Year / Premiere-End Year Range.
    if (preferences.showReleaseYear && detail.releaseYear != null) {
      final String yearLabel =
          detail.isSeries &&
              detail.endYear != null &&
              detail.endYear != detail.releaseYear
          ? localizations.catalogueDetailYearRange(
              detail.releaseYear!,
              detail.endYear!,
            )
          : '${detail.releaseYear}';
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
            orderedSeasons
                .where((SeerrSeasonSummary s) => !s.isSpecials)
                .length;
        if (resolvedSeasonCount > 0) {
          pills.add(
            MediaDetailPillData(
              label: localizations.catalogueDetailSeasonsCount(
                resolvedSeasonCount,
              ),
            ),
          );
        }
        final int? averageMinutes = detail.averageEpisodeRuntimeMinutes;
        if (averageMinutes != null && averageMinutes > 0) {
          pills.add(
            MediaDetailPillData(
              label: localizations.catalogueDetailAvgEpisodeDuration(
                averageMinutes,
              ),
              icon: Icons.schedule_rounded,
            ),
          );
        }
      }
    }

    // 3. TMDB Vote Average Rating.
    if (preferences.showRating &&
        detail.voteAverage != null &&
        detail.voteAverage! > 0.0) {
      pills.add(
        MediaDetailPillData(
          label: detail.voteAverage!.toStringAsFixed(1),
          icon: Icons.star_rounded,
          tone: GlassStatusTone.warning,
        ),
      );
    }

    // 4. Content Rating / Age Certification.
    if (preferences.showContentRating &&
        detail.contentRating != null &&
        detail.contentRating!.trim().isNotEmpty) {
      pills.add(MediaDetailPillData(label: detail.contentRating!.trim()));
    }

    // 5. Contextual Status (Seerr availability + optional Jellyfin cross-check).
    if (preferences.showStatus) {
      final MediaDetailPillData? availabilityPill = _mapAvailabilityPill(
        detail.availabilityStatus,
        localizations,
      );
      if (availabilityPill != null) {
        pills.add(availabilityPill);
      }
      if (jellyfinMatch != null) {
        pills.add(
          MediaDetailPillData(
            label: localizations.catalogueDetailBadgeOnJellyfin,
            icon: Icons.play_circle_outline_rounded,
            tone: GlassStatusTone.positive,
          ),
        );
      }
    }

    return pills;
  }

  static MediaDetailPillData? _mapAvailabilityPill(
    SeerrMediaAvailabilityStatus status,
    FeatureCatalogueLocalizations localizations,
  ) {
    return switch (status) {
      SeerrMediaAvailabilityStatus.available => MediaDetailPillData(
        label: localizations.catalogueStatusAvailable,
        icon: Icons.check_circle_rounded,
        tone: GlassStatusTone.positive,
      ),
      SeerrMediaAvailabilityStatus.partiallyAvailable => MediaDetailPillData(
        label: localizations.catalogueStatusPartiallyAvailable,
        icon: Icons.timelapse_rounded,
        tone: GlassStatusTone.info,
      ),
      SeerrMediaAvailabilityStatus.requested => MediaDetailPillData(
        label: localizations.catalogueStatusRequested,
        icon: Icons.downloading_rounded,
        tone: GlassStatusTone.info,
      ),
      SeerrMediaAvailabilityStatus.pending => MediaDetailPillData(
        label: localizations.catalogueStatusPending,
        icon: Icons.hourglass_top_rounded,
        tone: GlassStatusTone.warning,
      ),
      SeerrMediaAvailabilityStatus.unknown => null,
    };
  }

  static MediaDetailActionData _buildPrimaryAction({
    required CatalogueMediaDetailViewState state,
    required SeerrMediaDetail detail,
    required FeatureCatalogueLocalizations localizations,
    required VoidCallback onRequestMedia,
    required ValueChanged<List<int>> onRequestSpecificSeasons,
  }) {
    final List<int> missingSeasons = detail.unrequestedSeasonNumbers;

    return switch (detail.availabilityStatus) {
      SeerrMediaAvailabilityStatus.unknown => MediaDetailActionData(
        label: localizations.catalogueDetailActionRequest,
        icon: Icons.download_outlined,
        isLoading: state.isSubmittingAction,
        onPressed: onRequestMedia,
      ),
      SeerrMediaAvailabilityStatus.pending => MediaDetailActionData(
        label: localizations.catalogueDetailActionPending,
        icon: Icons.hourglass_top_rounded,
        variant: GlassButtonVariant.secondary,
        isEnabled: false,
      ),
      SeerrMediaAvailabilityStatus.requested => MediaDetailActionData(
        label: localizations.catalogueDetailActionRequested,
        icon: Icons.downloading_rounded,
        variant: GlassButtonVariant.secondary,
        isEnabled: false,
      ),
      SeerrMediaAvailabilityStatus.partiallyAvailable =>
        detail.isSeries && missingSeasons.isNotEmpty
            ? MediaDetailActionData(
                label: localizations.catalogueDetailActionRequestMissingSeasons,
                icon: Icons.playlist_add_rounded,
                isLoading: state.isSubmittingAction,
                onPressed: () => onRequestSpecificSeasons(missingSeasons),
              )
            : MediaDetailActionData(
                label: localizations.catalogueStatusPartiallyAvailable,
                icon: Icons.timelapse_rounded,
                variant: GlassButtonVariant.secondary,
                isEnabled: false,
              ),
      SeerrMediaAvailabilityStatus.available => MediaDetailActionData(
        label: localizations.catalogueDetailActionAvailable,
        icon: Icons.check_circle_rounded,
        variant: GlassButtonVariant.secondary,
        isEnabled: false,
      ),
    };
  }

  static List<MediaDetailSecondaryActionData> _buildSecondaryActions({
    required CatalogueMediaDetailViewState state,
    required SeerrMediaDetail detail,
    required CatalogueSeerrSessionState session,
    required FeatureCatalogueLocalizations localizations,
    required ValueChanged<int> onCancelPendingRequest,
    required VoidCallback onRemoveMedia,
    VoidCallback? onToggleWatchlist,
  }) {
    final List<MediaDetailSecondaryActionData> actions =
        <MediaDetailSecondaryActionData>[];

    // Native Seerr Watchlist toggle action.
    if (onToggleWatchlist != null) {
      actions.add(
        MediaDetailSecondaryActionData(
          tooltip: state.isOnWatchlist
              ? localizations.catalogueDetailTooltipRemoveFromWishlist
              : localizations.catalogueDetailTooltipAddToWishlist,
          icon: state.isOnWatchlist
              ? Icons.bookmark_rounded
              : Icons.bookmark_border_rounded,
          tone: state.isOnWatchlist
              ? GlassStatusTone.positive
              : GlassStatusTone.neutral,
          isLoading: state.isTogglingWatchlist,
          onPressed: onToggleWatchlist,
        ),
      );
    }

    // Cancel pending request icon (visible when a cancellable pending request
    // belongs to the user or the user has Manage Requests / Admin permission).
    final SeerrMediaRequestSummary? cancellableRequest =
        _findCancellablePendingRequest(detail: detail, session: session);
    if (cancellableRequest != null) {
      actions.add(
        MediaDetailSecondaryActionData(
          tooltip: localizations.catalogueDetailTooltipCancelRequest,
          icon: Icons.cancel_outlined,
          tone: GlassStatusTone.warning,
          isLoading: state.isSubmittingAction,
          onPressed: () => onCancelPendingRequest(cancellableRequest.requestId),
        ),
      );
    }

    // Adaptive Delete / Removal Request icon (when media record exists in Seerr
    // and is available or partially available).
    final bool isAvailableInSeerr =
        detail.mediaInfoId != null &&
        (detail.availabilityStatus == SeerrMediaAvailabilityStatus.available ||
            detail.availabilityStatus ==
                SeerrMediaAvailabilityStatus.partiallyAvailable);
    if (isAvailableInSeerr) {
      if (session.canDirectRemoveMedia) {
        actions.add(
          MediaDetailSecondaryActionData(
            tooltip: localizations.catalogueDetailTooltipRemoveMedia,
            icon: Icons.delete_outline_rounded,
            tone: GlassStatusTone.danger,
            isLoading: state.isSubmittingAction,
            onPressed: onRemoveMedia,
          ),
        );
      } else {
        actions.add(
          MediaDetailSecondaryActionData(
            tooltip: localizations.catalogueDetailTooltipRequestRemoval,
            icon: Icons.flag_outlined,
            tone: GlassStatusTone.warning,
            isLoading: state.isSubmittingAction,
            onPressed: onRemoveMedia,
          ),
        );
      }
    }

    return actions;
  }

  static SeerrMediaRequestSummary? _findCancellablePendingRequest({
    required SeerrMediaDetail detail,
    required CatalogueSeerrSessionState session,
  }) {
    for (final SeerrMediaRequestSummary request in detail.requests) {
      if (!request.isPending) {
        continue;
      }
      final bool isOwner =
          request.requestedByUserId == null ||
          (session.userId != null &&
              request.requestedByUserId == session.userId.toString());
      if (session.canDirectRemoveMedia || isOwner) {
        return request;
      }
    }
    return null;
  }

  static MediaDetailEpisodesSectionData _buildEpisodesSection({
    required CatalogueMediaDetailViewState state,
    required SeerrMediaDetail detail,
    required List<SeerrSeasonSummary> orderedSeasons,
    required FeatureCatalogueLocalizations localizations,
    required ValueChanged<int> onSelectSeason,
    required VoidCallback onRetryEpisodes,
    required ValueChanged<List<int>> onRequestSpecificSeasons,
  }) {
    final List<MediaDetailSeasonData> seasonPills = <MediaDetailSeasonData>[
      for (final SeerrSeasonSummary season in orderedSeasons)
        MediaDetailSeasonData(
          seasonNumber: season.seasonNumber,
          label: season.isSpecials
              ? localizations.catalogueDetailSpecialsLabel
              : localizations.catalogueDetailSeasonLabel(season.seasonNumber),
          isSelected: state.selectedSeasonNumber == season.seasonNumber,
          availabilityDotTone: _mapSeasonAvailabilityTone(
            season.availabilityStatus,
          ),
          onSelected: () => onSelectSeason(season.seasonNumber),
        ),
    ];

    // Surface a quick "Request Season X" CTA when the currently selected
    // non-special season is unrequested.
    MediaDetailActionData? selectedSeasonQuickAction;
    if (state.selectedSeasonNumber != null) {
      for (final SeerrSeasonSummary season in orderedSeasons) {
        if (season.seasonNumber == state.selectedSeasonNumber &&
            !season.isSpecials &&
            season.isUnrequested) {
          selectedSeasonQuickAction = MediaDetailActionData(
            label: localizations.catalogueDetailActionRequestSeason(
              season.seasonNumber,
            ),
            icon: Icons.download_outlined,
            variant: GlassButtonVariant.secondary,
            isLoading: state.isSubmittingAction,
            onPressed: () =>
                onRequestSpecificSeasons(<int>[season.seasonNumber]),
          );
          break;
        }
      }
    }

    final List<MediaDetailEpisodeData> episodeCards = <MediaDetailEpisodeData>[
      for (final SeerrEpisodeItem episode in state.activeSeasonEpisodes)
        _mapEpisodeCard(
          detail: detail,
          episode: episode,
          localizations: localizations,
        ),
    ];

    return MediaDetailEpisodesSectionData(
      seasons: seasonPills,
      selectedSeasonQuickAction: selectedSeasonQuickAction,
      episodes: episodeCards,
      isLoadingEpisodes: state.isLoadingEpisodes,
      emptySeasonsMessage: localizations.catalogueDetailNoSeasons,
      emptyEpisodesMessage: localizations.catalogueDetailNoEpisodes,
      episodesErrorMessage: state.episodesError != null
          ? localizations.catalogueDetailEpisodesErrorTitle
          : null,
      retryLabel: localizations.catalogueRetryAction,
      onRetryEpisodes: onRetryEpisodes,
    );
  }

  static GlassStatusTone? _mapSeasonAvailabilityTone(
    SeerrMediaAvailabilityStatus status,
  ) {
    return switch (status) {
      SeerrMediaAvailabilityStatus.available => GlassStatusTone.positive,
      SeerrMediaAvailabilityStatus.partiallyAvailable => GlassStatusTone.info,
      SeerrMediaAvailabilityStatus.requested => GlassStatusTone.info,
      SeerrMediaAvailabilityStatus.pending => GlassStatusTone.warning,
      SeerrMediaAvailabilityStatus.unknown => null,
    };
  }

  static MediaDetailEpisodeData _mapEpisodeCard({
    required SeerrMediaDetail detail,
    required SeerrEpisodeItem episode,
    required FeatureCatalogueLocalizations localizations,
  }) {
    final bool isUnreleased = episode.isUnreleased();
    final String episodeCode =
        'E${episode.episodeNumber.toString().padLeft(2, '0')}';

    // WHY: Seerr series detail adopts the redesigned full-width synopsis
    // episode card while intentionally omitting both the thumbnail Play
    // overlay (`canWatch: false`) and the trailing `⋮` overflow popover menu
    // (`menuActions: []`, which also disables long-press menu triggering).
    return MediaDetailEpisodeData(
      episodeKey:
          '${detail.tmdbId}_s${episode.seasonNumber}_e${episode.episodeNumber}',
      episodeNumberLabel: episodeCode,
      title: episode.title,
      seeMoreLabel: localizations.catalogueDetailSeeMore,
      seeLessLabel: localizations.catalogueDetailSeeLess,
      thumbnailUrl: episode.stillUrl,
      durationLabel:
          episode.runtimeMinutes != null && episode.runtimeMinutes! > 0
          ? _formatMinutes(episode.runtimeMinutes!, localizations)
          : null,
      airDateLabel: episode.airDate != null
          ? _formatIsoDate(episode.airDate!)
          : null,
      upcomingBadgeLabel: isUnreleased
          ? localizations.catalogueDetailUpcomingBadge
          : null,
      overview: episode.overview,
    );
  }

  static String _formatMinutes(
    int totalMinutes,
    FeatureCatalogueLocalizations localizations,
  ) {
    final int hours = totalMinutes ~/ 60;
    final int remainingMinutes = totalMinutes % 60;
    if (hours > 0 && remainingMinutes > 0) {
      return localizations.catalogueDetailRuntimeHoursMinutes(
        hours,
        remainingMinutes,
      );
    }
    if (hours > 0) {
      return localizations.catalogueDetailRuntimeHoursMinutes(hours, 0);
    }
    return localizations.catalogueDetailRuntimeMinutesOnly(totalMinutes);
  }

  static String _formatIsoDate(DateTime date) {
    final String year = date.year.toString().padLeft(4, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
