import 'package:material_ui/material_ui.dart';

import '../components/surfaces/glass_surface_widget.dart';
import '../tokens/openfin_breakpoint.dart';
import '../tokens/openfin_radius.dart';
import '../tokens/openfin_spacing.dart';
import 'adaptive_detail_presentation_mode.dart';
import 'glass_card_to_popup_transition_overlay_widget.dart';
import 'glass_detail_pane_header_widget.dart';

/// Adaptive Master-Detail shell optimized for media browsing grids and
/// horizontal carousel hubs where the Master pane occupies full width until an
/// item is selected.
///
/// ### Responsive & GPU Blur Behavior
/// - **No selection (`detail == null`)**: renders [master] full-width in both
///   portrait and landscape viewports inside a single `GlassSurfaceWidget`
///   aligned with the bottom `SafeArea` and `OpenfinSpacing.small` margin
///   matching `FloatingGlassDockWidget`.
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
final class AdaptiveExpandableDetailScaffold extends StatelessWidget {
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
  /// ([AdaptiveDetailPresentationMode.adaptive]) or always present Detail as a
  /// centered elevated Glass popup
  /// ([AdaptiveDetailPresentationMode.popupAlways]).
  final AdaptiveDetailPresentationMode detailPresentationMode;

  /// Optional global screen-space [Rect] of the card tapped to open [detail],
  /// forwarded to [GlassCardToPopupTransitionOverlayWidget] to drive the
  /// card-to-popup morph transition.
  final Rect? detailOriginGlobalRect;

  @override
  Widget build(BuildContext context) {
    final bool hasDetail = detail != null;

    return PopScope(
      canPop: !hasDetail,
      onPopInvokedWithResult: (bool didPop, Object? popResult) {
        if (!didPop && hasDetail) {
          onCloseDetail();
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
              isSplitLayout &&
              detailPresentationMode == AdaptiveDetailPresentationMode.adaptive;
          final bool isPopupOverlayActive = !shouldUseSplitDetail && hasDetail;
          final bool isExpanded =
              activeBreakpoint == OpenfinBreakpoint.expanded;
          final double horizontalPadding = isSplitLayout
              ? (isExpanded ? OpenfinSpacing.extraLarge : OpenfinSpacing.medium)
              : OpenfinSpacing.small;
          final double paneGutter = isExpanded
              ? OpenfinSpacing.large
              : OpenfinSpacing.medium;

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
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        isSplitLayout
                            ? OpenfinSpacing.small
                            : OpenfinSpacing.extraSmall,
                        horizontalPadding,
                        isSplitLayout
                            ? OpenfinSpacing.medium
                            : OpenfinSpacing.small,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Expanded(
                            flex: shouldUseSplitDetail && hasDetail
                                ? OpenfinSpacing.masterPaneFlex
                                : 1,
                            child: GlassSurfaceWidget(
                              // WHY: Disable Master pane `BackdropFilter` while
                              // the elevated compact/popup detail overlay is
                              // active so simultaneous blur layers stay `<= 2`
                              // (settled popup + Floating Glass Dock).
                              enableBlur: !isPopupOverlayActive,
                              borderRadius: OpenfinRadius.pane,
                              child: master,
                            ),
                          ),
                          if (shouldUseSplitDetail && hasDetail) ...<Widget>[
                            SizedBox(width: paneGutter),
                            Expanded(
                              flex: OpenfinSpacing.detailPaneFlex,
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
                                      title: detailTitle,
                                      closeLabel: closeDetailLabel,
                                      closeTooltip: closeDetailTooltip,
                                      onClose: onCloseDetail,
                                    ),
                                    Expanded(child: detail!),
                                  ],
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
                if (!shouldUseSplitDetail)
                  Positioned.fill(
                    child: GlassCardToPopupTransitionOverlayWidget(
                      detail: detail,
                      detailTitle: detailTitle,
                      closeDetailLabel: closeDetailLabel,
                      closeDetailTooltip: closeDetailTooltip,
                      originGlobalRect: detailOriginGlobalRect,
                      onCloseDetail: onCloseDetail,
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
