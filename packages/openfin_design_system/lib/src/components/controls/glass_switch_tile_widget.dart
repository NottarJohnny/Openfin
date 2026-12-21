import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../focus/glass_focus_frame_widget.dart';
import '../surfaces/glass_surface_widget.dart';

/// Accessible (`>= 48dp` touch area), zero-blur Glass preference row pairing a
/// leading icon, localized title, optional subtitle, and interactive [Switch].
final class GlassSwitchTileWidget extends StatelessWidget {
  /// Creates a [GlassSwitchTileWidget].
  const GlassSwitchTileWidget({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
    super.key,
  });

  /// Primary localized preference label.
  final String title;

  /// Optional supporting explanation displayed beneath [title].
  final String? subtitle;

  /// Optional leading icon illustrating the setting.
  final IconData? icon;

  /// Current boolean value of the switch.
  final bool value;

  /// Callback invoked when the row or switch is toggled, or `null` when
  /// disabled.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      label: title,
      child: GlassFocusFrameWidget(
        borderRadius: OpenfinRadius.large,
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.subtle,
          enableBlur: false,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: OpenfinRadius.large,
              onTap: onChanged != null ? () => onChanged!(!value) : null,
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
                      if (icon != null) ...<Widget>[
                        Icon(
                          icon,
                          size: OpenfinSpacing.standardIconSize,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: OpenfinSpacing.small),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title,
                              style: textTheme.titleMedium?.copyWith(
                                color: colorScheme.onSurface,
                              ),
                            ),
                            if (subtitle != null) ...<Widget>[
                              const SizedBox(
                                height: OpenfinSpacing.extraExtraSmall,
                              ),
                              Text(
                                subtitle!,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: OpenfinSpacing.small),
                      // Exclude the inner Switch from D-Pad focus traversal so
                      // the entire tile behaves as a clean single-stop toggle.
                      ExcludeFocus(
                        child: Switch(value: value, onChanged: onChanged),
                      ),
                    ],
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
