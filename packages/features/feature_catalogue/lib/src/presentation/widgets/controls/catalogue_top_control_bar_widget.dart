import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/catalogue_tab.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Top Control Bar for the Catalogue browse pane combining:
/// - 3-way segmented selector (`Movies`, `Series`, `For You`),
/// - debounced search bar with one-tap clear, and
/// - feature-flagged Filter trigger button with active-filter count badge.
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

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );
    final String disabledFilterTooltip = isSearchActive
        ? l10n.catalogueFilterDisabledDuringSearchTooltip
        : l10n.catalogueFilterDisabledOnForYouTooltip;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.small,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: GlassSegmentedControlWidget<CatalogueTab>(
              selectedValue: activeTab,
              onValueChanged: onTabSelected,
              isPill: true,
              expandItems: false,
              options: <GlassSegmentedOption<CatalogueTab>>[
                GlassSegmentedOption<CatalogueTab>(
                  value: CatalogueTab.movies,
                  label: l10n.catalogueTabMovies,
                  icon: Icons.movie_outlined,
                ),
                GlassSegmentedOption<CatalogueTab>(
                  value: CatalogueTab.series,
                  label: l10n.catalogueTabSeries,
                  icon: Icons.tv_outlined,
                ),
                GlassSegmentedOption<CatalogueTab>(
                  value: CatalogueTab.forYou,
                  label: l10n.catalogueTabForYou,
                  icon: Icons.auto_awesome_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: OpenfinSpacing.small),
          Row(
            children: <Widget>[
              Expanded(
                child: GlassSearchFieldWidget(
                  controller: searchController,
                  hintText: l10n.catalogueSearchHint,
                  clearTooltip: l10n.catalogueSearchClearTooltip,
                  onChanged: onSearchChanged,
                  onClear: onSearchClear,
                ),
              ),
              if (isFiltersFeatureEnabled) ...<Widget>[
                const SizedBox(width: OpenfinSpacing.small),
                GlassIconBadgeButtonWidget(
                  key: const ValueKey<String>('catalogue_filter_button'),
                  icon: Icons.tune_rounded,
                  label: l10n.catalogueFilterButtonLabel,
                  tooltip: l10n.catalogueFilterButtonTooltip,
                  disabledTooltip: disabledFilterTooltip,
                  badgeCount: canUseDiscoveryFilters ? activeFilterCount : 0,
                  enabled: canUseDiscoveryFilters,
                  onPressed: canUseDiscoveryFilters ? onOpenFilters : null,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
