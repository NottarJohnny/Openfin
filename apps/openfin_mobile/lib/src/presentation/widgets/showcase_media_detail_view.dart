import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../showcase/showcase_episode_item.dart';
import '../../showcase/showcase_media_item.dart';
import '../../showcase/showcase_media_status.dart';
import 'showcase_episode_list_widget.dart';

/// Glass Detail pane displaying a tinted cinema hero header protected by
/// [GlassReadabilityScrimWidget], media spec badges, watch progress, contextual
/// preview actions, localized synopsis, and optional interactive episodes.
final class ShowcaseMediaDetailView extends StatelessWidget {
  /// Creates a [ShowcaseMediaDetailView].
  const ShowcaseMediaDetailView({
    required this.mediaItem,
    required this.isCatalogueTab,
    required this.isCatalogueItemRequested,
    required this.onToggleCatalogueRequest,
    required this.onTriggerPlaybackPreview,
    required this.onDismissPlaybackPreview,
    this.playbackPreviewMediaTitle,
    super.key,
  });

  /// Single-occurrence minimum hero artwork banner height tuned for readable
  /// titles and metadata over the readability scrim while allowing vertical
  /// expansion under large accessibility text scaling.
  static const double _heroHeaderMinHeight = 196.0;

  /// Selected showcase item rendered inside this Detail pane.
  final ShowcaseMediaItem mediaItem;

  /// Whether this detail view represents a Seerr `Catalogue` preview item.
  final bool isCatalogueTab;

  /// Whether the current Catalogue item is locally toggled as requested.
  final bool isCatalogueItemRequested;

  /// Callback toggling the local Seerr preview request state.
  final VoidCallback onToggleCatalogueRequest;

  /// Callback triggering non-destructive playback preview feedback for a title.
  final ValueChanged<String> onTriggerPlaybackPreview;

  /// Callback dismissing the active playback preview notice.
  final VoidCallback onDismissPlaybackPreview;

  /// Optional title currently displayed inside the playback preview banner.
  final String? playbackPreviewMediaTitle;

  @override
  Widget build(BuildContext context) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final double bottomDockInset = context.openfinDockBottomInset;
    final ShowcaseMediaStatus effectiveStatus = _resolveEffectiveStatus();

    return ListView(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        _buildHeroHeader(
          context: context,
          localizations: localizations,
          effectiveStatus: effectiveStatus,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        if (mediaItem.watchProgress != null &&
            mediaItem.watchProgress! > 0.0) ...<Widget>[
          _buildWatchProgressSection(
            context: context,
            localizations: localizations,
            watchProgress: mediaItem.watchProgress!,
          ),
          const SizedBox(height: OpenfinSpacing.medium),
        ],
        _buildActionControls(
          localizations: localizations,
          effectiveStatus: effectiveStatus,
        ),
        if (playbackPreviewMediaTitle != null) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.small),
          GlassNoticeBannerWidget(
            title: localizations.showcasePlaybackPreviewTitle,
            message: localizations.showcasePlaybackPreviewMessage(
              playbackPreviewMediaTitle!,
            ),
            icon: Icons.play_circle_outline_rounded,
            dismissLabel: localizations.errorBannerDismissButton,
            onDismiss: onDismissPlaybackPreview,
          ),
        ],
        const SizedBox(height: OpenfinSpacing.large),
        GlassSectionHeaderWidget(title: localizations.showcaseSynopsisHeader),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        Text(mediaItem.synopsis, style: Theme.of(context).textTheme.bodyLarge),
        if (mediaItem.episodes.isNotEmpty) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.large),
          ShowcaseEpisodeListWidget(
            episodes: mediaItem.episodes,
            onEpisodePressed: (ShowcaseEpisodeItem episode) {
              onTriggerPlaybackPreview(
                '${mediaItem.title} • ${episode.episodeCode} ${episode.title}',
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildHeroHeader({
    required BuildContext context,
    required OpenfinMobileLocalizations localizations,
    required ShowcaseMediaStatus effectiveStatus,
  }) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ({String label, GlassStatusTone tone}) statusBadge =
        _resolveStatusBadge(
          localizations: localizations,
          status: effectiveStatus,
        );

    return ClipRRect(
      borderRadius: OpenfinRadius.extraLarge,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _heroHeaderMinHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                mediaItem.primaryArtworkColor,
                mediaItem.secondaryArtworkColor,
                mediaItem.tertiaryArtworkColor,
              ],
            ),
          ),
          child: GlassReadabilityScrimWidget(
            borderRadius: OpenfinRadius.extraLarge,
            padding: const EdgeInsets.all(OpenfinSpacing.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Wrap(
                  spacing: OpenfinSpacing.extraSmall,
                  runSpacing: OpenfinSpacing.extraExtraSmall,
                  children: <Widget>[
                    GlassStatusBadgeWidget(
                      label: statusBadge.label,
                      tone: statusBadge.tone,
                    ),
                    for (final String specBadge in mediaItem.specBadges)
                      GlassStatusBadgeWidget(label: specBadge),
                  ],
                ),
                const SizedBox(height: OpenfinSpacing.medium),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      mediaItem.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.headlineMedium?.copyWith(
                        color: OpenfinContrastResolver.lightInkForeground,
                      ),
                    ),
                    const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                    Text(
                      mediaItem.metadataLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: OpenfinContrastResolver.lightInkForeground,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWatchProgressSection({
    required BuildContext context,
    required OpenfinMobileLocalizations localizations,
    required double watchProgress,
  }) {
    final int completionPercent = (watchProgress * 100).round();
    final String progressLabel = localizations.showcaseWatchProgressLabel(
      completionPercent,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(progressLabel, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: OpenfinSpacing.extraExtraSmall),
        GlassProgressBarWidget(
          progress: watchProgress,
          semanticsLabel: progressLabel,
        ),
      ],
    );
  }

  Widget _buildActionControls({
    required OpenfinMobileLocalizations localizations,
    required ShowcaseMediaStatus effectiveStatus,
  }) {
    if (isCatalogueTab) {
      if (effectiveStatus == ShowcaseMediaStatus.available) {
        return GlassActionButtonWidget(
          label: localizations.showcaseActionAvailableReady,
          icon: Icons.check_circle_outline_rounded,
          isExpanded: true,
          onPressed: () => onTriggerPlaybackPreview(mediaItem.title),
        );
      }

      final bool isRequested = effectiveStatus == ShowcaseMediaStatus.requested;
      return GlassActionButtonWidget(
        label: isRequested
            ? localizations.showcaseActionCancelRequestPreview
            : localizations.showcaseActionRequestPreview,
        icon: isRequested
            ? Icons.bookmark_remove_outlined
            : Icons.add_circle_outline_rounded,
        variant: isRequested
            ? GlassButtonVariant.secondary
            : GlassButtonVariant.primary,
        isExpanded: true,
        onPressed: onToggleCatalogueRequest,
      );
    }

    final bool hasPartialProgress =
        mediaItem.watchProgress != null &&
        mediaItem.watchProgress! > 0.0 &&
        mediaItem.watchProgress! < 1.0;

    return GlassActionButtonWidget(
      label: hasPartialProgress
          ? localizations.showcaseActionResumePreview
          : localizations.showcaseActionPlayPreview,
      icon: Icons.play_arrow_rounded,
      isExpanded: true,
      onPressed: () => onTriggerPlaybackPreview(mediaItem.title),
    );
  }

  ShowcaseMediaStatus _resolveEffectiveStatus() {
    if (!isCatalogueTab || mediaItem.status == ShowcaseMediaStatus.available) {
      return mediaItem.status;
    }
    return isCatalogueItemRequested
        ? ShowcaseMediaStatus.requested
        : ShowcaseMediaStatus.notRequested;
  }

  ({String label, GlassStatusTone tone}) _resolveStatusBadge({
    required OpenfinMobileLocalizations localizations,
    required ShowcaseMediaStatus status,
  }) {
    return switch (status) {
      ShowcaseMediaStatus.available => (
        label: localizations.showcaseStatusAvailable,
        tone: GlassStatusTone.positive,
      ),
      ShowcaseMediaStatus.requested => (
        label: localizations.showcaseStatusRequested,
        tone: GlassStatusTone.warning,
      ),
      ShowcaseMediaStatus.notRequested => (
        label: localizations.showcaseStatusNotRequested,
        tone: GlassStatusTone.neutral,
      ),
      ShowcaseMediaStatus.continueWatching => (
        label: localizations.showcaseStatusContinueWatching,
        tone: GlassStatusTone.primary,
      ),
      ShowcaseMediaStatus.watched => (
        label: localizations.showcaseStatusWatched,
        tone: GlassStatusTone.positive,
      ),
      ShowcaseMediaStatus.inProgress => (
        label: localizations.showcaseStatusInProgress,
        tone: GlassStatusTone.info,
      ),
    };
  }
}
