import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../focus/glass_focus_frame_widget.dart';
import '../surfaces/glass_surface_widget.dart';

/// Accessible (`>= 48dp` touch target), **zero-blur** interactive Glass action
/// tile pairing a leading icon badge, localized title, optional subtitle, and
/// optional trailing chevron.
///
/// Supports full keyboard and 10-foot D-Pad focus traversal via [InkWell] while
/// adding zero `BackdropFilter` layers to scrolling containers.
final class GlassActionTileWidget extends StatelessWidget {
  /// Creates a [GlassActionTileWidget].
  const GlassActionTileWidget({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.showTrailingChevron = true,
    this.semanticsLabel,
    super.key,
  });

  /// Opacity applied when [onTap] is `null` to communicate disabled state.
  static const double _disabledOpacity = 0.45;

  /// Subtle primary tint alpha behind the leading icon container.
  static const double _iconBadgeFillAlpha = 0.14;

  /// Subtle primary rim alpha around the leading icon container.
  static const double _iconBadgeBorderAlpha = 0.28;

  /// Leading icon illustrating the action.
  final IconData icon;

  /// Primary localized action title.
  final String title;

  /// Optional localized helper description shown beneath [title].
  final String? subtitle;

  /// Callback invoked when the tile is activated, or `null` when disabled.
  final VoidCallback? onTap;

  /// Displays a trailing `chevron_right` affordance when `true`.
  final bool showTrailingChevron;

  /// Optional screen-reader label overriding [title].
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isEnabled = onTap != null;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: semanticsLabel ?? title,
      child: Opacity(
        opacity: isEnabled ? 1.0 : _disabledOpacity,
        child: GlassFocusFrameWidget(
          borderRadius: OpenfinRadius.large,
          child: GlassSurfaceWidget(
            level: GlassSurfaceLevel.subtle,
            enableBlur: false,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: OpenfinRadius.large,
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: OpenfinSpacing.minimumTouchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: OpenfinSpacing.medium,
                      vertical: OpenfinSpacing.small,
                    ),
                    child: Row(
                      children: <Widget>[
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(
                              alpha: _iconBadgeFillAlpha,
                            ),
                            borderRadius: OpenfinRadius.small,
                            border: Border.all(
                              color: colorScheme.primary.withValues(
                                alpha: _iconBadgeBorderAlpha,
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(
                              OpenfinSpacing.extraSmall,
                            ),
                            child: Icon(
                              icon,
                              size: OpenfinSpacing.standardIconSize,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: OpenfinSpacing.small),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                title,
                                style: textTheme.titleSmall?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              if (subtitle != null &&
                                  subtitle!.trim().isNotEmpty) ...<Widget>[
                                const SizedBox(
                                  height: OpenfinSpacing.extraExtraSmall,
                                ),
                                Text(
                                  subtitle!,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (showTrailingChevron) ...<Widget>[
                          const SizedBox(width: OpenfinSpacing.extraSmall),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: OpenfinSpacing.standardIconSize,
                            color: colorScheme.onSurfaceVariant,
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
    );
  }
}
