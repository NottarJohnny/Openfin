import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_motion.dart';
import '../../tokens/openfin_spacing.dart';
import 'glass_icon_action_button_widget.dart';
import 'glass_icon_badge_button_widget.dart';
import 'glass_search_field_widget.dart';
import 'glass_segmented_control_widget.dart';
import 'glass_segmented_option.dart';

/// Shared single-row browse Top Control Bar combining:
/// - a dock-style pill [GlassSegmentedControlWidget] displaying icons for all
///   tabs and expanding the text label only for the active tab,
/// - an optional, feature-flagged circular Filter [GlassIconBadgeButtonWidget]
///   with an active-filter count badge,
/// - a circular Search toggle button that smoothly expands or collapses a
///   full-width [GlassSearchFieldWidget] underneath (respecting Reduced
///   Motion).
///
/// Designed for cross-feature reuse across browse destinations such as
/// `feature_catalogue` and `feature_library` without horizontal imports.
final class GlassBrowseTopControlBarWidget<T> extends StatefulWidget {
  /// Creates a [GlassBrowseTopControlBarWidget].
  const GlassBrowseTopControlBarWidget({
    required this.selectedTab,
    required this.tabOptions,
    required this.onTabSelected,
    required this.searchController,
    required this.isSearchActive,
    required this.searchHintText,
    required this.searchClearTooltip,
    required this.onSearchChanged,
    required this.onSearchClear,
    this.isFiltersVisible = true,
    this.isFiltersEnabled = true,
    this.activeFilterCount = 0,
    this.filterTooltip,
    this.filterDisabledTooltip,
    this.onOpenFilters,
    this.filterButtonKey,
    this.isRefreshVisible = false,
    this.isRefreshing = false,
    this.refreshTooltip,
    this.onRefresh,
    this.refreshButtonKey,
    this.searchToggleButtonKey,
    this.searchFieldKey,
    this.isBackInterceptEnabled = true,
    super.key,
  });

  /// Currently active browse tab value.
  final T selectedTab;

  /// Ordered pill tab options rendered on the left side of the control bar.
  final List<GlassSegmentedOption<T>> tabOptions;

  /// Callback invoked when the user selects a tab option.
  final ValueChanged<T> onTabSelected;

  /// Controller for the expandable search input field.
  final TextEditingController searchController;

  /// Whether a non-empty search query is currently active.
  final bool isSearchActive;

  /// Localized placeholder hint and collapsed-toggle tooltip for search.
  final String searchHintText;

  /// Localized tooltip for clearing or collapsing the active search field.
  final String searchClearTooltip;

  /// Callback invoked as the user types in the search field.
  final ValueChanged<String> onSearchChanged;

  /// Callback invoked when the user clears or collapses an active search query.
  final VoidCallback onSearchClear;

  /// Whether the circular Filter button is visible (driven by a live section
  /// feature flag).
  final bool isFiltersVisible;

  /// Whether the circular Filter button is currently interactive.
  final bool isFiltersEnabled;

  /// Count of active non-default sort/filter criteria displayed on the Filter
  /// button badge when [isFiltersEnabled] is `true`.
  final int activeFilterCount;

  /// Localized tooltip displayed on the enabled Filter button.
  final String? filterTooltip;

  /// Localized tooltip displayed when the Filter button is visible but
  /// disabled.
  final String? filterDisabledTooltip;

  /// Callback invoked when the user taps the enabled Filter button.
  final VoidCallback? onOpenFilters;

  /// Optional widget key attached to the circular Filter button.
  final Key? filterButtonKey;

  /// Whether a D-Pad-accessible circular Refresh button is rendered in the
  /// top control bar (typically shown on TV form factors where pull-to-refresh
  /// touch gestures do not exist).
  final bool isRefreshVisible;

  /// Displays a compact loading spinner inside the Refresh button and disables
  /// duplicate activations while `true`.
  final bool isRefreshing;

  /// Localized tooltip and accessibility label for the Refresh button.
  final String? refreshTooltip;

  /// Callback invoked when the user activates the Refresh button.
  final VoidCallback? onRefresh;

  /// Optional widget key attached to the circular Refresh button.
  final Key? refreshButtonKey;

  /// Optional widget key attached to the circular Search toggle button.
  final Key? searchToggleButtonKey;

  /// Optional widget key attached to the expandable [GlassSearchFieldWidget].
  final Key? searchFieldKey;

  /// Whether pressing system `BACK` while the search bar is expanded should
  /// intercept the pop to collapse and clear search.
  ///
  /// Set to `false` whenever an overlying pane on the same [ModalRoute] (such
  /// as [AdaptiveExpandableDetailScaffold] with an active detail selection)
  /// owns system `BACK`, ensuring a single `BACK` press closes only the detail
  /// pane without simultaneously clearing the active search query.
  final bool isBackInterceptEnabled;

  @override
  State<GlassBrowseTopControlBarWidget<T>> createState() =>
      _GlassBrowseTopControlBarWidgetState<T>();
}

final class _GlassBrowseTopControlBarWidgetState<T>
    extends State<GlassBrowseTopControlBarWidget<T>> {
  late bool _isSearchExpanded;
  late final FocusNode _searchFocusNode;
  late final FocusNode _searchToggleFocusNode;

  @override
  void initState() {
    super.initState();
    _isSearchExpanded = widget.isSearchActive;
    _searchFocusNode = FocusNode(debugLabel: 'browse_bar_search_field');
    _searchToggleFocusNode = FocusNode(debugLabel: 'browse_bar_search_toggle');
  }

  @override
  void didUpdateWidget(covariant GlassBrowseTopControlBarWidget<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // WHY: When a search query is restored or activated externally (for example
    // across tab switches or navigation), ensure the search field stays
    // expanded so the active query remains visible and editable.
    if (widget.isSearchActive && !_isSearchExpanded) {
      _isSearchExpanded = true;
    }
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _searchToggleFocusNode.dispose();
    super.dispose();
  }

  void _toggleSearch({bool restoreFocusToToggle = false}) {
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
      if (restoreFocusToToggle) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _searchToggleFocusNode.canRequestFocus) {
            _searchToggleFocusNode.requestFocus();
          }
        });
      }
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
    final bool isSearchVisible = _isSearchExpanded || widget.isSearchActive;
    final bool shouldInterceptBack =
        isSearchVisible && widget.isBackInterceptEnabled;
    final Duration expandDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.standard;

    return PopScope(
      canPop: !shouldInterceptBack,
      onPopInvokedWithResult: (bool didPop, Object? popResult) {
        if (!didPop && shouldInterceptBack) {
          _toggleSearch(restoreFocusToToggle: true);
        }
      },
      child: FocusTraversalGroup(
        child: Padding(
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
                      child: GlassSegmentedControlWidget<T>(
                        selectedValue: widget.selectedTab,
                        onValueChanged: widget.onTabSelected,
                        isPill: true,
                        expandItems: false,
                        showLabelOnlyWhenSelected: true,
                        options: widget.tabOptions,
                      ),
                    ),
                  ),
                  if (widget.isRefreshVisible) ...<Widget>[
                    const SizedBox(width: OpenfinSpacing.extraSmall),
                    GlassIconActionButtonWidget(
                      key: widget.refreshButtonKey,
                      icon: Icons.refresh_rounded,
                      tooltip: widget.refreshTooltip ?? '',
                      isLoading: widget.isRefreshing,
                      onPressed: widget.isRefreshing ? null : widget.onRefresh,
                    ),
                  ],
                  if (widget.isFiltersVisible) ...<Widget>[
                    const SizedBox(width: OpenfinSpacing.extraSmall),
                    GlassIconBadgeButtonWidget(
                      key: widget.filterButtonKey,
                      icon: Icons.tune_rounded,
                      tooltip: widget.filterTooltip ?? '',
                      disabledTooltip: widget.filterDisabledTooltip,
                      badgeCount: widget.isFiltersEnabled
                          ? widget.activeFilterCount
                          : 0,
                      enabled: widget.isFiltersEnabled,
                      isCircular: true,
                      onPressed: widget.isFiltersEnabled
                          ? widget.onOpenFilters
                          : null,
                    ),
                  ],
                  const SizedBox(width: OpenfinSpacing.extraSmall),
                  GlassIconBadgeButtonWidget(
                    key: widget.searchToggleButtonKey,
                    focusNode: _searchToggleFocusNode,
                    icon: isSearchVisible
                        ? Icons.close_rounded
                        : Icons.search_rounded,
                    tooltip: isSearchVisible
                        ? widget.searchClearTooltip
                        : widget.searchHintText,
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
                        padding: const EdgeInsets.only(
                          top: OpenfinSpacing.small,
                        ),
                        child: GlassSearchFieldWidget(
                          key: widget.searchFieldKey,
                          controller: widget.searchController,
                          focusNode: _searchFocusNode,
                          hintText: widget.searchHintText,
                          clearTooltip: widget.searchClearTooltip,
                          onChanged: widget.onSearchChanged,
                          onClear: widget.onSearchClear,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
