import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';

/// Reusable, zero-blur metadata readout row displaying a localized [label]
/// paired with a readable [value] and optional leading [icon].
final class GlassKeyValueRowWidget extends StatelessWidget {
  /// Creates a [GlassKeyValueRowWidget].
  const GlassKeyValueRowWidget({
    required this.label,
    required this.value,
    this.icon,
    super.key,
  });

  /// Localized metadata label (for example `Server URL`, `Account`, `Version`).
  final String label;

  /// Resolved metadata value rendered alongside [label].
  final String value;

  /// Optional leading icon illustrating the metadata field.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: OpenfinSpacing.extraExtraSmall,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(
                top: OpenfinSpacing.extraExtraSmall,
              ),
              child: Icon(
                icon,
                size: OpenfinSpacing.compactIconSize,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: OpenfinSpacing.extraSmall),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label,
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                Text(
                  value,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
