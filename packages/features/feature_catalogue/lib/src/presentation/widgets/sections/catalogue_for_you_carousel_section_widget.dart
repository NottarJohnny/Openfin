import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/catalogue_for_you_rail_id.dart';
import '../../../domain/catalogue_recommendation_seed_source.dart';
import '../../../domain/catalogue_tab.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';
import '../../providers/catalogue_active_carousel_variant_provider.dart';
import '../../providers/catalogue_reset_carousel_variant_callback_provider.dart';
import '../../providers/for_you/catalogue_for_you_rail_notifier.dart';
import '../../providers/for_you/catalogue_for_you_rail_state.dart';
import 'catalogue_media_carousel_item_mapper.dart';

/// Reusable parameterized section widget powering all 8 `For You` discovery
/// rails inside `UiSlotIds.catalogueForYouSections`.
///
/// Connects each [CatalogueForYouRailId] to its isolated
/// [catalogueForYouRailProvider] state, collapses cleanly to `0dp` when empty,
/// renders [GlassInlineErrorCardWidget] on isolated errors or auth expiry, and
/// delegates carousel rendering to [ComponentVariantHostWidget]
/// (`ComponentSlotIds.mediaCarousel`) so users can hot-swap live between
/// `ClassicPosterRailCarouselWidget` (`2:3`) and
/// `SpotlightBackdropCarouselWidget` (`16:9`) with zero network reload.
final class CatalogueForYouCarouselSectionWidget extends ConsumerWidget {
  /// Creates a [CatalogueForYouCarouselSectionWidget] for [railId].
  const CatalogueForYouCarouselSectionWidget({
    required this.railId,
    required this.onItemSelected,
    required this.onOpenIntegrations,
    this.onItemSelectedWithOrigin,
    this.onSwitchTab,
    super.key,
  });

  /// Identifier of the `For You` discovery rail rendered by this widget.
  final CatalogueForYouRailId railId;

  /// Callback invoked when the user taps any media card in this rail.
  final ValueChanged<SeerrCatalogueItem> onItemSelected;

  /// Optional callback invoked with both the tapped [SeerrCatalogueItem] and
  /// the card's global screen-space [Rect] for card-to-popup transitions.
  final void Function(SeerrCatalogueItem item, Rect? sourceGlobalRect)?
  onItemSelectedWithOrigin;

  /// Callback deep-linking to **Settings → Integrations** on `401`/`403`.
  final VoidCallback onOpenIntegrations;

  /// Optional callback switching to `Movies` or `Series` when tapping **See All**.
  final ValueChanged<CatalogueTab>? onSwitchTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureCatalogueLocalizations localizations =
        FeatureCatalogueLocalizations.of(context);
    final CatalogueForYouRailState railState = ref.watch(
      catalogueForYouRailProvider(railId),
    );
    final CatalogueForYouRailNotifier railNotifier = ref.read(
      catalogueForYouRailProvider(railId).notifier,
    );
    final ComponentVariantDescriptor activeVariant = ref.watch(
      catalogueActiveCarouselVariantProvider,
    );
    final VoidCallback? resetCarouselVariantCallback = ref.watch(
      catalogueResetCarouselVariantCallbackProvider,
    );

    if (railState.shouldHideWhenEmpty) {
      return const SizedBox.shrink();
    }

    final String sectionTitle = _resolveSectionTitle(
      railId: railId,
      railState: railState,
      localizations: localizations,
    );

    if (railState.error != null && railState.items.isEmpty) {
      return Padding(
        key: ValueKey<String>('catalogue_for_you_rail_error_${railId.name}'),
        padding: const EdgeInsets.only(bottom: OpenfinSpacing.medium),
        child: GlassInlineErrorCardWidget(
          title: sectionTitle,
          message: railState.isAuthExpired
              ? localizations.catalogueForYouRailAuthExpiredMessage
              : localizations.catalogueForYouRailErrorMessage,
          retryLabel: localizations.catalogueRetryAction,
          onRetry: railNotifier.retry,
          secondaryActionLabel: railState.isAuthExpired
              ? localizations.catalogueForYouOpenSettingsAction
              : null,
          onSecondaryAction: railState.isAuthExpired
              ? onOpenIntegrations
              : null,
          tone: railState.isAuthExpired
              ? GlassStatusTone.warning
              : GlassStatusTone.danger,
          icon: railState.isAuthExpired
              ? Icons.lock_clock_outlined
              : Icons.cloud_off_rounded,
        ),
      );
    }

    final Map<String, SeerrCatalogueItem> itemsByKey =
        <String, SeerrCatalogueItem>{
          for (final SeerrCatalogueItem item in railState.items)
            item.compositeKey: item,
        };
    final List<MediaCarouselItemData> carouselItems =
        CatalogueMediaCarouselItemMapper.mapList(
          items: railState.items,
          localizations: localizations,
        );
    final CatalogueTab? seeAllTab = railId.seeAllTab;

    final MediaCarouselContract contract = MediaCarouselContract(
      sectionTitle: sectionTitle,
      items: carouselItems,
      isLoading: railState.isLoadingInitial && railState.items.isEmpty,
      emptyTitle: localizations.catalogueEmptyDiscoveryTitle,
      emptyMessage: localizations.catalogueEmptyDiscoveryMessage,
      scrollStorageId: railId.scrollStorageId,
      seeAllLabel: seeAllTab != null && onSwitchTab != null
          ? localizations.catalogueForYouSeeAllAction
          : null,
      onSeeAllPressed: seeAllTab != null && onSwitchTab != null
          ? () => onSwitchTab!(seeAllTab)
          : null,
      onItemSelected: (MediaCarouselItemData selectedData) {
        final SeerrCatalogueItem? domainItem = itemsByKey[selectedData.id];
        if (domainItem != null) {
          onItemSelected(domainItem);
        }
      },
      onItemSelectedWithOrigin: onItemSelectedWithOrigin != null
          ? (MediaCarouselItemData selectedData, Rect? sourceGlobalRect) {
              final SeerrCatalogueItem? domainItem =
                  itemsByKey[selectedData.id];
              if (domainItem != null) {
                onItemSelectedWithOrigin!(domainItem, sourceGlobalRect);
              }
            }
          : null,
      onEndReached: railState.hasMore ? railNotifier.loadNextPage : null,
    );

    return Padding(
      key: ValueKey<String>('catalogue_for_you_rail_${railId.name}'),
      padding: const EdgeInsets.only(bottom: OpenfinSpacing.medium),
      child: ComponentVariantHostWidget(
        slotId: ComponentSlotIds.mediaCarousel,
        variantId: activeVariant.variantId,
        componentDisplayName: sectionTitle,
        isDefaultVariant: activeVariant.isDefault,
        fallbackTitle: localizations.catalogueErrorTitle,
        fallbackMessage: localizations.catalogueForYouRailErrorMessage,
        retryLabel: localizations.catalogueRetryAction,
        resetToDefaultLabel:
            localizations.catalogueForYouResetCarouselVariantAction,
        onResetToDefaultPressed: resetCarouselVariantCallback,
        builder: (BuildContext variantContext) {
          return switch (activeVariant.variantId) {
            ComponentVariantIds.carouselSpotlightBackdrop =>
              SpotlightBackdropCarouselWidget(contract: contract),
            ComponentVariantIds.carouselClassicPosterRail ||
            _ => ClassicPosterRailCarouselWidget(contract: contract),
          };
        },
      ),
    );
  }

  String _resolveSectionTitle({
    required CatalogueForYouRailId railId,
    required CatalogueForYouRailState railState,
    required FeatureCatalogueLocalizations localizations,
  }) {
    return switch (railId) {
      CatalogueForYouRailId.trending =>
        localizations.catalogueForYouTrendingTitle,
      CatalogueForYouRailId.recommendations => _resolveRecommendationsTitle(
        railState: railState,
        localizations: localizations,
      ),
      CatalogueForYouRailId.watchlist =>
        localizations.catalogueForYouWatchlistTitle,
      CatalogueForYouRailId.recentRequests =>
        localizations.catalogueForYouRecentRequestsTitle,
      CatalogueForYouRailId.popularMovies =>
        localizations.catalogueForYouPopularMoviesTitle,
      CatalogueForYouRailId.popularSeries =>
        localizations.catalogueForYouPopularSeriesTitle,
      CatalogueForYouRailId.upcomingMovies =>
        localizations.catalogueForYouUpcomingMoviesTitle,
      CatalogueForYouRailId.upcomingSeries =>
        localizations.catalogueForYouUpcomingSeriesTitle,
    };
  }

  String _resolveRecommendationsTitle({
    required CatalogueForYouRailState railState,
    required FeatureCatalogueLocalizations localizations,
  }) {
    final String? seedTitle = railState.recommendationSeedTitle;
    final CatalogueRecommendationSeedSource? source =
        railState.recommendationSeedSource;
    if (seedTitle != null && seedTitle.trim().isNotEmpty && source != null) {
      return switch (source) {
        CatalogueRecommendationSeedSource.jellyfin =>
          localizations.catalogueForYouRecommendedWatchedTitle(seedTitle),
        CatalogueRecommendationSeedSource.seerrRequest =>
          localizations.catalogueForYouRecommendedRequestedTitle(seedTitle),
      };
    }
    return localizations.catalogueTabForYou;
  }
}
