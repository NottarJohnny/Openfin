import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/library_detail_target.dart';
import '../../../l10n/generated/feature_library_localizations.dart';
import '../../providers/library_active_detail_variant_provider.dart';
import '../../providers/library_feature_flags_provider.dart';
import '../../providers/library_media_detail_notifier.dart';
import '../../providers/library_media_detail_preferences_provider.dart';
import '../../providers/library_media_detail_view_state.dart';
import '../../providers/library_notifier.dart';
import '../../providers/library_open_trailer_callback_provider.dart';
import '../../providers/library_playback_callback_provider.dart';
import '../../providers/library_reset_detail_variant_callback_provider.dart';
import 'library_ambient_trailer_host_widget.dart';
import 'library_media_detail_contract_mapper.dart';

/// Feature-level Jellyfin Media Detail container connecting
/// [libraryMediaDetailProvider], live [MediaDetailDisplayPreferences],
/// [ComponentVariantHostWidget] (`ComponentSlotIds.mediaDetail`), and
/// [StandardPosterMediaDetailWidget].
///
/// Handles initial shimmer skeletons, `401` session-expired recovery with a
/// direct CTA to **Settings → Integrations**, offline/error retry panels,
/// non-blocking mutation rollback notices, `capability.player.enabled`-gated
/// playback handoff with post-playback refresh, and a localized fallback notice
/// when no playback callback is wired in headless tests.
final class LibraryMediaDetailContainerWidget extends ConsumerStatefulWidget {
  /// Creates a [LibraryMediaDetailContainerWidget].
  const LibraryMediaDetailContainerWidget({
    required this.target,
    required this.onOpenIntegrations,
    super.key,
  });

  /// Jellyfin movie or series detail target.
  final LibraryDetailTarget target;

  /// Callback navigating to **Settings → Integrations** on `401` expiration.
  final VoidCallback onOpenIntegrations;

  @override
  ConsumerState<LibraryMediaDetailContainerWidget> createState() =>
      _LibraryMediaDetailContainerWidgetState();
}

final class _LibraryMediaDetailContainerWidgetState
    extends ConsumerState<LibraryMediaDetailContainerWidget> {
  bool _showPlaybackComingSoonBanner = false;

  @override
  void didUpdateWidget(covariant LibraryMediaDetailContainerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target && _showPlaybackComingSoonBanner) {
      setState(() {
        _showPlaybackComingSoonBanner = false;
      });
    }
  }

  Future<void> _handleTriggerPlayback(
    MediaPlaybackIntent intent, {
    required Future<void> Function() pauseAmbientTrailer,
    required Future<void> Function() resumeAmbientTrailer,
  }) async {
    await pauseAmbientTrailer();
    final Future<void> Function(MediaPlaybackIntent)? callback = ref.read(
      libraryPlaybackCallbackProvider,
    );
    if (callback != null) {
      await callback(intent);
      if (!mounted) {
        return;
      }
      // Refresh Media Detail and the active Library grid immediately after
      // returning from the video player so progress bars and watched badges
      // reflect the updated Jellyfin state.
      await Future.wait<void>(<Future<void>>[
        ref
            .read(libraryMediaDetailProvider(widget.target).notifier)
            .retryLoadDetail(),
        ref.read(libraryProvider.notifier).retryInitialLoad(),
      ]);
      await resumeAmbientTrailer();
      return;
    }

    // Fallback when no playback adapter is wired in tests or headless shells.
    if (!_showPlaybackComingSoonBanner) {
      setState(() {
        _showPlaybackComingSoonBanner = true;
      });
    }
    await resumeAmbientTrailer();
  }

  @override
  Widget build(BuildContext context) {
    final FeatureLibraryLocalizations localizations =
        FeatureLibraryLocalizations.of(context);
    final LibraryMediaDetailViewState viewState = ref.watch(
      libraryMediaDetailProvider(widget.target),
    );
    final LibraryMediaDetailNotifier notifier = ref.read(
      libraryMediaDetailProvider(widget.target).notifier,
    );
    final MediaDetailDisplayPreferences preferences = ref.watch(
      libraryMediaDetailPreferencesProvider,
    );
    final ComponentVariantDescriptor activeVariant = ref.watch(
      libraryActiveDetailVariantProvider,
    );
    final VoidCallback? resetVariantCallback = ref.watch(
      libraryResetDetailVariantCallbackProvider,
    );
    final ({
      bool isModuleEnabled,
      bool isFiltersEnabled,
      bool isPlayerEnabled,
      bool isDetailTrailersEnabled,
      bool isBackgroundTrailerAutoplayEnabled,
      bool isDetailCreditsEnabled,
    })
    libraryFlags = ref.watch(libraryFeatureFlagsProvider);
    final bool isPlayerEnabled = libraryFlags.isPlayerEnabled;
    final LibraryOpenTrailerCallback? openTrailerCallback = ref.watch(
      libraryOpenTrailerCallbackProvider,
    );

    if (viewState.isLoadingDetail && viewState.detail == null) {
      return MediaDetailSkeletonWidget(
        showEpisodesSkeleton: widget.target.isSeries,
      );
    }

    if (viewState.isAuthExpired && viewState.detail == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(OpenfinSpacing.large),
          child: GlassEmptyStateWidget(
            icon: Icons.lock_clock_outlined,
            title: localizations.libraryDetailSessionExpiredTitle,
            message: localizations.libraryAuthExpiredMessage,
            actionLabel: localizations.libraryDetailSessionExpiredAction,
            onActionPressed: widget.onOpenIntegrations,
          ),
        ),
      );
    }

    if (viewState.detail == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(OpenfinSpacing.large),
          child: GlassEmptyStateWidget(
            icon: Icons.cloud_off_rounded,
            title: localizations.libraryErrorTitle,
            message: localizations.libraryErrorOffline,
            actionLabel: localizations.libraryRetryAction,
            onActionPressed: notifier.retryLoadDetail,
          ),
        ),
      );
    }

    Widget? feedbackBannerWidget;
    if (viewState.mutationError != null) {
      feedbackBannerWidget = GlassNoticeBannerWidget(
        title: localizations.libraryErrorTitle,
        message: localizations.libraryDetailMutationFailed,
        tone: GlassStatusTone.danger,
        dismissLabel: localizations.libraryDetailCloseLabel,
        onDismiss: notifier.dismissMutationError,
      );
    } else if (_showPlaybackComingSoonBanner) {
      feedbackBannerWidget = GlassNoticeBannerWidget(
        title: localizations.libraryDetailPlaybackComingSoon,
        message: localizations.libraryDetailPlaybackComingSoon,
        dismissLabel: localizations.libraryDetailCloseLabel,
        onDismiss: () {
          setState(() {
            _showPlaybackComingSoonBanner = false;
          });
        },
      );
    }

    final JellyfinMediaDetail loadedDetail = viewState.detail!;
    final MediaTrailerSource? resolvedTrailer =
        libraryFlags.isDetailTrailersEnabled ? viewState.resolvedTrailer : null;

    return LibraryAmbientTrailerHostWidget(
      trailer: resolvedTrailer,
      isTrailersCapabilityEnabled: libraryFlags.isDetailTrailersEnabled,
      isAutoplayEnabled: libraryFlags.isBackgroundTrailerAutoplayEnabled,
      builder:
          (
            BuildContext hostContext,
            MediaDetailAmbientHeaderData? ambientHeaderData,
            Future<void> Function() pauseForExternalNavigation,
            Future<void> Function() resumeAfterExternalNavigation,
          ) {
            final VoidCallback? onWatchTrailer =
                libraryFlags.isDetailTrailersEnabled &&
                    resolvedTrailer != null &&
                    openTrailerCallback != null
                ? () {
                    unawaited(() async {
                      await pauseForExternalNavigation();
                      await openTrailerCallback(
                        TrailerPlaybackIntent(
                          mediaTitle: loadedDetail.title,
                          trailer: resolvedTrailer,
                          backdropUrl: loadedDetail.backdropUrl,
                        ),
                      );
                      await resumeAfterExternalNavigation();
                    }());
                  }
                : null;

            final MediaDetailContract contract =
                LibraryMediaDetailContractMapper.mapToContract(
                  state: viewState,
                  preferences: preferences,
                  localizations: localizations,
                  onTriggerPlayback: (MediaPlaybackIntent intent) => unawaited(
                    _handleTriggerPlayback(
                      intent,
                      pauseAmbientTrailer: pauseForExternalNavigation,
                      resumeAmbientTrailer: resumeAfterExternalNavigation,
                    ),
                  ),
                  onToggleFavorite: notifier.toggleFavorite,
                  onTogglePlayed: notifier.togglePlayed,
                  onSelectSeason: notifier.selectSeason,
                  onRetryEpisodes: notifier.retryLoadActiveSeasonEpisodes,
                  onToggleEpisodePlayed: notifier.toggleEpisodePlayed,
                  onToggleSeasonPlayed: notifier.toggleSeasonPlayed,
                  onSelectMediaSource: (String itemId, String mediaSourceId) =>
                      notifier.selectMediaSource(
                        itemId: itemId,
                        mediaSourceId: mediaSourceId,
                      ),
                  isPlayerEnabled: isPlayerEnabled,
                  isCreditsEnabled: libraryFlags.isDetailCreditsEnabled,
                  onWatchTrailer: onWatchTrailer,
                  ambientTrailerHeader: ambientHeaderData,
                  feedbackBannerWidget: feedbackBannerWidget,
                );

            return ComponentVariantHostWidget(
              slotId: ComponentSlotIds.mediaDetail,
              variantId: activeVariant.variantId,
              componentDisplayName: loadedDetail.title,
              isDefaultVariant: activeVariant.isDefault,
              fallbackTitle: localizations.libraryErrorTitle,
              fallbackMessage: localizations.libraryErrorUnexpected,
              retryLabel: localizations.libraryRetryAction,
              resetToDefaultLabel:
                  localizations.libraryDetailResetVariantAction,
              onResetToDefaultPressed: resetVariantCallback,
              builder: (BuildContext variantContext) {
                return switch (activeVariant.variantId) {
                  ComponentVariantIds.detailStandardPoster ||
                  _ => StandardPosterMediaDetailWidget(contract: contract),
                };
              },
            );
          },
    );
  }
}
