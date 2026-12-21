import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/library_tab.dart';
import '../../../l10n/generated/feature_library_localizations.dart';

/// Localized Library adapter wrapping [GlassBrowseTopControlBarWidget] with
/// Library's 2-way pill tab switcher (`Movies` / `Series`, active-tab-only
/// label), feature-flagged circular Filter button (always enabled alongside
/// search when `section.library.filters` is ON), and expandable debounced
/// Search field.
final class LibraryTopControlBarWidget extends StatelessWidget {
  /// Creates a [LibraryTopControlBarWidget].
  const LibraryTopControlBarWidget({
    required this.activeTab,
    required this.searchController,
    required this.isSearchActive,
    required this.isFiltersFeatureEnabled,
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

  /// Currently active Library tab (`movies` or `series`).
  final LibraryTab activeTab;

  /// Controller for the shared expandable search input field.
  final TextEditingController searchController;

  /// Whether a non-empty search query is currently active.
  final bool isSearchActive;

  /// Live state of `section.library.filters`. When `false`, the Filter button
  /// is hidden immediately.
  final bool isFiltersFeatureEnabled;

  /// Count of active non-default sort/filter/scope criteria for the active tab.
  final int activeFilterCount;

  /// Callback invoked when the user selects a tab.
  final ValueChanged<LibraryTab> onTabSelected;

  /// Callback invoked as the user types in the search bar.
  final ValueChanged<String> onSearchChanged;

  /// Callback invoked when the user clears or collapses an active search.
  final VoidCallback onSearchClear;

  /// Callback invoked when the user taps the Filter button.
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
    final FeatureLibraryLocalizations l10n = FeatureLibraryLocalizations.of(
      context,
    );

    return GlassBrowseTopControlBarWidget<LibraryTab>(
      selectedTab: activeTab,
      onTabSelected: onTabSelected,
      searchController: searchController,
      isSearchActive: isSearchActive,
      searchHintText: l10n.librarySearchHint,
      searchClearTooltip: l10n.librarySearchClearTooltip,
      onSearchChanged: onSearchChanged,
      onSearchClear: onSearchClear,
      isFiltersVisible: isFiltersFeatureEnabled,
      activeFilterCount: activeFilterCount,
      filterTooltip: l10n.libraryFilterButtonTooltip,
      onOpenFilters: onOpenFilters,
      filterButtonKey: const ValueKey<String>('library_filter_button'),
      isRefreshVisible: context.isTvFormFactor && onRefresh != null,
      isRefreshing: isRefreshing,
      refreshTooltip: l10n.libraryRefreshTooltip,
      onRefresh: onRefresh,
      refreshButtonKey: const ValueKey<String>('library_refresh_button'),
      searchToggleButtonKey: const ValueKey<String>(
        'library_search_toggle_button',
      ),
      searchFieldKey: const ValueKey<String>('library_search_field'),
      isBackInterceptEnabled: isBackInterceptEnabled,
      tabOptions: <GlassSegmentedOption<LibraryTab>>[
        GlassSegmentedOption<LibraryTab>(
          value: LibraryTab.movies,
          label: l10n.libraryTabMovies,
          icon: Icons.movie_outlined,
          selectedIcon: Icons.movie_rounded,
          itemKey: const ValueKey<String>('library_tab_movies'),
        ),
        GlassSegmentedOption<LibraryTab>(
          value: LibraryTab.series,
          label: l10n.libraryTabSeries,
          icon: Icons.tv_outlined,
          selectedIcon: Icons.tv_rounded,
          itemKey: const ValueKey<String>('library_tab_series'),
        ),
      ],
    );
  }
}
