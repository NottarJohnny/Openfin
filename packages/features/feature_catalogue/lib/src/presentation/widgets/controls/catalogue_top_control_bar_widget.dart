import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/catalogue_tab.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Unified single-row Top Control Bar for the Catalogue browse pane combining:
/// - dock-style 3-way pill selector (`Movies`, `Series`, `For You`) that
///   renders inactive tabs icon-only and expands the text label beside the
///   icon only for the active tab,
/// - circular feature-flagged Filter button with active-filter count badge,
/// - circular Search toggle button that expands a full-width debounced
///   [GlassSearchFieldWidget] cleanly underneath when activated.
final class CatalogueTopControlBarWidget extends StatefulWidget {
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
  State<CatalogueTopControlBarWidget> createState() =>
      _CatalogueTopControlBarWidgetState();
}

final class _CatalogueTopControlBarWidgetState
    extends State<CatalogueTopControlBarWidget> {
  late bool _isSearchExpanded;
  late final FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();
    _isSearchExpanded = widget.isSearchActive;
    _searchFocusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant CatalogueTopControlBarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSearchActive && !_isSearchExpanded) {
      _isSearchExpanded = true;
    }
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    final bool isCurrentlyOpen = _isSearchExpanded || widget.isSearchActive;
    if (isCurrentlyOpen) {
      _searchFocusNode.unfocus();
      final bool hadQuery =
          widget.isSearchActive || widget.searchController.text.isNotEmpty;
      widget.searchController.clear();
      if (hadQuery) {
        widget.onSearchClear();
      }
      setState(() {
        _isSearchExpanded = false;
      });
      return;
    }

    setState(() {
      _isSearchExpanded = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isSearchExpanded) {
        _searchFocusNode.requestFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );
    final bool isSearchVisible = _isSearchExpanded || widget.isSearchActive;
    final String disabledFilterTooltip = widget.isSearchActive
        ? l10n.catalogueFilterDisabledDuringSearchTooltip
        : l10n.catalogueFilterDisabledOnForYouTooltip;
    final Duration expandDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.standard;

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
          Row(
            children: <Widget>[
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GlassSegmentedControlWidget<CatalogueTab>(
                    selectedValue: widget.activeTab,
                    onValueChanged: widget.onTabSelected,
                    isPill: true,
                    expandItems: false,
                    showLabelOnlyWhenSelected: true,
                    options: <GlassSegmentedOption<CatalogueTab>>[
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
                        itemKey: const ValueKey<String>(
                          'catalogue_tab_for_you',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.isFiltersFeatureEnabled) ...<Widget>[
                const SizedBox(width: OpenfinSpacing.extraSmall),
                GlassIconBadgeButtonWidget(
                  key: const ValueKey<String>('catalogue_filter_button'),
                  icon: Icons.tune_rounded,
                  tooltip: l10n.catalogueFilterButtonTooltip,
                  disabledTooltip: disabledFilterTooltip,
                  badgeCount: widget.canUseDiscoveryFilters
                      ? widget.activeFilterCount
                      : 0,
                  enabled: widget.canUseDiscoveryFilters,
                  isCircular: true,
                  onPressed: widget.canUseDiscoveryFilters
                      ? widget.onOpenFilters
                      : null,
                ),
              ],
              const SizedBox(width: OpenfinSpacing.extraSmall),
              GlassIconBadgeButtonWidget(
                key: const ValueKey<String>('catalogue_search_toggle_button'),
                icon: isSearchVisible
                    ? Icons.close_rounded
                    : Icons.search_rounded,
                tooltip: isSearchVisible
                    ? l10n.catalogueSearchClearTooltip
                    : l10n.catalogueSearchHint,
                isCircular: true,
                isActive: isSearchVisible,
                onPressed: _toggleSearch,
              ),
            ],
          ),
          AnimatedSize(
            duration: expandDuration,
            curve: OpenfinMotion.standardCurve,
            alignment: Alignment.topCenter,
            child: isSearchVisible
                ? Padding(
                    padding: const EdgeInsets.only(top: OpenfinSpacing.small),
                    child: GlassSearchFieldWidget(
                      key: const ValueKey<String>('catalogue_search_field'),
                      controller: widget.searchController,
                      focusNode: _searchFocusNode,
                      hintText: l10n.catalogueSearchHint,
                      clearTooltip: l10n.catalogueSearchClearTooltip,
                      onChanged: widget.onSearchChanged,
                      onClear: widget.onSearchClear,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
