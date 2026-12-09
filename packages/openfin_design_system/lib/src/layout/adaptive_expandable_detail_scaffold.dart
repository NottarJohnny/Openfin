import 'package:material_ui/material_ui.dart';

import '../components/surfaces/glass_surface_widget.dart';
import '../theme/openfin_theme_context_extension.dart';
import '../tokens/glass_surface_level.dart';
import '../tokens/openfin_breakpoint.dart';
import '../tokens/openfin_radius.dart';
import '../tokens/openfin_spacing.dart';
import 'glass_detail_pane_header_widget.dart';

/// Adaptive Master-Detail shell optimized for media browsing grids where the
/// Master grid occupies full width until an item is selected.
///
/// ### Responsive & GPU Blur Behavior
/// - **No selection (`detail == null`)**: renders [master] full-width in both
///   portrait and landscape viewports inside a single `GlassSurfaceWidget`
///   aligned with the bottom `SafeArea` and `OpenfinSpacing.small` margin
///   matching `FloatingGlassDockWidget`.
/// - **Landscape split (`width >= 600dp && width > height`) with selection**:
///   transitions to a `38%` Master / `62%` Detail split layout with a
///   [GlassDetailPaneHeaderWidget] Close control that dismisses Detail back to
///   full width.
/// - **Portrait or compact (`< 600dp` or portrait) with selection**: keeps
///   [master] mounted underneath so its exact scroll offset is preserved, and
///   presents [detail] inside a dismissible `GlassSurfaceLevel.elevated` modal
///   popup supporting Close button, barrier tap, and system Back (`PopScope`).
final class AdaptiveExpandableDetailScaffold extends StatelessWidget {
  /// Creates an [AdaptiveExpandableDetailScaffold].
  const AdaptiveExpandableDetailScaffold({
    required this.master,
    required this.detail,
    required this.onCloseDetail,
    required this.closeDetailTooltip,
    this.detailTitle,
    this.closeDetailLabel,
    super.key,
  });

  /// Scrim opacity dimming the Master grid behind the compact Detail popup.
  static const double _compactBarrierAlpha = 0.56;

  /// Maximum width of the compact/portrait Detail popup dialog.
  static const double _compactDialogMaxWidth = 520.0;

  /// Maximum height fraction of the compact/portrait Detail popup dialog.
  static const double _compactDialogMaxHeightFactor = 0.84;

  /// Primary browse subtree (for example, the Catalogue poster grid).
  final Widget master;

  /// Selected item Detail subtree, or `null` when no item is selected.
  final Widget? detail;

  /// Callback invoked when the user dismisses Detail via Close button, barrier
  /// tap (portrait/compact), or system Back gesture.
  final VoidCallback onCloseDetail;

  /// Localized accessibility tooltip for the Detail Close control.
  final String closeDetailTooltip;

  /// Optional localized title rendered in the Detail header bar.
  final String? detailTitle;

  /// Optional concise visible label beside the Detail Close icon.
  final String? closeDetailLabel;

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
                            flex: isSplitLayout && hasDetail
                                ? OpenfinSpacing.masterPaneFlex
                                : 1,
                            child: GlassSurfaceWidget(
                              borderRadius: OpenfinRadius.pane,
                              child: master,
                            ),
                          ),
                          if (isSplitLayout && hasDetail) ...<Widget>[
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
                if (!isSplitLayout && hasDetail)
                  Positioned.fill(
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        GestureDetector(
                          key: const ValueKey<String>(
                            'expandable_compact_detail_barrier',
                          ),
                          behavior: HitTestBehavior.opaque,
                          onTap: onCloseDetail,
                          child: ColoredBox(
                            color: layoutContext.openfinGlassTheme.canvasColor
                                .withValues(alpha: _compactBarrierAlpha),
                          ),
                        ),
                        Center(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              OpenfinSpacing.medium,
                              OpenfinSpacing.medium,
                              OpenfinSpacing.medium,
                              layoutContext.openfinDockBottomInset,
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: _compactDialogMaxWidth,
                                maxHeight:
                                    constraints.maxHeight *
                                    _compactDialogMaxHeightFactor,
                              ),
                              child: GlassSurfaceWidget(
                                key: const ValueKey<String>(
                                  'expandable_compact_detail_popup',
                                ),
                                level: GlassSurfaceLevel.elevated,
                                borderRadius: OpenfinRadius.extraLarge,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    GlassDetailPaneHeaderWidget(
                                      title: detailTitle,
                                      closeLabel: closeDetailLabel,
                                      closeTooltip: closeDetailTooltip,
                                      onClose: onCloseDetail,
                                    ),
                                    Flexible(child: detail!),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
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
