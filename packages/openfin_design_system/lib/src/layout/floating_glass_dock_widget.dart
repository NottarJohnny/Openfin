import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../components/surfaces/glass_surface_widget.dart';
import '../theme/openfin_theme_context_extension.dart';
import '../tokens/glass_surface_level.dart';
import '../tokens/openfin_motion.dart';
import '../tokens/openfin_radius.dart';
import '../tokens/openfin_spacing.dart';
import 'glass_dock_destination.dart';

/// Ultra-compact floating bottom Glass pill dock (`Layer 2` of Openfin's GPU
/// blur budget).
///
/// ### Visual & Accessibility Contract
/// - Accepts a generic ordered list of [GlassDockDestination] entries so the
///   same widget powers both the Phase 1 preview tabs and future dynamic
///   `ModuleRegistry` destinations.
/// - Inactive destinations render **icons only** to keep the floating pill
///   compact and unobtrusive; **only the active destination** smoothly expands
///   to display its localized text label alongside its selected icon.
/// - Handles empty destination lists cleanly (`SizedBox.shrink()`) and clamps
///   out-of-range [selectedIndex] values safely so live module toggles never
///   crash.
/// - Enforces `>= 48dp` interactive touch targets, WCAG AA ink contrast,
///   mobile haptic feedback, and zero horizontal overflow down to `360dp`
///   widths with elevated text scaling.
final class FloatingGlassDockWidget extends StatelessWidget {
  /// Creates a [FloatingGlassDockWidget].
  const FloatingGlassDockWidget({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.enableHaptics = true,
    super.key,
  });

  /// Maximum width allowed for the active destination's expanded label so the
  /// compact floating dock never overflows on narrow (`360dp`) screens even
  /// under elevated accessibility text scaling.
  static const double _maxActiveLabelWidth = 112.0;

  /// Horizontal outer safety margin keeping the floating dock inset from
  /// narrow screen edges.
  static const double _outerHorizontalMargin = OpenfinSpacing.medium;

  /// Ordered list of active destinations displayed inside the dock.
  final List<GlassDockDestination> destinations;

  /// Zero-based index of the currently selected destination.
  final int selectedIndex;

  /// Callback invoked when the user taps a destination.
  final ValueChanged<int> onDestinationSelected;

  /// Whether tapping a destination triggers light mobile selection haptics.
  final bool enableHaptics;

  /// Computes the total vertical bottom clearance (in logical pixels) that
  /// scrollable lists and detail panes should reserve via `GlassDockInsetScope`
  /// so their bottom items remain visible and tappable above the floating dock.
  static double totalReservedHeight(BuildContext context) {
    final double systemBottomPadding = MediaQuery.paddingOf(context).bottom;
    return OpenfinSpacing.floatingDockHeight +
        OpenfinSpacing.floatingDockBottomMargin +
        OpenfinSpacing.floatingDockScrollClearance +
        systemBottomPadding;
  }

  @override
  Widget build(BuildContext context) {
    if (destinations.isEmpty) {
      return const SizedBox.shrink();
    }

    // Clamp index defensively so dynamic removal of a trailing destination
    // during runtime hot-toggling can never throw a RangeError.
    final int safeSelectedIndex = selectedIndex.clamp(
      0,
      destinations.length - 1,
    );
    final double viewportWidth = MediaQuery.sizeOf(context).width;
    final double maxDockWidth = (viewportWidth - (_outerHorizontalMargin * 2))
        .clamp(OpenfinSpacing.minimumTouchTarget, double.infinity);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          _outerHorizontalMargin,
          0,
          _outerHorizontalMargin,
          OpenfinSpacing.floatingDockBottomMargin,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: OpenfinSpacing.floatingDockHeight,
              maxWidth: maxDockWidth,
            ),
            child: GlassSurfaceWidget(
              level: GlassSurfaceLevel.dock,
              borderRadius: OpenfinRadius.dock,
              padding: const EdgeInsets.symmetric(
                horizontal: OpenfinSpacing.floatingDockHorizontalPadding,
                vertical: OpenfinSpacing.floatingDockVerticalPadding,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (
                      int destinationIndex = 0;
                      destinationIndex < destinations.length;
                      destinationIndex++
                    )
                      _buildDestinationItem(
                        context: context,
                        destination: destinations[destinationIndex],
                        destinationIndex: destinationIndex,
                        isSelected: destinationIndex == safeSelectedIndex,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDestinationItem({
    required BuildContext context,
    required GlassDockDestination destination,
    required int destinationIndex,
    required bool isSelected,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Duration transitionDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.dockTransition;

    final Color activeBackgroundColor = colorScheme.primary;
    final Color activeForegroundColor = colorScheme.onPrimary;
    final Color inactiveForegroundColor = colorScheme.onSurfaceVariant;
    final String effectiveSemanticsLabel =
        destination.semanticsLabel ?? destination.label;

    return Semantics(
      button: true,
      selected: isSelected,
      label: effectiveSemanticsLabel,
      child: Tooltip(
        message: destination.label,
        child: Material(
          key: ValueKey<String>('floating_dock_item_${destination.id}'),
          color: Colors.transparent,
          child: InkWell(
            borderRadius: OpenfinRadius.pill,
            onTap: () => _handleDestinationTap(destinationIndex),
            child: AnimatedContainer(
              duration: transitionDuration,
              curve: OpenfinMotion.dockExpandCurve,
              constraints: const BoxConstraints(
                minWidth: OpenfinSpacing.minimumTouchTarget,
                minHeight: OpenfinSpacing.minimumTouchTarget,
              ),
              padding: EdgeInsets.symmetric(
                horizontal: isSelected
                    ? OpenfinSpacing.floatingDockActiveItemHorizontalPadding
                    : OpenfinSpacing.floatingDockInactiveItemHorizontalPadding,
              ),
              decoration: BoxDecoration(
                color: isSelected ? activeBackgroundColor : Colors.transparent,
                borderRadius: OpenfinRadius.pill,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    isSelected ? destination.selectedIcon : destination.icon,
                    size: OpenfinSpacing.standardIconSize,
                    color: isSelected
                        ? activeForegroundColor
                        : inactiveForegroundColor,
                  ),
                  AnimatedSize(
                    duration: transitionDuration,
                    curve: OpenfinMotion.dockExpandCurve,
                    alignment: Alignment.centerLeft,
                    child: isSelected
                        ? Padding(
                            padding: const EdgeInsets.only(
                              left: OpenfinSpacing.floatingDockIconLabelGap,
                            ),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: _maxActiveLabelWidth,
                              ),
                              child: Text(
                                destination.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                softWrap: false,
                                style: textTheme.labelLarge?.copyWith(
                                  color: activeForegroundColor,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleDestinationTap(int destinationIndex) {
    if (enableHaptics) {
      unawaited(HapticFeedback.selectionClick());
    }
    onDestinationSelected(destinationIndex);
  }
}
