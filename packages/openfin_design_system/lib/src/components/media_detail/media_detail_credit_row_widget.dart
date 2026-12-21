import 'package:material_ui/material_ui.dart';

import 'media_detail_credit_row_data.dart';

/// Reusable, zero-blur compact Key Credit row rendering a subtle localized role
/// label inline with its wrapping comma-separated value list.
///
/// Strictly read-only and accessible via an explicit `Semantics` label
/// (`"{label}: {value}"`).
final class MediaDetailCreditRowWidget extends StatelessWidget {
  /// Creates a [MediaDetailCreditRowWidget].
  const MediaDetailCreditRowWidget({required this.row, super.key});

  /// Pure-UI credit row descriptor.
  final MediaDetailCreditRowData row;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final String effectiveSemanticsLabel =
        row.semanticsLabel ?? '${row.label}: ${row.value}';

    return Semantics(
      container: true,
      label: effectiveSemanticsLabel,
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(
            children: <InlineSpan>[
              TextSpan(
                text: '${row.label}: ',
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              TextSpan(
                text: row.value,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
