import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_series_localizations.dart';
import 'series_library_selector_widget.dart';

/// Unified single-row Top Control Bar for the Series browse pane combining:
/// - [SeriesLibrarySelectorWidget] (horizontally scrollable pill strip for
///   `>= 2` TV libraries or discrete header for `<= 1` library),
/// - circular feature-flagged Filter button with active-filter count badge,
/// - circular Search toggle button that expands a full-width debounced
///   [GlassSearchFieldWidget] cleanly underneath when activated.
final class SeriesTopControlBarWidget extends StatefulWidget {
  /// Creates a [SeriesTopControlBarWidget].
  const SeriesTopControlBarWidget({
    required this.libraries,
    required this.selectedLibraryId,
    required this.searchController,
    required this.isSearchActive,
    required this.isFiltersFeatureEnabled,
    required this.activeFilterCount,
    required this.onLibrarySelected,
    required this.onSearchChanged,
    required this.onSearchClear,
    required this.onOpenFilters,
    super.key,
  });

  /// Available Jellyfin TV series libraries.
  final List<JellyfinSeriesLibrary> libraries;

  /// Currently selected library ID (`null` = **All**).
  final String? selectedLibraryId;

  /// Controller for the expandable search input field.
  final TextEditingController searchController;

  /// Whether a non-empty search query is currently active.
  final bool isSearchActive;

  /// Live state of `section.series.filters`. When `false`, the Filter button
  /// is hidden immediately.
  final bool isFiltersFeatureEnabled;

  /// Count of active non-default sort/filter criteria displayed on the badge.
  final int activeFilterCount;

  /// Callback invoked when the user switches library scope.
  final ValueChanged<String?> onLibrarySelected;

  /// Callback invoked as the user types in the search bar.
  final ValueChanged<String> onSearchChanged;

  /// Callback invoked when the user clears the search bar.
  final VoidCallback onSearchClear;

  /// Callback invoked when the user taps the Filter button.
  final VoidCallback onOpenFilters;

  @override
  State<SeriesTopControlBarWidget> createState() =>
      _SeriesTopControlBarWidgetState();
}

final class _SeriesTopControlBarWidgetState
    extends State<SeriesTopControlBarWidget> {
  late bool _isSearchExpanded;
  late final FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();
    _isSearchExpanded = widget.isSearchActive;
    _searchFocusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant SeriesTopControlBarWidget oldWidget) {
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
    final FeatureSeriesLocalizations l10n = FeatureSeriesLocalizations.of(
      context,
    );
    final bool isSearchVisible = _isSearchExpanded || widget.isSearchActive;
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
                child: SeriesLibrarySelectorWidget(
                  libraries: widget.libraries,
                  selectedLibraryId: widget.selectedLibraryId,
                  onLibrarySelected: widget.onLibrarySelected,
                ),
              ),
              if (widget.isFiltersFeatureEnabled) ...<Widget>[
                const SizedBox(width: OpenfinSpacing.extraSmall),
                GlassIconBadgeButtonWidget(
                  key: const ValueKey<String>('series_filter_button'),
                  icon: Icons.tune_rounded,
                  tooltip: l10n.seriesFilterButtonTooltip,
                  badgeCount: widget.activeFilterCount,
                  isCircular: true,
                  onPressed: widget.onOpenFilters,
                ),
              ],
              const SizedBox(width: OpenfinSpacing.extraSmall),
              GlassIconBadgeButtonWidget(
                key: const ValueKey<String>('series_search_toggle_button'),
                icon: isSearchVisible
                    ? Icons.close_rounded
                    : Icons.search_rounded,
                tooltip: isSearchVisible
                    ? l10n.seriesSearchClearTooltip
                    : l10n.seriesSearchToggleTooltip,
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
                      key: const ValueKey<String>('series_search_field'),
                      controller: widget.searchController,
                      focusNode: _searchFocusNode,
                      hintText: l10n.seriesSearchHint,
                      clearTooltip: l10n.seriesSearchClearTooltip,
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
