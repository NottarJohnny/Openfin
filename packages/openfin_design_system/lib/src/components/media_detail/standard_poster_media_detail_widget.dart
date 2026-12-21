import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_empty_state_widget.dart';
import '../feedback/glass_progress_bar_widget.dart';
import 'collapsible_synopsis_text_widget.dart';
import 'media_detail_action_bar_widget.dart';
import 'media_detail_ambient_header_data.dart';
import 'media_detail_ambient_header_widget.dart';
import 'media_detail_contract.dart';
import 'media_detail_credits_section_data.dart';
import 'media_detail_credits_section_widget.dart';
import 'media_detail_episode_card_widget.dart';
import 'media_detail_episodes_section_data.dart';
import 'media_detail_episodes_skeleton_list_widget.dart';
import 'media_detail_metadata_pills_row_widget.dart';
import 'media_detail_poster_header_widget.dart';
import 'media_detail_season_pill_rail_widget.dart';
import 'media_detail_version_selector_widget.dart';

/// Default clean injectable layout variant (`detail.standard_poster`) for
/// `ComponentSlotIds.mediaDetail`, consuming Openfin's headless
/// [MediaDetailContract].
///
/// ### Glass Budget & Floating Dock Invariants
/// - Applies zero `BackdropFilter` layers inside scrolling content (ambient
///   header, pills, action buttons, season rail, and episode cards use
///   lightweight tinted surfaces with 1px luminous borders).
/// - Applies `context.openfinDockBottomInset` strictly inside the internal
///   `SingleChildScrollView` bottom padding so content glides visibly behind
///   the Floating Glass Dock while the final episode and controls remain fully
///   readable and tappable.
final class StandardPosterMediaDetailWidget extends StatefulWidget {
  /// Creates a [StandardPosterMediaDetailWidget].
  const StandardPosterMediaDetailWidget({required this.contract, super.key});

  /// Headless pure-UI detail data contract produced by the active feature.
  final MediaDetailContract contract;

  @override
  State<StandardPosterMediaDetailWidget> createState() =>
      _StandardPosterMediaDetailWidgetState();
}

final class _StandardPosterMediaDetailWidgetState
    extends State<StandardPosterMediaDetailWidget> {
  static const double _fallbackHeaderVisibilityThreshold = 200.0;

  final GlobalKey _ambientHeaderKey = GlobalKey();
  bool _isAmbientHeaderVisible = true;

  bool _handleScrollNotification(ScrollNotification notification) {
    // WHY: Only respond to the primary vertical detail scroll view (`depth == 0`,
    // `Axis.vertical`) so nested horizontal scrollables such as the season pill
    // rail never falsely toggle ambient trailer visibility.
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }

    final MediaDetailAmbientHeaderData? ambientHeader =
        widget.contract.ambientTrailerHeader;
    final ValueChanged<bool>? onHeaderVisibilityChanged =
        ambientHeader?.onHeaderVisibilityChanged;
    if (onHeaderVisibilityChanged == null) {
      return false;
    }

    final RenderObject? headerRenderObject = _ambientHeaderKey.currentContext
        ?.findRenderObject();
    final double headerHeight =
        headerRenderObject is RenderBox && headerRenderObject.hasSize
        ? headerRenderObject.size.height
        : _fallbackHeaderVisibilityThreshold;
    final bool nextVisible =
        notification.metrics.pixels < (headerHeight + OpenfinSpacing.large);
    if (nextVisible != _isAmbientHeaderVisible) {
      _isAmbientHeaderVisible = nextVisible;
      onHeaderVisibilityChanged(nextVisible);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final MediaDetailContract contract = widget.contract;
    final double dockBottomInset = context.openfinDockBottomInset;
    final bool hasResumeProgress =
        contract.resumeProgressFraction != null &&
        contract.resumeProgressFraction! > 0.0 &&
        contract.resumeProgressFraction! < 1.0;
    final MediaDetailCreditsSectionData? creditsSection =
        contract.creditsSection;
    final MediaDetailEpisodesSectionData? episodesSection =
        contract.episodesSection;
    final bool showAmbientHeader =
        (contract.backdropUrl != null &&
            contract.backdropUrl!.trim().isNotEmpty) ||
        contract.ambientTrailerHeader != null;

    return NotificationListener<ScrollNotification>(
      onNotification: _handleScrollNotification,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.large,
          OpenfinSpacing.large,
          OpenfinSpacing.large,
          OpenfinSpacing.large + dockBottomInset,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (showAmbientHeader)
              MediaDetailAmbientHeaderWidget(
                key: _ambientHeaderKey,
                backdropUrl: contract.backdropUrl,
                fallbackIcon: contract.fallbackIcon,
                ambientHeaderData: contract.ambientTrailerHeader,
                overlayChild: MediaDetailPosterHeaderWidget(
                  title: contract.title,
                  posterUrl: contract.posterUrl,
                  fallbackIcon: contract.fallbackIcon,
                  tagline: contract.tagline,
                  primaryPills: contract.primaryPills,
                  onDarkScrim: true,
                ),
              )
            else
              MediaDetailPosterHeaderWidget(
                title: contract.title,
                posterUrl: contract.posterUrl,
                fallbackIcon: contract.fallbackIcon,
                tagline: contract.tagline,
                primaryPills: contract.primaryPills,
              ),
            if (hasResumeProgress) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.medium),
              GlassProgressBarWidget(
                progress: contract.resumeProgressFraction!,
                semanticsLabel: contract.resumeProgressSemanticsLabel,
              ),
            ],
            if (contract.primaryAction != null ||
                contract.secondaryLabeledActions.isNotEmpty ||
                contract.secondaryActions.isNotEmpty ||
                contract.trailingSlotActionWidgets.isNotEmpty) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.medium),
              MediaDetailActionBarWidget(
                primaryAction: contract.primaryAction,
                secondaryLabeledActions: contract.secondaryLabeledActions,
                secondaryActions: contract.secondaryActions,
                trailingSlotActionWidgets: contract.trailingSlotActionWidgets,
              ),
            ],
            if (contract.mediaVersionSelector != null) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.small),
              MediaDetailVersionSelectorWidget(
                selector: contract.mediaVersionSelector!,
              ),
            ],
            if (contract.feedbackBannerWidget != null) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.medium),
              contract.feedbackBannerWidget!,
            ],
            if (contract.overview != null &&
                contract.overview!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.medium),
              CollapsibleSynopsisTextWidget(
                text: contract.overview!,
                seeMoreLabel: contract.seeMoreLabel,
                seeLessLabel: contract.seeLessLabel,
              ),
            ],
            if (contract.genrePills.isNotEmpty) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.medium),
              MediaDetailMetadataPillsRowWidget(pills: contract.genrePills),
            ],
            if (contract.technicalPills.isNotEmpty) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.small),
              MediaDetailMetadataPillsRowWidget(pills: contract.technicalPills),
            ],
            if (contract.audioLanguagePills.isNotEmpty) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.small),
              MediaDetailMetadataPillsRowWidget(
                languagePills: contract.audioLanguagePills,
                leadingIcon: Icons.record_voice_over_outlined,
                semanticsLabel: contract.audioLanguagesSemanticsLabel,
              ),
            ],
            if (contract.subtitleLanguagePills.isNotEmpty) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.small),
              MediaDetailMetadataPillsRowWidget(
                languagePills: contract.subtitleLanguagePills,
                leadingIcon: Icons.subtitles_outlined,
                semanticsLabel: contract.subtitleLanguagesSemanticsLabel,
              ),
            ],
            if (creditsSection != null &&
                creditsSection.hasAnyContent) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.large),
              MediaDetailCreditsSectionWidget(section: creditsSection),
            ],
            if (episodesSection != null) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.extraLarge),
              if (episodesSection.seasons.isEmpty)
                GlassEmptyStateWidget(
                  icon: Icons.tv_off_outlined,
                  title: episodesSection.emptySeasonsMessage,
                  message: episodesSection.emptySeasonsMessage,
                )
              else ...<Widget>[
                MediaDetailSeasonPillRailWidget(
                  seasons: episodesSection.seasons,
                  selectedSeasonQuickAction:
                      episodesSection.selectedSeasonQuickAction,
                ),
                const SizedBox(height: OpenfinSpacing.medium),
                if (episodesSection.isLoadingEpisodes)
                  const MediaDetailEpisodesSkeletonListWidget()
                else if (episodesSection.episodesErrorMessage != null)
                  GlassEmptyStateWidget(
                    icon: Icons.cloud_off_rounded,
                    title: episodesSection.episodesErrorMessage!,
                    message: episodesSection.episodesErrorMessage!,
                    actionLabel: episodesSection.retryLabel,
                    onActionPressed: episodesSection.onRetryEpisodes,
                  )
                else if (episodesSection.episodes.isEmpty)
                  GlassEmptyStateWidget(
                    icon: Icons.video_library_outlined,
                    title: episodesSection.emptyEpisodesMessage,
                    message: episodesSection.emptyEpisodesMessage,
                  )
                else
                  Column(
                    children: <Widget>[
                      for (
                        int episodeIndex = 0;
                        episodeIndex < episodesSection.episodes.length;
                        episodeIndex += 1
                      ) ...<Widget>[
                        if (episodeIndex > 0)
                          const SizedBox(height: OpenfinSpacing.small),
                        MediaDetailEpisodeCardWidget(
                          key: ValueKey<String>(
                            episodesSection.episodes[episodeIndex].episodeKey,
                          ),
                          episode: episodesSection.episodes[episodeIndex],
                        ),
                      ],
                    ],
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
