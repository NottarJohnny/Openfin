import 'package:material_ui/material_ui.dart';

import '../components/surfaces/glass_surface_widget.dart';
import '../theme/openfin_theme_context_extension.dart';
import '../tokens/glass_surface_level.dart';
import '../tokens/openfin_motion.dart';
import '../tokens/openfin_radius.dart';
import '../tokens/openfin_spacing.dart';
import 'glass_dock_destination.dart';
import 'glass_navigation_rail_item_widget.dart';

/// 10-foot Left Glass Navigation Rail (`Layer 2` of Openfin's `<= 2` GPU blur
/// budget) replacing the mobile Floating Bottom Glass Dock on TV shells.
///
/// ### Dynamic & D-Pad Navigation Contract
/// - Driven 100% dynamically from an ordered list of [GlassDockDestination]
///   entries (`Catalogue`, `Library`, `Settings`).
/// - Handles empty destination lists cleanly (`SizedBox.shrink()`) and clamps
///   out-of-range [selectedIndex] values safely so live module hot-toggling
///   never throws a `RangeError`.
/// - When [isCollapsible] is `true`, collapses to
///   [OpenfinSpacing.tvNavigationRailCollapsedWidth] (`76dp` icon-only) while
///   browsing page content and expands smoothly to
///   [OpenfinSpacing.tvNavigationRailExpandedWidth] (`228dp` icons + labels)
///   whenever focus enters the rail.
/// - When [isCollapsible] is `false`, stays persistently expanded at `228dp`.
/// - When [selectOnFocus] is `true` (default), moving D-Pad/keyboard focus
///   onto another destination immediately invokes [onDestinationSelected] so
///   the active page switches live without requiring `SELECT`/`ENTER`, while
///   keeping focus inside the rail for continued vertical browsing.
/// - Pressing `SELECT`/`ENTER` or D-Pad `RIGHT` (or clicking a destination)
///   confirms the destination and invokes [onExitRailToContent] to transfer
///   focus cleanly into the active page's content pane.
final class GlassNavigationRailWidget extends StatefulWidget {
  /// Creates a [GlassNavigationRailWidget].
  const GlassNavigationRailWidget({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.isCollapsible = true,
    this.selectOnFocus = true,
    this.railFocusScopeNode,
    this.onExitRailToContent,
    this.onRailFocusChanged,
    this.header,
    this.semanticsLabel,
    super.key,
  });

  /// Ordered list of active destinations rendered in the rail.
  final List<GlassDockDestination> destinations;

  /// Zero-based index of the currently active destination.
  final int selectedIndex;

  /// Callback invoked when a destination becomes active (via focus movement
  /// when [selectOnFocus] is `true`, or via `SELECT`, `RIGHT`, or pointer tap).
  final ValueChanged<int> onDestinationSelected;

  /// When `true` (default), collapses to compact icons while unfocused and
  /// expands smoothly on focus. When `false`, stays persistently expanded.
  final bool isCollapsible;

  /// When `true` (default), moving D-Pad or keyboard focus onto a destination
  /// item switches the active page immediately without requiring `SELECT` or
  /// `ENTER`, keeping focus inside the rail until the user presses `RIGHT` or
  /// `SELECT`/`ENTER`.
  final bool selectOnFocus;

  /// Optional external [FocusScopeNode] owned by the hosting TV shell to
  /// transfer focus into the rail (on `BACK` or `LEFT` edge escape) and query
  /// whether focus is currently inside the rail.
  final FocusScopeNode? railFocusScopeNode;

  /// Optional callback invoked when the user activates a destination or presses
  /// D-Pad `RIGHT` to move focus into the active page content.
  final VoidCallback? onExitRailToContent;

  /// Optional callback notified whenever focus enters or leaves the rail.
  final ValueChanged<bool>? onRailFocusChanged;

  /// Optional header widget (for example, the Openfin TV brand mark) placed
  /// above the destination items.
  final Widget? header;

  /// Optional localized semantic landmark label for screen readers.
  final String? semanticsLabel;

  @override
  State<GlassNavigationRailWidget> createState() =>
      _GlassNavigationRailWidgetState();
}

final class _GlassNavigationRailWidgetState
    extends State<GlassNavigationRailWidget> {
  FocusScopeNode? _ownedFocusScopeNode;
  final Map<String, FocusNode> _itemFocusNodesById = <String, FocusNode>{};
  bool _hasRailFocus = false;
  bool _needsSyncFocusToSelectedOnEntry = false;

  FocusScopeNode get _effectiveFocusScopeNode =>
      widget.railFocusScopeNode ??
      (_ownedFocusScopeNode ??= FocusScopeNode(
        debugLabel: 'glass_navigation_rail_scope',
      ));

  @override
  void initState() {
    super.initState();
    _syncItemFocusNodes();
  }

  @override
  void didUpdateWidget(covariant GlassNavigationRailWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncItemFocusNodes();
    // WHY: When the active route changes programmatically while the rail is
    // unfocused (for example clicking "Open Integrations" in Catalogue to jump
    // to Settings), the rail's FocusScope still remembers the previously
    // focused item. Flagging a sync ensures re-entering the rail lands on the
    // currently active destination instead of firing selectOnFocus on the stale
    // item and bouncing the user back to the old route.
    if (widget.selectedIndex != oldWidget.selectedIndex && !_hasRailFocus) {
      _needsSyncFocusToSelectedOnEntry = true;
    }
  }

  @override
  void dispose() {
    for (final FocusNode node in _itemFocusNodesById.values) {
      node.dispose();
    }
    _itemFocusNodesById.clear();
    _ownedFocusScopeNode?.dispose();
    super.dispose();
  }

  /// Maintains stable [FocusNode] instances keyed by destination ID so live
  /// module flag additions/removals never dispose a surviving item's focus
  /// node or leak removed nodes.
  void _syncItemFocusNodes() {
    final Set<String> activeIds = widget.destinations
        .map((GlassDockDestination destination) => destination.id)
        .toSet();

    final List<String> removedIds = _itemFocusNodesById.keys
        .where((String existingId) => !activeIds.contains(existingId))
        .toList();
    for (final String removedId in removedIds) {
      _itemFocusNodesById.remove(removedId)?.dispose();
    }

    for (final GlassDockDestination destination in widget.destinations) {
      _itemFocusNodesById.putIfAbsent(
        destination.id,
        () => FocusNode(debugLabel: 'rail_destination_${destination.id}'),
      );
    }
  }

  void _handleRailFocusChange(bool hasFocus) {
    if (_hasRailFocus != hasFocus) {
      setState(() {
        _hasRailFocus = hasFocus;
      });
    }
    // WHY: When the hosting TV shell transfers focus into the rail scope for
    // the first time (or after a programmatic route change while unfocused),
    // FocusScopeNode.requestFocus() either lands on the bare scope with no
    // focused child or restores a stale destination. Forwarding focus to the
    // active destination guarantees an unmistakable primary focus ring and
    // prevents selectOnFocus from bouncing back to a stale route.
    if (hasFocus &&
        widget.destinations.isNotEmpty &&
        (_effectiveFocusScopeNode.focusedChild == null ||
            _needsSyncFocusToSelectedOnEntry)) {
      _needsSyncFocusToSelectedOnEntry = false;
      final int safeSelectedIndex = widget.selectedIndex.clamp(
        0,
        widget.destinations.length - 1,
      );
      final FocusNode? activeItemNode =
          _itemFocusNodesById[widget.destinations[safeSelectedIndex].id];
      if (activeItemNode != null && activeItemNode.canRequestFocus) {
        activeItemNode.requestFocus();
      }
    }
    widget.onRailFocusChanged?.call(hasFocus);
  }

  void _handleItemFocusChange(int destinationIndex, bool isFocused) {
    if (!isFocused ||
        !widget.selectOnFocus ||
        _needsSyncFocusToSelectedOnEntry ||
        widget.destinations.isEmpty) {
      return;
    }
    final FocusNode? itemNode =
        _itemFocusNodesById[widget.destinations[destinationIndex].id];
    // Guard against stale child focus notifications that were already
    // superseded by _handleRailFocusChange syncing to the active destination.
    if (itemNode == null || !itemNode.hasPrimaryFocus) {
      return;
    }
    final int safeSelectedIndex = widget.selectedIndex.clamp(
      0,
      widget.destinations.length - 1,
    );
    if (destinationIndex != safeSelectedIndex) {
      widget.onDestinationSelected(destinationIndex);
    }
  }

  void _activateAndMoveToContent(int destinationIndex) {
    if (widget.destinations.isNotEmpty) {
      final int safeSelectedIndex = widget.selectedIndex.clamp(
        0,
        widget.destinations.length - 1,
      );
      if (!widget.selectOnFocus || destinationIndex != safeSelectedIndex) {
        widget.onDestinationSelected(destinationIndex);
      }
    }
    widget.onExitRailToContent?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.destinations.isEmpty) {
      return const SizedBox.shrink();
    }

    // Defensively clamp selectedIndex so live removal of a trailing module
    // destination can never throw a RangeError.
    final int safeSelectedIndex = widget.selectedIndex.clamp(
      0,
      widget.destinations.length - 1,
    );
    final bool isExpanded = !widget.isCollapsible || _hasRailFocus;
    final double targetWidth = isExpanded
        ? OpenfinSpacing.tvNavigationRailExpandedWidth
        : OpenfinSpacing.tvNavigationRailCollapsedWidth;
    final Duration transitionDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.navigationRailTransition;

    return Semantics(
      container: true,
      label: widget.semanticsLabel,
      child: FocusScope(
        node: _effectiveFocusScopeNode,
        onFocusChange: _handleRailFocusChange,
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: AnimatedContainer(
            key: const ValueKey<String>('glass_navigation_rail_container'),
            duration: transitionDuration,
            curve: OpenfinMotion.dockExpandCurve,
            width: targetWidth,
            child: GlassSurfaceWidget(
              level: GlassSurfaceLevel.dock,
              borderRadius: OpenfinRadius.pane,
              padding: const EdgeInsets.symmetric(
                horizontal: OpenfinSpacing.small,
                vertical: OpenfinSpacing.medium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (widget.header != null) ...<Widget>[
                    Center(child: widget.header!),
                    const SizedBox(height: OpenfinSpacing.large),
                  ],
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (
                            int destinationIndex = 0;
                            destinationIndex < widget.destinations.length;
                            destinationIndex++
                          ) ...<Widget>[
                            if (destinationIndex > 0)
                              const SizedBox(height: OpenfinSpacing.extraSmall),
                            FocusTraversalOrder(
                              order: NumericFocusOrder(
                                destinationIndex.toDouble(),
                              ),
                              child: GlassNavigationRailItemWidget(
                                destination:
                                    widget.destinations[destinationIndex],
                                isSelected:
                                    destinationIndex == safeSelectedIndex,
                                isExpanded: isExpanded,
                                focusNode:
                                    _itemFocusNodesById[widget
                                        .destinations[destinationIndex]
                                        .id],
                                onSelected: () =>
                                    _activateAndMoveToContent(destinationIndex),
                                onMoveRight: () =>
                                    _activateAndMoveToContent(destinationIndex),
                                onFocusChange: (bool isFocused) =>
                                    _handleItemFocusChange(
                                      destinationIndex,
                                      isFocused,
                                    ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
