import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_spacing.dart';
import 'glass_anchored_popover_controller.dart';
import 'glass_popover_menu_item_data.dart';
import 'glass_popover_menu_surface_widget.dart';

/// Builder signature creating the anchor trigger widget for
/// [GlassAnchoredPopoverTriggerWidget].
typedef GlassAnchoredPopoverTriggerBuilder =
    Widget Function(
      BuildContext context,
      VoidCallback togglePopover,
      bool isOpen,
    );

/// Viewport- and Floating-Glass-Dock-aware anchored popover trigger backed by
/// Flutter's [OverlayPortal].
///
/// ### GPU Blur Budget Invariant
/// The elevated [GlassSurfaceWidget] inside [GlassPopoverMenuSurfaceWidget] is
/// mounted **strictly while the popover is open**. When closed, zero
/// `BackdropFilter` layers exist in the widget tree, making this trigger safe
/// inside long scrolling lists (such as TV series episode lists).
///
/// ### Viewport & Floating Glass Dock Clearance Math
/// When opening, the trigger measures its own global bounding box, reads
/// `MediaQuery` safe-area insets and `context.openfinDockBottomInset` (from
/// `GlassDockInsetScope`), and compares remaining space below vs. above the
/// anchor:
/// - Opens downward when enough room exists above the Floating Glass Dock.
/// - Flips upward automatically near the bottom of the viewport so no option
///   is clipped or obscured behind the Floating Glass Dock.
/// - Clamps horizontal alignment within viewport margins and constrains height
///   for internal scrolling on very short viewports.
final class GlassAnchoredPopoverTriggerWidget extends StatefulWidget {
  /// Creates a [GlassAnchoredPopoverTriggerWidget].
  const GlassAnchoredPopoverTriggerWidget({
    required this.items,
    required this.triggerBuilder,
    this.title,
    this.controller,
    this.popoverWidth = GlassPopoverMenuSurfaceWidget.defaultWidth,
    this.popoverMaxHeight = GlassPopoverMenuSurfaceWidget.defaultMaxHeight,
    super.key,
  });

  /// Selectable menu items displayed inside the anchored popover.
  final List<GlassPopoverMenuItemData> items;

  /// Builder producing the visible anchor control (for example a `⋮` button).
  final GlassAnchoredPopoverTriggerBuilder triggerBuilder;

  /// Optional localized title displayed at the top of the popover.
  final String? title;

  /// Optional external controller allowing parent gestures (such as card
  /// long-press) to open or close this popover.
  final GlassAnchoredPopoverController? controller;

  /// Fixed popover width in logical pixels.
  final double popoverWidth;

  /// Maximum popover height in logical pixels before internal scrolling.
  final double popoverMaxHeight;

  @override
  State<GlassAnchoredPopoverTriggerWidget> createState() =>
      _GlassAnchoredPopoverTriggerWidgetState();
}

final class _GlassAnchoredPopoverTriggerWidgetState
    extends State<GlassAnchoredPopoverTriggerWidget> {
  /// Minimum comfortable popover height (`112dp`) used when deciding whether to
  /// flip upward near the bottom of the screen.
  static const double _minimumPreferredPopoverHeight = 112.0;

  /// Estimated per-item vertical height (`48dp`) used to avoid unnecessarily
  /// flipping small 1-2 item menus when ample space exists below.
  static const double _estimatedRowHeight = 48.0;

  /// Estimated header height (`40dp`) added when a popover title is present.
  static const double _estimatedHeaderHeight = 40.0;

  /// Minimum fallback height (`88dp`) on extreme micro-viewports.
  static const double _minimumUsableHeight = 88.0;

  final GlobalKey _triggerKey = GlobalKey();
  final OverlayPortalController _overlayPortalController =
      OverlayPortalController();
  late final FocusScopeNode _popoverFocusScopeNode;

  GlassAnchoredPopoverController? _ownedController;
  _PopoverAnchorGeometry? _anchorGeometry;
  FocusNode? _previousFocusNode;

  GlassAnchoredPopoverController get _effectiveController =>
      widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    _popoverFocusScopeNode = FocusScopeNode(
      debugLabel: 'glass_anchored_popover_scope',
    );
    if (widget.controller == null) {
      _ownedController = GlassAnchoredPopoverController();
    }
    _effectiveController.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(GlassAnchoredPopoverTriggerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownedController)?.removeListener(
        _handleControllerChanged,
      );
      if (widget.controller == null) {
        _ownedController ??= GlassAnchoredPopoverController();
      } else {
        _ownedController?.dispose();
        _ownedController = null;
      }
      _effectiveController.addListener(_handleControllerChanged);
    }

    if (widget.items.isEmpty && _effectiveController.isOpen) {
      // WHY: Defer closing to a post-frame callback so mutating
      // `OverlayPortalController` and calling `setState` never occur
      // synchronously during the widget build/update phase.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.items.isEmpty && _effectiveController.isOpen) {
          _effectiveController.close();
        }
      });
    }
  }

  @override
  void dispose() {
    _effectiveController.removeListener(_handleControllerChanged);
    _ownedController?.dispose();
    _popoverFocusScopeNode.dispose();
    super.dispose();
  }

  void _handleControllerChanged() {
    if (!mounted) {
      return;
    }
    if (_effectiveController.isOpen) {
      if (widget.items.isEmpty) {
        _effectiveController.close();
        return;
      }
      _computeAnchorGeometry();
      if (!_overlayPortalController.isShowing) {
        // WHY: Capture the originating trigger FocusNode before the OverlayPortal
        // mounts and steals focus via FocusScope(autofocus: true), so closing
        // the popover restores D-Pad focus deterministically to the trigger.
        final FocusNode? currentFocus = FocusManager.instance.primaryFocus;
        if (currentFocus != null &&
            currentFocus is! FocusScopeNode &&
            currentFocus.context != null) {
          _previousFocusNode = currentFocus;
        }
        _overlayPortalController.show();
        _schedulePopoverEntryFocus();
      }
    } else {
      if (_overlayPortalController.isShowing) {
        _overlayPortalController.hide();
        _scheduleTriggerFocusRestoration();
      }
    }
    setState(() {});
  }

  /// Transfers focus into [_popoverFocusScopeNode] on the frame the
  /// [OverlayPortal] mounts so D-Pad navigation and `BACK`/`Escape` handling
  /// operate immediately inside the popover menu rather than remaining on the
  /// underlying trigger button.
  ///
  /// Preserves any live `autofocus: true` descendant already registered in
  /// [_popoverFocusScopeNode] (such as a currently selected track option)
  /// before falling back to the first live focusable item.
  void _schedulePopoverEntryFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_effectiveController.isOpen ||
          _popoverFocusScopeNode.context == null) {
        return;
      }
      FocusNode? preferredLeaf = _popoverFocusScopeNode.focusedChild;
      while (preferredLeaf is FocusScopeNode) {
        preferredLeaf = preferredLeaf.focusedChild;
      }
      if (preferredLeaf != null &&
          preferredLeaf.canRequestFocus &&
          !preferredLeaf.skipTraversal &&
          preferredLeaf.parent != null &&
          (preferredLeaf.context?.mounted ?? false)) {
        preferredLeaf.requestFocus();
        return;
      }
      for (final FocusNode descendant
          in _popoverFocusScopeNode.traversalDescendants) {
        if (descendant is! FocusScopeNode &&
            descendant.canRequestFocus &&
            !descendant.skipTraversal &&
            descendant.parent != null &&
            (descendant.context?.mounted ?? false)) {
          descendant.requestFocus();
          return;
        }
      }
      _popoverFocusScopeNode.requestFocus();
    });
  }

  /// Restores D-Pad focus to the captured trigger [FocusNode] after the
  /// overlay unmounts, unless the selected action already navigated to another
  /// route/dialog or explicitly moved focus to another interactive widget.
  void _scheduleTriggerFocusRestoration() {
    final FocusNode? capturedNode = _previousFocusNode;
    _previousFocusNode = null;
    if (capturedNode == null) {
      return;
    }
    final ModalRoute<Object?>? triggerRoute = ModalRoute.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _effectiveController.isOpen) {
        return;
      }
      if (triggerRoute != null && !triggerRoute.isCurrent) {
        return;
      }
      final FocusNode? currentFocus = FocusManager.instance.primaryFocus;
      final bool canSafelyRestore =
          currentFocus == null ||
          currentFocus is FocusScopeNode ||
          identical(currentFocus, capturedNode);
      if (canSafelyRestore &&
          capturedNode.canRequestFocus &&
          capturedNode.parent != null &&
          (capturedNode.context?.mounted ?? false)) {
        capturedNode.requestFocus();
      }
    });
  }

  Future<bool> _handleSystemBackButton() async {
    if (!_effectiveController.isOpen) {
      return false;
    }
    _closePopover();
    return true;
  }

  void _computeAnchorGeometry() {
    final BuildContext? triggerContext = _triggerKey.currentContext;
    final RenderObject? renderObject = triggerContext?.findRenderObject();
    final MediaQueryData mediaQuery = MediaQuery.of(context);
    final Size screenSize = mediaQuery.size;
    final double dockBottomInset = context.openfinDockBottomInset;

    if (renderObject is! RenderBox || !renderObject.hasSize) {
      _anchorGeometry = (
        left: OpenfinSpacing.small,
        top: mediaQuery.padding.top + OpenfinSpacing.medium,
        bottom: null,
        maxHeight: widget.popoverMaxHeight,
        opensUpward: false,
      );
      return;
    }

    final Offset triggerTopLeft = renderObject.localToGlobal(Offset.zero);
    final Size triggerSize = renderObject.size;
    final double triggerTop = triggerTopLeft.dy;
    final double triggerBottom = triggerTop + triggerSize.height;
    final double triggerRight = triggerTopLeft.dx + triggerSize.width;

    // WHY: Combine OS bottom safe-area padding with `openfinDockBottomInset`
    // (published by `GlassDockInsetScope`) so the popover never overlaps the
    // Floating Glass Dock when opened from a card near the bottom of the screen.
    final double safeTop = mediaQuery.padding.top + OpenfinSpacing.small;
    final double effectiveBottomInset = math.max(
      mediaQuery.padding.bottom,
      dockBottomInset,
    );
    final double safeBottom =
        screenSize.height - effectiveBottomInset - OpenfinSpacing.small;

    final double spaceBelow =
        safeBottom - (triggerBottom + OpenfinSpacing.extraSmall);
    final double spaceAbove =
        (triggerTop - OpenfinSpacing.extraSmall) - safeTop;

    final bool hasTitle =
        widget.title != null && widget.title!.trim().isNotEmpty;
    final double estimatedMenuHeight =
        (widget.items.length * _estimatedRowHeight) +
        (hasTitle ? _estimatedHeaderHeight : 0.0) +
        (OpenfinSpacing.extraSmall * 2);
    final double desiredHeight = math.min(
      widget.popoverMaxHeight,
      math.max(_minimumPreferredPopoverHeight, estimatedMenuHeight),
    );

    // WHY: Prefer opening downward when the full menu fits above the dock;
    // otherwise flip upward whenever more space is available above the anchor.
    final bool shouldOpenUpward =
        spaceBelow < desiredHeight && spaceAbove > spaceBelow;

    final double maxLeft = math.max(
      OpenfinSpacing.small,
      screenSize.width - widget.popoverWidth - OpenfinSpacing.small,
    );
    final double resolvedLeft = (triggerRight - widget.popoverWidth).clamp(
      OpenfinSpacing.small,
      maxLeft,
    );

    if (shouldOpenUpward) {
      final double clampedMaxHeight = math.min(
        widget.popoverMaxHeight,
        math.max(_minimumUsableHeight, spaceAbove),
      );
      final double resolvedBottom =
          screenSize.height - (triggerTop - OpenfinSpacing.extraSmall);
      _anchorGeometry = (
        left: resolvedLeft,
        top: null,
        bottom: resolvedBottom,
        maxHeight: clampedMaxHeight,
        opensUpward: true,
      );
    } else {
      final double clampedMaxHeight = math.min(
        widget.popoverMaxHeight,
        math.max(_minimumUsableHeight, spaceBelow),
      );
      final double resolvedTop = triggerBottom + OpenfinSpacing.extraSmall;
      _anchorGeometry = (
        left: resolvedLeft,
        top: resolvedTop,
        bottom: null,
        maxHeight: clampedMaxHeight,
        opensUpward: false,
      );
    }
  }

  void _togglePopover() {
    if (widget.items.isEmpty) {
      return;
    }
    _effectiveController.toggle();
  }

  void _closePopover() {
    _effectiveController.close();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasRouterBackDispatcher =
        Router.maybeOf(context)?.backButtonDispatcher != null;

    final Widget portal = OverlayPortal(
      controller: _overlayPortalController,
      overlayChildBuilder: (BuildContext overlayContext) {
        final _PopoverAnchorGeometry geometry =
            _anchorGeometry ??
            (
              left: OpenfinSpacing.small,
              top: OpenfinSpacing.medium,
              bottom: null,
              maxHeight: widget.popoverMaxHeight,
              opensUpward: false,
            );

        Widget overlayContent = Stack(
          children: <Widget>[
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey<String>('glass_anchored_popover_barrier'),
                behavior: HitTestBehavior.translucent,
                onTap: _closePopover,
                child: const SizedBox.expand(),
              ),
            ),
            Positioned(
              left: geometry.left,
              top: geometry.top,
              bottom: geometry.bottom,
              child: GlassPopoverMenuSurfaceWidget(
                key: ValueKey<String>(
                  geometry.opensUpward
                      ? 'glass_anchored_popover_surface_upward'
                      : 'glass_anchored_popover_surface_downward',
                ),
                title: widget.title,
                items: widget.items,
                width: widget.popoverWidth,
                maxHeight: geometry.maxHeight,
                focusScopeNode: _popoverFocusScopeNode,
                onDismissAfterSelect: _closePopover,
                onDismissRequested: _closePopover,
              ),
            ),
          ],
        );

        // WHY: OverlayPortal renders outside the Navigator route stack. When a
        // Router BackButtonDispatcher is present (TV and Mobile shells), attach
        // a LIFO BackButtonListener strictly while open so Android system BACK
        // dismisses only the popover without leaking to underlying detail or
        // shell PopScopes.
        if (Router.maybeOf(overlayContext)?.backButtonDispatcher != null) {
          overlayContent = BackButtonListener(
            onBackButtonPressed: _handleSystemBackButton,
            child: overlayContent,
          );
        }

        return overlayContent;
      },
      child: KeyedSubtree(
        key: _triggerKey,
        child: widget.triggerBuilder(
          context,
          _togglePopover,
          _effectiveController.isOpen,
        ),
      ),
    );

    if (hasRouterBackDispatcher) {
      return portal;
    }

    // Fallback for standalone MaterialApp trees without a Router.
    return PopScope(
      canPop: !_effectiveController.isOpen,
      onPopInvokedWithResult: (bool didPop, Object? popResult) {
        if (!didPop && _effectiveController.isOpen) {
          _closePopover();
        }
      },
      child: portal,
    );
  }
}

typedef _PopoverAnchorGeometry = ({
  double left,
  double? top,
  double? bottom,
  double maxHeight,
  bool opensUpward,
});
