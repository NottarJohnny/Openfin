import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../components/surfaces/glass_surface_widget.dart';
import '../theme/openfin_theme_context_extension.dart';
import '../tokens/openfin_breakpoint.dart';
import '../tokens/openfin_motion.dart';
import '../tokens/openfin_radius.dart';
import '../tokens/openfin_spacing.dart';
import 'adaptive_detail_presentation_mode.dart';
import 'glass_card_to_popup_transition_overlay_widget.dart';
import 'glass_detail_pane_header_widget.dart';

/// Adaptive Master-Detail shell optimized for media browsing grids and
/// horizontal carousel hubs where the Master pane occupies full width until an
/// item is selected.
///
/// ### Responsive, 10-Foot TV & GPU Blur Behavior
/// - **No selection (`detail == null`)**: renders [master] full-width inside a
///   single `GlassSurfaceWidget` aligned with the bottom `SafeArea` and
///   `OpenfinSpacing.small` margin matching `FloatingGlassDockWidget`.
/// - **Landscape split (`AdaptiveDetailPresentationMode.adaptive`,
///   `width >= 600dp && width > height`) with selection**: transitions to a
///   `38%` Master / `62%` Detail split layout with a
///   [GlassDetailPaneHeaderWidget] Close control that dismisses Detail back to
///   full width.
/// - **Compact/portrait OR `AdaptiveDetailPresentationMode.popupAlways`**:
///   keeps [master] mounted full-width underneath so its exact scroll offset
///   is preserved, and presents [detail] via
///   [GlassCardToPopupTransitionOverlayWidget] inside a dismissible
///   `GlassSurfaceLevel.elevated` modal popup supporting Close button, barrier
///   tap, and system Back (`PopScope`).
/// - **10-Foot TV Fullscreen (`AdaptiveDetailPresentationMode.fullscreen`)**:
///   keeps [master] mounted inside `Offstage` + `TickerMode(enabled: false)`
///   with `enableBlur: false` (preserving scroll offset while painting **0**
///   `BackdropFilter` layers), renders [detail] full-width inside a single
///   `GlassSurfaceWidget` (`Layer 1`), focuses the detail pane on entry, and
///   deterministically restores D-Pad focus to the originating master control
///   (or master scope fallback) when closed.
final class AdaptiveExpandableDetailScaffold extends StatefulWidget {
  /// Creates an [AdaptiveExpandableDetailScaffold].
  const AdaptiveExpandableDetailScaffold({
    required this.master,
    required this.detail,
    required this.onCloseDetail,
    required this.closeDetailTooltip,
    this.detailTitle,
    this.closeDetailLabel,
    this.detailPresentationMode = AdaptiveDetailPresentationMode.adaptive,
    this.detailOriginGlobalRect,
    super.key,
  });

  /// Primary browse subtree (for example, the Catalogue poster grid or For You
  /// carousels).
  final Widget master;

  /// Selected item Detail subtree, or `null` when no item is selected.
  final Widget? detail;

  /// Callback invoked when the user dismisses Detail via Close button, barrier
  /// tap, or system Back gesture.
  final VoidCallback onCloseDetail;

  /// Localized accessibility tooltip for the Detail Close control.
  final String closeDetailTooltip;

  /// Optional localized title rendered in the Detail header bar.
  final String? detailTitle;

  /// Optional concise visible label beside the Detail Close icon.
  final String? closeDetailLabel;

  /// Controls whether landscape `>= 600dp` viewports open a `38/62` split pane
  /// ([AdaptiveDetailPresentationMode.adaptive]), a centered elevated Glass
  /// popup ([AdaptiveDetailPresentationMode.popupAlways]), or a 10-foot
  /// fullscreen detail surface ([AdaptiveDetailPresentationMode.fullscreen]).
  final AdaptiveDetailPresentationMode detailPresentationMode;

  /// Optional global screen-space [Rect] of the card tapped to open [detail],
  /// forwarded to [GlassCardToPopupTransitionOverlayWidget] to drive the
  /// card-to-popup morph transition.
  final Rect? detailOriginGlobalRect;

  @override
  State<AdaptiveExpandableDetailScaffold> createState() =>
      _AdaptiveExpandableDetailScaffoldState();
}

final class _AdaptiveExpandableDetailScaffoldState
    extends State<AdaptiveExpandableDetailScaffold> {
  late final FocusScopeNode _masterFocusScopeNode;
  late final FocusScopeNode _detailFocusScopeNode;
  FocusNode? _previousMasterFocusNode;

  @override
  void initState() {
    super.initState();
    _masterFocusScopeNode = FocusScopeNode(
      debugLabel: 'expandable_detail_master_scope',
    );
    _detailFocusScopeNode = FocusScopeNode(
      debugLabel: 'expandable_detail_content_scope',
    );
    if (widget.detail != null &&
        widget.detailPresentationMode ==
            AdaptiveDetailPresentationMode.fullscreen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            widget.detail != null &&
            _detailFocusScopeNode.context != null) {
          _focusScopeOrFirstDescendant(_detailFocusScopeNode);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant AdaptiveExpandableDetailScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool hadDetail = oldWidget.detail != null;
    final bool hasDetail = widget.detail != null;

    if (!hadDetail && hasDetail) {
      // WHY: Capture the originating interactive master FocusNode (for example,
      // poster card #N) before the detail overlay or fullscreen pane takes
      // focus, so closing detail via BACK returns D-Pad focus to the exact
      // same card rather than a bare FocusScopeNode.
      final FocusNode? currentFocus = FocusManager.instance.primaryFocus;
      if (currentFocus != null &&
          currentFocus is! FocusScopeNode &&
          currentFocus.context != null &&
          !_isDescendantOfDetailScope(currentFocus)) {
        _previousMasterFocusNode = currentFocus;
      }

      if (widget.detailPresentationMode ==
          AdaptiveDetailPresentationMode.fullscreen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              widget.detail != null &&
              _detailFocusScopeNode.context != null) {
            _focusScopeOrFirstDescendant(_detailFocusScopeNode);
          }
        });
      }
    } else if (hadDetail && !hasDetail) {
      // WHY: Restore focus after the frame in which Master exits Offstage so
      // the originating card's RenderObject and FocusNode are active again. If
      // the list refreshed while detail was open and the original card was
      // disposed, fall back cleanly to the first focusable descendant inside
      // `_masterFocusScopeNode` so focus never strands on a dead or bare node.
      final FocusNode? capturedMasterNode = _previousMasterFocusNode;
      _previousMasterFocusNode = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.detail != null) {
          return;
        }
        if (_isLiveFocusableNode(capturedMasterNode)) {
          capturedMasterNode!.requestFocus();
          return;
        }
        if (_masterFocusScopeNode.context != null) {
          _focusScopeOrFirstDescendant(_masterFocusScopeNode);
        }
      });
    }
  }

  /// Returns `true` when [node] is still attached to an active mounted
  /// [FocusScopeNode] and eligible to receive D-Pad focus.
  ///
  /// Checking `node.parent != null` and `node.context?.mounted ?? false`
  /// guards against detached `FocusNode` instances whose stale `context`
  /// reference has not yet been cleared by Flutter's `FocusAttachment.detach`.
  bool _isLiveFocusableNode(FocusNode? node) {
    return node != null &&
        node is! FocusScopeNode &&
        node.canRequestFocus &&
        !node.skipTraversal &&
        node.parent != null &&
        (node.context?.mounted ?? false);
  }

  /// Transfers focus into [scopeNode] and advances onto a live interactive
  /// descendant whenever [scopeNode] has no remembered non-scope focused child,
  /// ensuring a visible TV focus ring instead of landing on a bare container.
  void _focusScopeOrFirstDescendant(FocusScopeNode scopeNode) {
    if (scopeNode.context == null) {
      return;
    }

    FocusNode? rememberedLeaf = scopeNode.focusedChild;
    while (rememberedLeaf is FocusScopeNode) {
      rememberedLeaf = rememberedLeaf.focusedChild;
    }
    if (_isLiveFocusableNode(rememberedLeaf)) {
      rememberedLeaf!.requestFocus();
      return;
    }

    for (final FocusNode descendant in scopeNode.traversalDescendants) {
      if (_isLiveFocusableNode(descendant)) {
        descendant.requestFocus();
        return;
      }
    }

    scopeNode.requestFocus();
    scopeNode.nextFocus();
  }

  bool _isDescendantOfDetailScope(FocusNode node) {
    FocusNode? ancestor = node.parent;
    while (ancestor != null) {
      if (identical(ancestor, _detailFocusScopeNode)) {
        return true;
      }
      ancestor = ancestor.parent;
    }
    return false;
  }

  @override
  void dispose() {
    _masterFocusScopeNode.dispose();
    _detailFocusScopeNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasDetail = widget.detail != null;
    final bool isFullscreenMode =
        widget.detailPresentationMode ==
        AdaptiveDetailPresentationMode.fullscreen;
    final Duration transitionDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.paneTransition;

    return PopScope(
      canPop: !hasDetail,
      onPopInvokedWithResult: (bool didPop, Object? popResult) {
        if (!didPop && hasDetail) {
          widget.onCloseDetail();
        }
      },
      child: LayoutBuilder(
        builder: (BuildContext layoutContext, BoxConstraints constraints) {
          final OpenfinBreakpoint activeBreakpoint =
              OpenfinBreakpoint.fromWidth(constraints.maxWidth);
          final bool isSplitLayout = OpenfinBreakpoint.isSplitLayoutForViewport(
            viewportWidth: constraints.maxWidth,
            viewportHeight: constraints.maxHeight,
          );
          final bool shouldUseSplitDetail =
              !isFullscreenMode &&
              isSplitLayout &&
              widget.detailPresentationMode ==
                  AdaptiveDetailPresentationMode.adaptive;
          final bool isPopupOverlayActive =
              !isFullscreenMode && !shouldUseSplitDetail && hasDetail;
          final bool isExpanded =
              activeBreakpoint == OpenfinBreakpoint.expanded;
          final double horizontalPadding = isSplitLayout
              ? (isExpanded ? OpenfinSpacing.extraLarge : OpenfinSpacing.medium)
              : OpenfinSpacing.small;
          final double paneGutter = isExpanded
              ? OpenfinSpacing.large
              : OpenfinSpacing.medium;
          // WHY: On TV form factor, the hosting TV shell already owns overscan
          // margins and outer shell padding so the content pane matches the
          // Left Glass Navigation Rail's exact vertical height.
          final EdgeInsets outerPadding = context.isTvFormFactor
              ? EdgeInsets.zero
              : EdgeInsets.fromLTRB(
                  horizontalPadding,
                  isSplitLayout
                      ? OpenfinSpacing.small
                      : OpenfinSpacing.extraSmall,
                  horizontalPadding,
                  isSplitLayout ? OpenfinSpacing.medium : OpenfinSpacing.small,
                );

          return SafeArea(
            bottom: false,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: OpenfinSpacing.expandedMaxContentWidth,
                    ),
                    child: Padding(
                      padding: outerPadding,
                      child: isFullscreenMode
                          ? Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                // WHY: Retaining Master inside `Offstage` +
                                // `TickerMode(enabled: false)` while fullscreen
                                // TV Detail is open preserves exact grid/rail
                                // scroll offsets and guarantees 0 active
                                // `BackdropFilter` layers underneath Detail.
                                Offstage(
                                  offstage: hasDetail,
                                  child: TickerMode(
                                    enabled: !hasDetail,
                                    child: FocusScope(
                                      node: _masterFocusScopeNode,
                                      canRequestFocus: !hasDetail,
                                      descendantsAreFocusable: !hasDetail,
                                      child: GlassSurfaceWidget(
                                        enableBlur: !hasDetail,
                                        borderRadius: OpenfinRadius.pane,
                                        child: widget.master,
                                      ),
                                    ),
                                  ),
                                ),
                                AnimatedSwitcher(
                                  duration: transitionDuration,
                                  switchInCurve: OpenfinMotion.standardCurve,
                                  switchOutCurve: OpenfinMotion.standardCurve,
                                  child: hasDetail
                                      ? FocusScope(
                                          key: const ValueKey<String>(
                                            'expandable_fullscreen_detail_scope',
                                          ),
                                          node: _detailFocusScopeNode,
                                          autofocus: true,
                                          onKeyEvent:
                                              (FocusNode node, KeyEvent event) {
                                                if (event is KeyDownEvent &&
                                                    (event.logicalKey ==
                                                            LogicalKeyboardKey
                                                                .goBack ||
                                                        event.logicalKey ==
                                                            LogicalKeyboardKey
                                                                .escape)) {
                                                  widget.onCloseDetail();
                                                  return KeyEventResult.handled;
                                                }
                                                return KeyEventResult.ignored;
                                              },
                                          child: GlassSurfaceWidget(
                                            key: const ValueKey<String>(
                                              'expandable_fullscreen_detail_pane',
                                            ),
                                            borderRadius: OpenfinRadius.pane,
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: <Widget>[
                                                GlassDetailPaneHeaderWidget(
                                                  title: widget.detailTitle,
                                                  closeLabel:
                                                      widget.closeDetailLabel,
                                                  closeTooltip:
                                                      widget.closeDetailTooltip,
                                                  onClose: widget.onCloseDetail,
                                                ),
                                                Expanded(child: widget.detail!),
                                              ],
                                            ),
                                          ),
                                        )
                                      : const SizedBox.shrink(
                                          key: ValueKey<String>(
                                            'expandable_fullscreen_detail_closed',
                                          ),
                                        ),
                                ),
                              ],
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Expanded(
                                  flex: shouldUseSplitDetail && hasDetail
                                      ? OpenfinSpacing.masterPaneFlex
                                      : 1,
                                  child: FocusScope(
                                    node: _masterFocusScopeNode,
                                    child: GlassSurfaceWidget(
                                      // WHY: Disable Master pane
                                      // `BackdropFilter` while the elevated
                                      // compact/popup detail overlay is active
                                      // so simultaneous blur layers stay
                                      // `<= 2` (settled popup + Floating Dock).
                                      enableBlur: !isPopupOverlayActive,
                                      borderRadius: OpenfinRadius.pane,
                                      child: widget.master,
                                    ),
                                  ),
                                ),
                                if (shouldUseSplitDetail &&
                                    hasDetail) ...<Widget>[
                                  SizedBox(width: paneGutter),
                                  Expanded(
                                    flex: OpenfinSpacing.detailPaneFlex,
                                    child: FocusScope(
                                      node: _detailFocusScopeNode,
                                      child: GlassSurfaceWidget(
                                        key: const ValueKey<String>(
                                          'expandable_split_detail_pane',
                                        ),
                                        borderRadius: OpenfinRadius.pane,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: <Widget>[
                                            GlassDetailPaneHeaderWidget(
                                              title: widget.detailTitle,
                                              closeLabel:
                                                  widget.closeDetailLabel,
                                              closeTooltip:
                                                  widget.closeDetailTooltip,
                                              onClose: widget.onCloseDetail,
                                            ),
                                            Expanded(child: widget.detail!),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ),
                ),
                // WHY: Keep `GlassCardToPopupTransitionOverlayWidget` mounted
                // whenever popup presentation is active so dismissing `detail`
                // to `null` plays the smooth reverse collapse animation before
                // unmounting cleanly on `AnimationStatus.dismissed`.
                if (!isFullscreenMode && !shouldUseSplitDetail)
                  Positioned.fill(
                    child: GlassCardToPopupTransitionOverlayWidget(
                      detail: widget.detail,
                      detailTitle: widget.detailTitle,
                      closeDetailLabel: widget.closeDetailLabel,
                      closeDetailTooltip: widget.closeDetailTooltip,
                      originGlobalRect: widget.detailOriginGlobalRect,
                      onCloseDetail: widget.onCloseDetail,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
