import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../components/focus/glass_focus_frame_widget.dart';
import '../theme/openfin_contrast_resolver.dart';
import '../theme/openfin_theme_context_extension.dart';
import '../tokens/openfin_motion.dart';
import '../tokens/openfin_radius.dart';
import '../tokens/openfin_spacing.dart';
import 'glass_dock_destination.dart';

/// Individual D-Pad-focusable destination pill rendered inside
/// `GlassNavigationRailWidget`.
///
/// Extracted into its own dedicated `Widget` class so each destination manages
/// its own focus ring, `SELECT`/`RIGHT` activation, and overflow-safe label
/// reveal during rail expand/collapse transitions.
final class GlassNavigationRailItemWidget extends StatelessWidget {
  /// Creates a [GlassNavigationRailItemWidget].
  const GlassNavigationRailItemWidget({
    required this.destination,
    required this.isSelected,
    required this.isExpanded,
    required this.onSelected,
    this.focusNode,
    this.autofocus = false,
    this.onMoveRight,
    this.onFocusChange,
    super.key,
  });

  /// Minimum inner width (`112dp`) required before rendering the text label
  /// alongside the icon so mid-animation width transitions never overflow.
  static const double _minimumWidthForLabel = 112.0;

  /// Destination metadata (`id`, `icon`, `selectedIcon`, `label`).
  final GlassDockDestination destination;

  /// Whether this destination is currently active in the TV shell.
  final bool isSelected;

  /// Whether the hosting rail is currently expanded to show destination labels.
  final bool isExpanded;

  /// Callback invoked when the user activates this destination via `SELECT`,
  /// `ENTER`, or pointer click.
  final VoidCallback onSelected;

  /// Optional focus node controlled by the parent rail for deterministic focus
  /// targeting when returning from page content.
  final FocusNode? focusNode;

  /// Whether this rail item requests focus automatically on initial mount.
  final bool autofocus;

  /// Callback invoked when the user presses D-Pad `RIGHT` from this rail item
  /// to move focus into the active destination's content area.
  final VoidCallback? onMoveRight;

  /// Optional callback notified when this rail item gains or loses focus.
  final ValueChanged<bool>? onFocusChange;

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.arrowRight) {
      onMoveRight?.call();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;
    final Duration transitionDuration = context.isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.navigationRailTransition;

    final Color activeForegroundColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(
          colorScheme.primary,
        );
    final Color inactiveForegroundColor = isReducedTransparencyActive
        ? colorScheme.onSurface
        : colorScheme.onSurfaceVariant;
    final Color effectiveForegroundColor = isSelected
        ? activeForegroundColor
        : inactiveForegroundColor;
    final String effectiveSemanticsLabel =
        destination.semanticsLabel ?? destination.label;

    return Semantics(
      button: true,
      selected: isSelected,
      label: effectiveSemanticsLabel,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _handleKeyEvent,
        child: GlassFocusFrameWidget(
          borderRadius: OpenfinRadius.pill,
          ensureVisibleOnFocus: false,
          onFocusChange: onFocusChange,
          child: Material(
            key: ValueKey<String>('navigation_rail_item_${destination.id}'),
            color: Colors.transparent,
            child: InkWell(
              focusNode: focusNode,
              autofocus: autofocus,
              borderRadius: OpenfinRadius.pill,
              onTap: onSelected,
              child: LayoutBuilder(
                builder:
                    (BuildContext layoutContext, BoxConstraints constraints) {
                      final bool showLabel =
                          isExpanded &&
                          constraints.maxWidth >= _minimumWidthForLabel;

                      return AnimatedContainer(
                        duration: transitionDuration,
                        curve: OpenfinMotion.dockExpandCurve,
                        constraints: const BoxConstraints(
                          minWidth: OpenfinSpacing.minimumTouchTarget,
                          minHeight: OpenfinSpacing.minimumTouchTarget,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: showLabel
                              ? OpenfinSpacing.medium
                              : OpenfinSpacing.small,
                          vertical: OpenfinSpacing.small,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.primary
                              : Colors.transparent,
                          borderRadius: OpenfinRadius.pill,
                        ),
                        child: Row(
                          mainAxisAlignment: showLabel
                              ? MainAxisAlignment.start
                              : MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              isSelected
                                  ? destination.selectedIcon
                                  : destination.icon,
                              size: OpenfinSpacing.standardIconSize,
                              color: effectiveForegroundColor,
                            ),
                            if (showLabel) ...<Widget>[
                              const SizedBox(width: OpenfinSpacing.small),
                              Expanded(
                                child: Text(
                                  destination.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  softWrap: false,
                                  style: textTheme.labelLarge?.copyWith(
                                    color: effectiveForegroundColor,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
