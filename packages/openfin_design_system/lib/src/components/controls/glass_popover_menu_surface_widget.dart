import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';
import 'glass_popover_menu_item_data.dart';
import 'glass_popover_menu_tile_widget.dart';

/// Elevated Liquid Glass surface container shared by anchored popover menus
/// across Openfin (including episode action menus and video player HUD menus).
///
/// Automatically respects Openfin's global Reduced Transparency mode via
/// [GlassSurfaceWidget] (`GlassSurfaceLevel.elevated`) and constrains height
/// with internal vertical scrolling so dense menus never clip off-screen.
final class GlassPopoverMenuSurfaceWidget extends StatelessWidget {
  /// Creates a [GlassPopoverMenuSurfaceWidget].
  const GlassPopoverMenuSurfaceWidget({
    this.title,
    this.items = const <GlassPopoverMenuItemData>[],
    this.customBody,
    this.width = defaultWidth,
    this.maxHeight = defaultMaxHeight,
    this.focusScopeNode,
    this.onDismissAfterSelect,
    this.onDismissRequested,
    super.key,
  });

  /// Default popover width (`248dp`) accommodating localized action labels
  /// cleanly across compact and expanded panes.
  static const double defaultWidth = 248.0;

  /// Default maximum height (`260dp`) before internal vertical scrolling kicks
  /// in.
  static const double defaultMaxHeight = 260.0;

  /// Optional localized header title rendered at the top of the menu.
  final String? title;

  /// Declarative list of menu items rendered when [customBody] is `null`.
  final List<GlassPopoverMenuItemData> items;

  /// Optional custom scrollable body widget overriding [items].
  final Widget? customBody;

  /// Fixed surface width in logical pixels.
  final double width;

  /// Maximum surface height in logical pixels before internal scrolling.
  final double maxHeight;

  /// Optional external [FocusScopeNode] owned by the hosting overlay trigger
  /// so focus can be explicitly transferred into the popover on open (even
  /// inside an [OverlayPortal] outside the current [ModalRoute]).
  final FocusScopeNode? focusScopeNode;

  /// Optional callback invoked when any [GlassPopoverMenuTileWidget] is
  /// activated so the hosting overlay dismisses immediately.
  final VoidCallback? onDismissAfterSelect;

  /// Optional callback invoked when the user presses D-Pad `BACK` or `Escape`
  /// while focus is inside the popover surface.
  ///
  /// Falls back to [onDismissAfterSelect] when omitted so standalone popovers
  /// still consume `BACK` without leaking to underlying detail or shell layers.
  final VoidCallback? onDismissRequested;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final String? trimmedTitle = title?.trim();
    final bool hasHeader = trimmedTitle != null && trimmedTitle.isNotEmpty;

    return FocusScope(
      node: focusScopeNode,
      autofocus: true,
      onKeyEvent: (FocusNode node, KeyEvent event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.goBack ||
                event.logicalKey == LogicalKeyboardKey.escape)) {
          final VoidCallback? dismissCallback =
              onDismissRequested ?? onDismissAfterSelect;
          if (dismissCallback != null) {
            dismissCallback();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: width,
          maxWidth: width,
          maxHeight: maxHeight,
        ),
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.elevated,
          padding: const EdgeInsets.all(OpenfinSpacing.extraSmall),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (hasHeader) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    OpenfinSpacing.small,
                    OpenfinSpacing.extraExtraSmall,
                    OpenfinSpacing.small,
                    OpenfinSpacing.extraSmall,
                  ),
                  child: Text(
                    trimmedTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Divider(
                  height: 1.0,
                  thickness: OpenfinSpacing.glassBorderWidth,
                  color: colorScheme.outlineVariant,
                ),
                const SizedBox(height: OpenfinSpacing.extraExtraSmall),
              ],
              Flexible(
                child: SingleChildScrollView(
                  child:
                      customBody ??
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          for (
                            int itemIndex = 0;
                            itemIndex < items.length;
                            itemIndex++
                          )
                            GlassPopoverMenuTileWidget(
                              item: items[itemIndex],
                              autofocus:
                                  items[itemIndex].isSelected ||
                                  (itemIndex == 0 &&
                                      !items.any(
                                        (GlassPopoverMenuItemData entry) =>
                                            entry.isSelected,
                                      )),
                              onDismissAfterSelect: onDismissAfterSelect,
                            ),
                        ],
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
