import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/catalogue_tab.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Localized Catalogue adapter wrapping [GlassBrowseTopControlBarWidget] with
/// Catalogue's 3-way tab options (`Movies`, `Series`, `For You`), contextual
/// disabled Filter tooltips, and localized search hints.
final class CatalogueTopControlBarWidget extends StatelessWidget {
  /// Creates a [CatalogueTopControlBarWidget].
  const CatalogueTopControlBarWidget({
    required this.activeTab,
    required this.searchController,
    required this.isSearchActive,
    required this.isFiltersFeatureEnabled,
    required this.canUseDiscoveryFilters,
    required this.activeFilterCount,
    required this.onTabSelected,
    required this.onSearchChanged,
    required this.onSearchClear,
    required this.onOpenFilters,
    this.isRefreshing = false,
    this.onRefresh,
    this.isBackInterceptEnabled = true,
    super.key,
  });

  /// Currently active Catalogue tab.
  final CatalogueTab activeTab;

  /// Controller for the search input field.
  final TextEditingController searchController;

  /// Whether a non-empty search query is currently active.
  final bool isSearchActive;

  /// Live state of `section.catalogue.filters`. When `false`, the Filter
  /// button is hidden immediately.
  final bool isFiltersFeatureEnabled;

  /// Whether discovery filters apply in the current context (`Movies` or
  /// `Series` tab with no active text search).
  final bool canUseDiscoveryFilters;

  /// Count of active non-default sort/filter criteria displayed on the badge.
  final int activeFilterCount;

  /// Callback invoked when the user selects a tab.
  final ValueChanged<CatalogueTab> onTabSelected;

  /// Callback invoked as the user types in the search bar.
  final ValueChanged<String> onSearchChanged;

  /// Callback invoked when the user clears the search bar.
  final VoidCallback onSearchClear;

  /// Callback invoked when the user taps the enabled Filter button.
  final VoidCallback onOpenFilters;

  /// Displays a loading spinner inside the TV Refresh button while `true`.
  final bool isRefreshing;

  /// Optional callback invoked when the user triggers the D-Pad Refresh action.
  final VoidCallback? onRefresh;

  /// Whether system `BACK` may collapse an active search field.
  ///
  /// Disabled while a Media Detail pane is open on the same route so pressing
  /// `BACK` dismisses only Media Detail and preserves the active search query.
  final bool isBackInterceptEnabled;

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );
    final String disabledFilterTooltip = isSearchActive
        ? l10n.catalogueFilterDisabledDuringSearchTooltip
        : l10n.catalogueFilterDisabledOnForYouTooltip;

    return GlassBrowseTopControlBarWidget<CatalogueTab>(
      selectedTab: activeTab,
      onTabSelected: onTabSelected,
      searchController: searchController,
      isSearchActive: isSearchActive,
      searchHintText: l10n.catalogueSearchHint,
      searchClearTooltip: l10n.catalogueSearchClearTooltip,
      onSearchChanged: onSearchChanged,
      onSearchClear: onSearchClear,
      isFiltersVisible: isFiltersFeatureEnabled,
      isFiltersEnabled: canUseDiscoveryFilters,
      activeFilterCount: activeFilterCount,
      filterTooltip: l10n.catalogueFilterButtonTooltip,
      filterDisabledTooltip: disabledFilterTooltip,
      onOpenFilters: onOpenFilters,
      filterButtonKey: const ValueKey<String>('catalogue_filter_button'),
      isRefreshVisible: context.isTvFormFactor && onRefresh != null,
      isRefreshing: isRefreshing,
      refreshTooltip: l10n.catalogueRefreshTooltip,
      onRefresh: onRefresh,
      refreshButtonKey: const ValueKey<String>('catalogue_refresh_button'),
      searchToggleButtonKey: const ValueKey<String>(
        'catalogue_search_toggle_button',
      ),
      searchFieldKey: const ValueKey<String>('catalogue_search_field'),
      isBackInterceptEnabled: isBackInterceptEnabled,
      tabOptions: <GlassSegmentedOption<CatalogueTab>>[
        GlassSegmentedOption<CatalogueTab>(
          value: CatalogueTab.movies,
          label: l10n.catalogueTabMovies,
          icon: Icons.movie_outlined,
          selectedIcon: Icons.movie_rounded,
          itemKey: const ValueKey<String>('catalogue_tab_movies'),
        ),
        GlassSegmentedOption<CatalogueTab>(
          value: CatalogueTab.series,
          label: l10n.catalogueTabSeries,
          icon: Icons.tv_outlined,
          selectedIcon: Icons.tv_rounded,
          itemKey: const ValueKey<String>('catalogue_tab_series'),
        ),
        GlassSegmentedOption<CatalogueTab>(
          value: CatalogueTab.forYou,
          label: l10n.catalogueTabForYou,
          icon: Icons.auto_awesome_outlined,
          selectedIcon: Icons.auto_awesome_rounded,
          itemKey: const ValueKey<String>('catalogue_tab_for_you'),
        ),
      ],
    );
  }
}
