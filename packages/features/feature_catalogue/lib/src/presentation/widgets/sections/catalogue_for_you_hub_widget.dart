import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';
import '../../../module/catalogue_module_manifest.dart';
import '../../providers/catalogue_feed_view_state.dart';
import '../../providers/catalogue_slot_entries_provider.dart';
import 'catalogue_trending_section_widget.dart';

/// Extensible **For You** discovery hub hosting
/// `UiSlotIds.catalogueForYouSections`.
///
/// Renders Seerr Trending (`CatalogueModuleManifest.trendingSectionId`) by
/// default when `section.catalogue.trending` is enabled, supports additional
/// injected sections from [catalogueSlotEntriesProvider], and shows a localized
/// empty-hub Glass card with a link to **Settings → Modules & Feature Flags**
/// when all hub sections are disabled.
final class CatalogueForYouHubWidget extends ConsumerWidget {
  /// Creates a [CatalogueForYouHubWidget].
  const CatalogueForYouHubWidget({
    required this.isTrendingEnabled,
    required this.feed,
    required this.selectedItemKey,
    required this.onItemSelected,
    required this.onLoadNextPage,
    required this.onRetryNextPage,
    required this.onRefresh,
    required this.onRetryInitial,
    required this.onOpenIntegrations,
    required this.onOpenModulesSettings,
    this.scrollController,
    super.key,
  });

  /// Live state of `section.catalogue.trending`.
  final bool isTrendingEnabled;

  /// Active paginated feed state for Seerr Trending.
  final CatalogueFeedViewState feed;

  /// Composite key of the currently inspected item, if any.
  final String? selectedItemKey;

  /// Callback invoked when the user selects a media item.
  final ValueChanged<SeerrCatalogueItem> onItemSelected;

  /// Callback loading the next trending page.
  final VoidCallback onLoadNextPage;

  /// Callback retrying a failed pagination page.
  final VoidCallback onRetryNextPage;

  /// Pull-to-refresh callback.
  final Future<void> Function() onRefresh;

  /// Callback retrying a failed initial load.
  final VoidCallback onRetryInitial;

  /// Callback deep-linking to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  /// Callback deep-linking to **Settings → Modules & Feature Flags**.
  final VoidCallback onOpenModulesSettings;

  /// Optional scroll controller preserving scroll offset.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );
    final List<GlassSlotEntry> externalEntries = ref.watch(
      catalogueSlotEntriesProvider(UiSlotIds.catalogueForYouSections),
    );
    final double dockInset = context.openfinDockBottomInset;

    if (!isTrendingEnabled && externalEntries.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.only(bottom: dockInset),
        child: GlassEmptyStateWidget(
          key: const ValueKey<String>('catalogue_for_you_empty_hub'),
          icon: Icons.dashboard_customize_outlined,
          title: l10n.catalogueForYouEmptyTitle,
          message: l10n.catalogueForYouEmptyMessage,
          actionLabel: l10n.catalogueOpenModulesSettingsAction,
          onActionPressed: onOpenModulesSettings,
        ),
      );
    }

    if (isTrendingEnabled && externalEntries.isEmpty) {
      return ModuleErrorBoundaryWidget(
        moduleId: CatalogueModuleManifest.trendingSectionId,
        moduleName: l10n.catalogueForYouTrendingTitle,
        fallbackTitle: l10n.catalogueErrorTitle,
        fallbackMessage: l10n.catalogueErrorUnexpected,
        retryLabel: l10n.catalogueRetryAction,
        builder: (BuildContext boundaryContext) {
          return CatalogueTrendingSectionWidget(
            feed: feed,
            selectedItemKey: selectedItemKey,
            onItemSelected: onItemSelected,
            onLoadNextPage: onLoadNextPage,
            onRetryNextPage: onRetryNextPage,
            onRefresh: onRefresh,
            onRetryInitial: onRetryInitial,
            onOpenIntegrations: onOpenIntegrations,
            scrollController: scrollController,
          );
        },
      );
    }

    final List<GlassSlotEntry> combinedEntries = <GlassSlotEntry>[
      ...externalEntries,
      if (isTrendingEnabled)
        GlassSlotEntry(
          id: CatalogueModuleManifest.trendingSectionId,
          priority: 10,
          title: l10n.catalogueForYouTrendingTitle,
          builder: (BuildContext entryContext) {
            return SizedBox(
              height: MediaQuery.sizeOf(entryContext).height * 0.65,
              child: CatalogueTrendingSectionWidget(
                feed: feed,
                selectedItemKey: selectedItemKey,
                onItemSelected: onItemSelected,
                onLoadNextPage: onLoadNextPage,
                onRetryNextPage: onRetryNextPage,
                onRefresh: onRefresh,
                onRetryInitial: onRetryInitial,
                onOpenIntegrations: onOpenIntegrations,
              ),
            );
          },
        ),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.extraSmall,
        OpenfinSpacing.medium,
        dockInset,
      ),
      child: GlassSlotHostWidget(
        slotId: UiSlotIds.catalogueForYouSections,
        entries: combinedEntries,
        errorFallbackTitle: l10n.catalogueErrorTitle,
        errorFallbackMessage: l10n.catalogueErrorUnexpected,
        errorRetryLabel: l10n.catalogueRetryAction,
      ),
    );
  }
}
