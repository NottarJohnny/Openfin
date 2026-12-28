import 'package:material_ui/material_ui.dart';

import '../components/focus/glass_focus_frame_widget.dart';
import '../components/surfaces/glass_surface_widget.dart';
import '../tokens/glass_surface_level.dart';
import '../tokens/openfin_radius.dart';
import '../tokens/openfin_spacing.dart';

/// Zero-blur header bar rendered at the top of expandable Detail panes and
/// dismissible Glass Detail popups, pairing an optional title with an
/// accessible `>= 48dp` Close button.
final class GlassDetailPaneHeaderWidget extends StatelessWidget {
  /// Creates a [GlassDetailPaneHeaderWidget].
  const GlassDetailPaneHeaderWidget({
    required this.onClose,
    required this.closeTooltip,
    this.title,
    this.closeLabel,
    super.key,
  });

  /// Callback invoked when the user taps the Close control.
  final VoidCallback onClose;

  /// Localized accessibility tooltip and semantic label for the Close control.
  final String closeTooltip;

  /// Optional localized heading displayed on the leading edge of the header.
  final String? title;

  /// Optional concise visible label rendered alongside the close icon.
  final String? closeLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.small,
        OpenfinSpacing.small,
        OpenfinSpacing.extraSmall,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: title != null && title!.trim().isNotEmpty
                ? Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(width: OpenfinSpacing.small),
          Semantics(
            button: true,
            label: closeTooltip,
            child: Tooltip(
              message: closeTooltip,
              child: GlassFocusFrameWidget(
                borderRadius: OpenfinRadius.pill,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: OpenfinRadius.pill,
                    onTap: onClose,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: OpenfinSpacing.minimumTouchTarget,
                        minHeight: OpenfinSpacing.minimumTouchTarget,
                      ),
                      child: Center(
                        child: GlassSurfaceWidget(
                          level: GlassSurfaceLevel.subtle,
                          enableBlur: false,
                          borderRadius: OpenfinRadius.pill,
                          padding: EdgeInsets.symmetric(
                            horizontal: closeLabel != null
                                ? OpenfinSpacing.small
                                : OpenfinSpacing.extraSmall,
                            vertical: OpenfinSpacing.extraSmall,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.close_rounded,
                                size: OpenfinSpacing.standardIconSize,
                                color: colorScheme.onSurface,
                              ),
                              if (closeLabel != null &&
                                  closeLabel!.trim().isNotEmpty) ...<Widget>[
                                const SizedBox(
                                  width: OpenfinSpacing.extraExtraSmall,
                                ),
                                Text(
                                  closeLabel!,
                                  style: textTheme.labelLarge?.copyWith(
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
