import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/catalogue_default_season_resolver.dart';
import '../../../domain/catalogue_detail_target.dart';
import '../../../domain/catalogue_feature_flags_state.dart';
import '../../../domain/seerr_request_dialog_selection.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';
import '../../../module/catalogue_module_manifest.dart';
import '../../providers/catalogue_active_detail_variant_provider.dart';
import '../../providers/catalogue_feature_flags_provider.dart';
import '../../providers/catalogue_media_detail_notifier.dart';
import '../../providers/catalogue_media_detail_preferences_provider.dart';
import '../../providers/catalogue_media_detail_view_state.dart';
import '../../providers/catalogue_open_on_jellyfin_callback_provider.dart';
import '../../providers/catalogue_open_trailer_callback_provider.dart';
import '../../providers/catalogue_reset_detail_variant_callback_provider.dart';
import '../../providers/catalogue_seerr_session_provider.dart';
import '../../providers/catalogue_seerr_session_state.dart';
import '../../providers/catalogue_slot_entries_provider.dart';
import 'catalogue_ambient_trailer_host_widget.dart';
import 'catalogue_media_detail_contract_mapper.dart';
import 'seerr_admin_remove_media_dialog_widget.dart';
import 'seerr_request_media_dialog_widget.dart';
import 'seerr_user_removal_issue_dialog_widget.dart';

/// Feature-level Seerr Catalogue Media Detail container connecting
/// [catalogueMediaDetailProvider], live [MediaDetailDisplayPreferences],
/// `UiSlotIds.mediaDetailActions` ([GlassSlotHostWidget]),
/// [ComponentVariantHostWidget] (`ComponentSlotIds.mediaDetail`), and
/// [StandardPosterMediaDetailWidget].
///
/// Orchestrates Glass dialogs for Seerr Requests (with `403` default-profile
/// fallback), pending request cancellation, and Admin vs Standard adaptive
/// media removal / removal-request issues.
final class CatalogueMediaDetailContainerWidget extends ConsumerStatefulWidget {
  /// Creates a [CatalogueMediaDetailContainerWidget].
  const CatalogueMediaDetailContainerWidget({
    required this.target,
    required this.onOpenIntegrations,
    super.key,
  });

  /// Seerr movie or TV series detail target.
  final CatalogueDetailTarget target;

  /// Callback navigating to **Settings → Integrations** on `401` expiration.
  final VoidCallback onOpenIntegrations;

  @override
  ConsumerState<CatalogueMediaDetailContainerWidget> createState() =>
      _CatalogueMediaDetailContainerWidgetState();
}

final class _CatalogueMediaDetailContainerWidgetState
    extends ConsumerState<CatalogueMediaDetailContainerWidget> {
  Future<void> _handleOpenRequestDialog({List<int>? preselectedSeasons}) async {
    final CatalogueMediaDetailViewState viewState = ref.read(
      catalogueMediaDetailProvider(widget.target),
    );
    final SeerrMediaDetail? detail = viewState.detail;
    if (detail == null) {
      return;
    }

    final CatalogueSeerrSessionState session = ref.read(
      catalogueSeerrSessionProvider,
    );
    final CatalogueMediaDetailNotifier notifier = ref.read(
      catalogueMediaDetailProvider(widget.target).notifier,
    );
    final List<SeerrSeasonSummary> orderedSeasons =
        CatalogueDefaultSeasonResolver.sortSeasons(detail.seasons);
    final List<int> defaultSeasons =
        preselectedSeasons ??
        (detail.unrequestedSeasonNumbers.isNotEmpty
            ? detail.unrequestedSeasonNumbers
            : <int>[
                for (final SeerrSeasonSummary season in orderedSeasons)
                  if (!season.isSpecials) season.seasonNumber,
              ]);

    final bool canRequest4k = detail.isSeries
        ? SeerrPermissionFlags.canRequest4kTv(session.userPermissions)
        : SeerrPermissionFlags.canRequest4kMovie(session.userPermissions);

    final SeerrRequestDialogSelection? selection =
        await SeerrRequestMediaDialogWidget.show(
          context: context,
          title: detail.title,
          isSeries: detail.isSeries,
          canRequest4k: canRequest4k,
          seasons: orderedSeasons,
          initialSelectedSeasons: defaultSeasons,
          onLoadArrServers: notifier.fetchArrServers,
        );

    if (!mounted || selection == null) {
      return;
    }

    await notifier.submitMediaRequest(
      is4k: selection.is4k,
      serverId: selection.serverId,
      profileId: selection.profileId,
      rootFolder: selection.rootFolder,
      seasons: selection.seasons,
    );
  }

  Future<void> _handleCancelPendingRequest(int requestId) async {
    final CatalogueMediaDetailViewState viewState = ref.read(
      catalogueMediaDetailProvider(widget.target),
    );
    final SeerrMediaDetail? detail = viewState.detail;
    if (detail == null) {
      return;
    }

    final FeatureCatalogueLocalizations localizations =
        FeatureCatalogueLocalizations.of(context);
    final bool confirmed = await GlassConfirmationDialogWidget.show(
      context: context,
      title: localizations.catalogueDetailCancelRequestTitle,
      message: localizations.catalogueDetailCancelRequestMessage(detail.title),
      confirmLabel: localizations.catalogueDetailCancelRequestConfirm,
      cancelLabel: localizations.catalogueDetailRequestCancel,
      icon: Icons.cancel_outlined,
    );

    if (!mounted || !confirmed) {
      return;
    }

    await ref
        .read(catalogueMediaDetailProvider(widget.target).notifier)
        .cancelPendingRequest(requestId);
  }

  Future<void> _handleRemoveMedia() async {
    final CatalogueMediaDetailViewState viewState = ref.read(
      catalogueMediaDetailProvider(widget.target),
    );
    final SeerrMediaDetail? detail = viewState.detail;
    if (detail == null) {
      return;
    }

    final CatalogueSeerrSessionState session = ref.read(
      catalogueSeerrSessionProvider,
    );
    final CatalogueMediaDetailNotifier notifier = ref.read(
      catalogueMediaDetailProvider(widget.target).notifier,
    );

    // Adaptive removal branching:
    // - Admin / Manage Requests -> direct media deletion (+ optional files).
    // - Standard user -> pre-filled "Removal request" Seerr issue.
    if (session.canDirectRemoveMedia) {
      final ({bool confirmed, bool deleteFiles}) decision =
          await SeerrAdminRemoveMediaDialogWidget.show(
            context: context,
            title: detail.title,
          );
      if (!mounted || !decision.confirmed) {
        return;
      }
      await notifier.deleteMedia(deleteFiles: decision.deleteFiles);
      return;
    }

    final String? issueMessage = await SeerrUserRemovalIssueDialogWidget.show(
      context: context,
      title: detail.title,
    );
    if (!mounted || issueMessage == null) {
      return;
    }
    await notifier.submitRemovalIssue(message: issueMessage);
  }

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations localizations =
        FeatureCatalogueLocalizations.of(context);
    final CatalogueMediaDetailViewState viewState = ref.watch(
      catalogueMediaDetailProvider(widget.target),
    );
    final CatalogueMediaDetailNotifier notifier = ref.read(
      catalogueMediaDetailProvider(widget.target).notifier,
    );
    final CatalogueSeerrSessionState session = ref.watch(
      catalogueSeerrSessionProvider,
    );
    final CatalogueFeatureFlagsState flags = ref.watch(
      catalogueFeatureFlagsProvider,
    );
    final MediaDetailDisplayPreferences preferences = ref.watch(
      catalogueMediaDetailPreferencesProvider,
    );
    final ComponentVariantDescriptor activeVariant = ref.watch(
      catalogueActiveDetailVariantProvider,
    );
    final VoidCallback? resetVariantCallback = ref.watch(
      catalogueResetDetailVariantCallbackProvider,
    );
    final ValueChanged<JellyfinCrossLinkMatch>? openOnJellyfinCallback = ref
        .watch(catalogueOpenOnJellyfinCallbackProvider);
    final CatalogueOpenTrailerCallback? openTrailerCallback = ref.watch(
      catalogueOpenTrailerCallbackProvider,
    );
    final List<GlassSlotEntry> externalActionEntries = ref.watch(
      catalogueSlotEntriesProvider(UiSlotIds.mediaDetailActions),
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
            title: localizations.catalogueDetailSessionExpiredTitle,
            message: localizations.catalogueErrorUnauthorized,
            actionLabel: localizations.catalogueDetailSessionExpiredAction,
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
            title: localizations.catalogueErrorTitle,
            message: localizations.catalogueErrorOffline,
            actionLabel: localizations.catalogueRetryAction,
            onActionPressed: notifier.retryLoadDetail,
          ),
        ),
      );
    }

    // Build cross-module `UiSlotIds.mediaDetailActions` entries (isolated via
    // `GlassSlotHostWidget` -> `ModuleErrorBoundaryWidget`).
    final JellyfinCrossLinkMatch? matchedJellyfin =
        flags.isJellyfinCrossLinkEnabled
        ? viewState.jellyfinCrossLinkMatch
        : null;
    final List<GlassSlotEntry> actionSlotEntries = <GlassSlotEntry>[
      if (matchedJellyfin != null && openOnJellyfinCallback != null)
        GlassSlotEntry(
          id: CatalogueModuleManifest.jellyfinCrossLinkSectionId,
          title: localizations.catalogueDetailActionOpenOnJellyfin,
          priority: 10,
          builder: (BuildContext slotContext) {
            return GlassActionButtonWidget(
              label: localizations.catalogueDetailActionOpenOnJellyfin,
              icon: Icons.open_in_new_rounded,
              onPressed: () => openOnJellyfinCallback(matchedJellyfin),
            );
          },
        ),
      ...externalActionEntries,
    ];

    final List<Widget> trailingSlotActionWidgets = actionSlotEntries.isNotEmpty
        ? <Widget>[
            GlassSlotHostWidget(
              slotId: UiSlotIds.mediaDetailActions,
              entries: actionSlotEntries,
              errorFallbackTitle: localizations.catalogueErrorTitle,
              errorFallbackMessage: localizations.catalogueErrorUnexpected,
              errorRetryLabel: localizations.catalogueRetryAction,
            ),
          ]
        : const <Widget>[];

    Widget? feedbackBannerWidget;
    final OpenfinError? actionError = viewState.actionError;
    if (actionError != null) {
      final String message = switch (actionError.code) {
        OpenfinErrorCodes.seerrInsufficientPermissions =>
          localizations.catalogueDetailPermissionDenied,
        OpenfinErrorCodes.seerrSessionExpired =>
          localizations.catalogueErrorUnauthorized,
        _ => localizations.catalogueDetailActionError,
      };
      feedbackBannerWidget = GlassNoticeBannerWidget(
        title: localizations.catalogueErrorTitle,
        message: message,
        tone: GlassStatusTone.danger,
        dismissLabel: localizations.catalogueDetailCloseLabel,
        onDismiss: notifier.dismissFeedbackNotice,
      );
    } else if (viewState.actionSuccessKey != null) {
      final String successMessage = switch (viewState.actionSuccessKey) {
        'request' => localizations.catalogueDetailRequestSuccess,
        'cancel' => localizations.catalogueDetailCancelRequestSuccess,
        'admin_remove' => localizations.catalogueDetailAdminRemoveSuccess,
        'user_removal' => localizations.catalogueDetailUserRemovalSuccess,
        'watchlist_added' => localizations.catalogueDetailWishlistAddedSuccess,
        'watchlist_removed' =>
          localizations.catalogueDetailWishlistRemovedSuccess,
        _ => localizations.catalogueDetailRequestSuccess,
      };
      feedbackBannerWidget = GlassNoticeBannerWidget(
        title: successMessage,
        message: successMessage,
        tone: GlassStatusTone.positive,
        dismissLabel: localizations.catalogueDetailCloseLabel,
        onDismiss: notifier.dismissFeedbackNotice,
      );
    }

    final SeerrMediaDetail loadedDetail = viewState.detail!;
    final String activeLocaleCode = Localizations.localeOf(
      context,
    ).languageCode;
    final MediaTrailerSource? prioritizedTrailer = flags.isDetailTrailersEnabled
        ? SeerrTrailerPrioritizer.selectPrimaryTrailer(
            candidates: loadedDetail.trailers,
            preferredLanguageCode: activeLocaleCode,
          )
        : null;

    return CatalogueAmbientTrailerHostWidget(
      trailer: prioritizedTrailer,
      isTrailersCapabilityEnabled: flags.isDetailTrailersEnabled,
      isAutoplayEnabled: flags.isBackgroundTrailerAutoplayEnabled,
      builder:
          (
            BuildContext hostContext,
            MediaDetailAmbientHeaderData? ambientHeaderData,
            Future<void> Function() pauseForExternalNavigation,
            Future<void> Function() resumeAfterExternalNavigation,
          ) {
            final VoidCallback? onWatchTrailer =
                flags.isDetailTrailersEnabled &&
                    prioritizedTrailer != null &&
                    openTrailerCallback != null
                ? () {
                    unawaited(() async {
                      await pauseForExternalNavigation();
                      await openTrailerCallback(
                        TrailerPlaybackIntent(
                          mediaTitle: loadedDetail.title,
                          trailer: prioritizedTrailer,
                          backdropUrl: loadedDetail.backdropUrl,
                        ),
                      );
                      await resumeAfterExternalNavigation();
                    }());
                  }
                : null;

            final MediaDetailContract contract =
                CatalogueMediaDetailContractMapper.mapToContract(
                  state: viewState,
                  preferences: preferences,
                  session: session,
                  localizations: localizations,
                  onRequestMedia: _handleOpenRequestDialog,
                  onRequestSpecificSeasons: (List<int> seasons) =>
                      _handleOpenRequestDialog(preselectedSeasons: seasons),
                  onCancelPendingRequest: _handleCancelPendingRequest,
                  onRemoveMedia: _handleRemoveMedia,
                  onSelectSeason: notifier.selectSeason,
                  onRetryEpisodes: notifier.retryLoadActiveSeasonEpisodes,
                  onToggleWatchlist: notifier.toggleWatchlist,
                  isCreditsEnabled: flags.isDetailCreditsEnabled,
                  onWatchTrailer: onWatchTrailer,
                  ambientTrailerHeader: ambientHeaderData,
                  onOpenOnJellyfin: flags.isJellyfinCrossLinkEnabled
                      ? openOnJellyfinCallback
                      : null,
                  trailingSlotActionWidgets: trailingSlotActionWidgets,
                  feedbackBannerWidget: feedbackBannerWidget,
                );

            return ComponentVariantHostWidget(
              slotId: ComponentSlotIds.mediaDetail,
              variantId: activeVariant.variantId,
              componentDisplayName: loadedDetail.title,
              isDefaultVariant: activeVariant.isDefault,
              fallbackTitle: localizations.catalogueErrorTitle,
              fallbackMessage: localizations.catalogueErrorUnexpected,
              retryLabel: localizations.catalogueRetryAction,
              resetToDefaultLabel:
                  localizations.catalogueDetailResetVariantAction,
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
