import 'package:material_ui/material_ui.dart';

import '../components/focus/glass_focus_frame_widget.dart';
import '../components/surfaces/glass_surface_widget.dart';
import '../theme/openfin_theme_context_extension.dart';
import '../tokens/glass_surface_level.dart';
import '../tokens/openfin_breakpoint.dart';
import '../tokens/openfin_motion.dart';
import '../tokens/openfin_radius.dart';
import '../tokens/openfin_spacing.dart';

/// Unified Adaptive Master-Detail layout shell powering all Openfin content
/// destinations (`Catalogue`, `Movies`, `Series`, `Settings`) across phones,
/// foldables, tablets, desktop, and TV viewports.
///
/// ### Breakpoint, Orientation & GPU Blur Behavior
/// - **Portrait viewports (phones & portrait tablets) and `compact` widths
///   (`< 600dp`)**: renders the Master pane full-width. Selecting an item
///   (`isDetailOpenOnCompact == true`) presents the full-screen Glass Detail
///   pane with a prominent Glass Back bar while keeping the Master subtree
///   mounted inside `Offstage` + `TickerMode(enabled: false)` so its exact
///   scroll offset is preserved AND it paints **0** `BackdropFilter` layers
///   while hidden.
/// - **Landscape `medium` (`600dp – 1024dp`, `width > height`) & landscape
///   `expanded` (`>= 1024dp`, `width > height`)**: renders two floating Glass
///   panes (`GlassSurfaceLevel.regular`, `Layer 1` of the GPU blur budget)
///   side-by-side at a `38%` Master / `62%` Detail ratio over the ambient
///   backdrop, with extra outer breathing room and max-width capping on
///   `expanded`.
final class AdaptiveMasterDetailScaffold extends StatelessWidget {
  /// Creates an [AdaptiveMasterDetailScaffold].
  const AdaptiveMasterDetailScaffold({
    required this.master,
    required this.detail,
    required this.isDetailOpenOnCompact,
    required this.onCompactDetailClosed,
    required this.compactBackLabel,
    required this.compactBackTooltip,
    this.emptyDetail,
    this.compactDetailTitle,
    super.key,
  });

  /// Master list / category navigation subtree.
  final Widget master;

  /// Active Detail view for the currently selected item, or `null` if no item
  /// is selected.
  final Widget? detail;

  /// Optional empty-state widget displayed inside the Detail pane when [detail]
  /// is `null` in split (`medium` / `expanded`) mode.
  final Widget? emptyDetail;

  /// Whether the compact single-pane viewport should currently show the Detail
  /// view above the Master view.
  final bool isDetailOpenOnCompact;

  /// Callback invoked when the user activates the compact Detail Back button or
  /// system Back gesture.
  final VoidCallback onCompactDetailClosed;

  /// Localized visible label for the compact Detail Back button.
  final String compactBackLabel;

  /// Localized accessibility tooltip for the compact Detail Back button.
  final String compactBackTooltip;

  /// Optional localized title rendered alongside the Back button on `compact`
  /// Detail views.
  final String? compactDetailTitle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext layoutContext, BoxConstraints constraints) {
        final OpenfinBreakpoint activeBreakpoint = OpenfinBreakpoint.fromWidth(
          constraints.maxWidth,
        );
        // Side-by-side Master-Detail is strictly exclusive to landscape
        // viewports (`width > height`) of at least `medium` width (`>= 600dp`)
        // so portrait tablets always remain in comfortable single-pane mode.
        final bool isSplitLayout = OpenfinBreakpoint.isSplitLayoutForViewport(
          viewportWidth: constraints.maxWidth,
          viewportHeight: constraints.maxHeight,
        );

        if (isSplitLayout) {
          return _buildSplitLayout(
            context: layoutContext,
            breakpoint: activeBreakpoint,
          );
        }

        return _buildCompactLayout(context: layoutContext);
      },
    );
  }

  Widget _buildCompactLayout({required BuildContext context}) {
    final Widget? resolvedDetailWidget = detail ?? emptyDetail;
    final bool shouldShowCompactDetail =
        isDetailOpenOnCompact && resolvedDetailWidget != null;
    final Duration transitionDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.paneTransition;

    return PopScope(
      canPop: !shouldShowCompactDetail,
      onPopInvokedWithResult: (bool didPop, Object? popResult) {
        if (!didPop && shouldShowCompactDetail) {
          onCompactDetailClosed();
        }
      },
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: context.isTvFormFactor
              ? EdgeInsets.zero
              : const EdgeInsets.fromLTRB(
                  OpenfinSpacing.small,
                  OpenfinSpacing.extraSmall,
                  OpenfinSpacing.small,
                  OpenfinSpacing.small,
                ),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              // Keep Master alive in the widget tree while hidden on compact so
              // scroll controllers preserve exact offsets when returning from
              // Detail, while Offstage ensures 0 BackdropFilter layers paint.
              Offstage(
                offstage: shouldShowCompactDetail,
                child: TickerMode(
                  enabled: !shouldShowCompactDetail,
                  child: GlassSurfaceWidget(
                    borderRadius: OpenfinRadius.pane,
                    child: master,
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: transitionDuration,
                switchInCurve: OpenfinMotion.standardCurve,
                switchOutCurve: OpenfinMotion.standardCurve,
                child: shouldShowCompactDetail
                    ? GlassSurfaceWidget(
                        key: const ValueKey<String>('compact_detail_pane'),
                        borderRadius: OpenfinRadius.pane,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _buildCompactDetailHeader(context),
                            Expanded(child: resolvedDetailWidget),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(
                        key: ValueKey<String>('compact_detail_closed'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactDetailHeader(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OpenfinSpacing.small,
        OpenfinSpacing.small,
        OpenfinSpacing.medium,
        OpenfinSpacing.extraSmall,
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: compactBackTooltip,
            child: Tooltip(
              message: compactBackTooltip,
              child: GlassFocusFrameWidget(
                borderRadius: OpenfinRadius.pill,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: OpenfinRadius.pill,
                    onTap: onCompactDetailClosed,
                    child: GlassSurfaceWidget(
                      level: GlassSurfaceLevel.subtle,
                      enableBlur: false,
                      borderRadius: OpenfinRadius.pill,
                      padding: const EdgeInsets.symmetric(
                        horizontal: OpenfinSpacing.small,
                        vertical: OpenfinSpacing.extraSmall,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: OpenfinSpacing.minimumTouchTarget,
                          minHeight:
                              OpenfinSpacing.minimumTouchTarget -
                              OpenfinSpacing.medium,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.arrow_back_rounded,
                              size: OpenfinSpacing.standardIconSize,
                              color: colorScheme.onSurface,
                            ),
                            const SizedBox(
                              width: OpenfinSpacing.extraExtraSmall,
                            ),
                            Text(
                              compactBackLabel,
                              style: textTheme.labelLarge?.copyWith(
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (compactDetailTitle != null) ...<Widget>[
            const SizedBox(width: OpenfinSpacing.small),
            Expanded(
              child: Text(
                compactDetailTitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSplitLayout({
    required BuildContext context,
    required OpenfinBreakpoint breakpoint,
  }) {
    final bool isExpanded = breakpoint == OpenfinBreakpoint.expanded;
    final double outerHorizontalPadding = isExpanded
        ? OpenfinSpacing.extraLarge
        : OpenfinSpacing.medium;
    final double paneGutter = isExpanded
        ? OpenfinSpacing.large
        : OpenfinSpacing.medium;
    final Widget activeDetailPaneChild =
        detail ?? emptyDetail ?? const SizedBox.shrink();
    // WHY: On TV form factor, the hosting TV shell already owns overscan and
    // outer shell padding so split panes match the Left Navigation Rail height
    // pixel-for-pixel.
    final EdgeInsets outerPadding = context.isTvFormFactor
        ? EdgeInsets.zero
        : EdgeInsets.fromLTRB(
            outerHorizontalPadding,
            OpenfinSpacing.small,
            outerHorizontalPadding,
            OpenfinSpacing.medium,
          );

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: OpenfinSpacing.expandedMaxContentWidth,
          ),
          child: Padding(
            padding: outerPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  flex: OpenfinSpacing.masterPaneFlex,
                  child: FocusTraversalGroup(
                    child: GlassSurfaceWidget(
                      borderRadius: OpenfinRadius.pane,
                      child: master,
                    ),
                  ),
                ),
                SizedBox(width: paneGutter),
                Expanded(
                  flex: OpenfinSpacing.detailPaneFlex,
                  child: FocusTraversalGroup(
                    child: GlassSurfaceWidget(
                      borderRadius: OpenfinRadius.pane,
                      child: activeDetailPaneChild,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
