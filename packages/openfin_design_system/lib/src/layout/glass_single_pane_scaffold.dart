import 'package:material_ui/material_ui.dart';

import '../components/surfaces/glass_surface_widget.dart';
import '../theme/openfin_theme_context_extension.dart';
import '../tokens/glass_surface_level.dart';
import '../tokens/openfin_breakpoint.dart';
import '../tokens/openfin_radius.dart';
import '../tokens/openfin_spacing.dart';

/// Unified single-pane Glass layout shell for top-level Openfin destinations
/// and full-pane states that do not split into Master-Detail columns (such as
/// unconfigured-server recovery pages, connection status views, or full-bleed
/// single-column modules).
///
/// ### Full-Bleed Glass Underlay & Dock Clearance Invariant
/// - Matches `AdaptiveMasterDetailScaffold`'s exact responsive outer geometry
///   across compact/portrait and landscape `medium`/`expanded` viewports.
/// - Extends its outer [GlassSurfaceWidget] (`Layer 1` of the GPU blur budget)
///   beneath `FloatingGlassDockWidget` down to the bottom [SafeArea] with
///   `OpenfinSpacing.small` outer margin, matching `FloatingGlassDockWidget`'s
///   bottom inset and eliminating premature cutoffs above the dock.
/// - When [centerContent] is `true`, automatically reserves
///   `context.openfinDockBottomInset` inside an internal scrollable viewport so
///   centered content sits optically balanced above the dock on tall viewports
///   and scrolls cleanly without occlusion on short viewports.
/// - When [centerContent] is `false`, renders [child] directly inside the
///   full-bleed [GlassSurfaceWidget] so scrollable callers (e.g., `ListView`,
///   `CustomScrollView`) can apply `context.openfinDockBottomInset` inside
///   their own scroll padding.
final class GlassSinglePaneScaffold extends StatelessWidget {
  /// Creates a [GlassSinglePaneScaffold].
  const GlassSinglePaneScaffold({
    required this.child,
    this.centerContent = false,
    this.contentPadding = const EdgeInsets.all(OpenfinSpacing.medium),
    this.surfaceLevel = GlassSurfaceLevel.regular,
    super.key,
  });

  /// Primary content displayed inside the full-bleed Glass pane.
  final Widget child;

  /// Whether [child] should be wrapped in a dock-aware centered
  /// [SingleChildScrollView] that clears `FloatingGlassDockWidget` internally.
  ///
  /// Defaults to `false` for callers that provide their own scrollable content.
  final bool centerContent;

  /// Base inner padding applied around [child] when [centerContent] is `true`.
  ///
  /// `context.openfinDockBottomInset` is automatically added to
  /// `contentPadding.bottom` so content never sits behind the floating dock.
  final EdgeInsets contentPadding;

  /// Visual Glass depth tier used for the outer [GlassSurfaceWidget].
  ///
  /// Defaults to [GlassSurfaceLevel.regular] (`Layer 1` of the GPU blur
  /// budget), matching `AdaptiveMasterDetailScaffold`.
  final GlassSurfaceLevel surfaceLevel;

  @override
  Widget build(BuildContext context) {
    final double bottomDockInset = context.openfinDockBottomInset;
    final EdgeInsets resolvedPadding = contentPadding.copyWith(
      bottom: contentPadding.bottom + bottomDockInset,
    );

    final Widget paneBody = centerContent
        ? LayoutBuilder(
            builder:
                (BuildContext innerContext, BoxConstraints innerConstraints) {
                  // Subtracting resolvedPadding.vertical (which includes
                  // bottomDockInset) from minHeight ensures the Center widget
                  // positions its child optically centered in the visible area
                  // *above* FloatingGlassDockWidget on tall viewports, while
                  // still allowing smooth vertical scrolling without overflow
                  // when the viewport is shorter than the content.
                  final double minContentWidth =
                      (innerConstraints.maxWidth - resolvedPadding.horizontal)
                          .clamp(0.0, double.infinity);
                  final double minContentHeight =
                      (innerConstraints.maxHeight - resolvedPadding.vertical)
                          .clamp(0.0, double.infinity);

                  return SingleChildScrollView(
                    padding: resolvedPadding,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: minContentWidth,
                        minHeight: minContentHeight,
                      ),
                      child: Center(child: child),
                    ),
                  );
                },
          )
        : child;

    return LayoutBuilder(
      builder: (BuildContext layoutContext, BoxConstraints constraints) {
        final OpenfinBreakpoint activeBreakpoint = OpenfinBreakpoint.fromWidth(
          constraints.maxWidth,
        );
        final bool isSplitLayout = OpenfinBreakpoint.isSplitLayoutForViewport(
          viewportWidth: constraints.maxWidth,
          viewportHeight: constraints.maxHeight,
        );

        final GlassSurfaceWidget glassPane = GlassSurfaceWidget(
          level: surfaceLevel,
          borderRadius: OpenfinRadius.pane,
          child: paneBody,
        );

        // SafeArea(bottom: true) paired with OpenfinSpacing.small bottom
        // padding aligns the Layer-1 Glass surface with
        // FloatingGlassDockWidget's bottom safe-area inset across both portrait
        // and landscape viewports so panes never touch the bottom screen edge.
        if (isSplitLayout) {
          final double outerHorizontalPadding =
              activeBreakpoint == OpenfinBreakpoint.expanded
              ? OpenfinSpacing.extraLarge
              : OpenfinSpacing.medium;
          // WHY: On TV form factor, the hosting TV shell already applies
          // overscan margins and outer shell padding around the Left Glass
          // Navigation Rail + content row. Using EdgeInsets.zero aligns the
          // content pane's top and bottom edges pixel-for-pixel with the rail.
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
                  child: SizedBox.expand(child: glassPane),
                ),
              ),
            ),
          );
        }

        return SafeArea(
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
            child: SizedBox.expand(child: glassPane),
          ),
        );
      },
    );
  }
}
