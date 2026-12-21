import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import 'media_detail_credit_row_data.dart';
import 'media_detail_credit_row_widget.dart';

/// Reusable zero-blur subtle-tinted Liquid Glass container grouping non-empty
/// [MediaDetailCreditRowWidget] entries (`Director(s)`/`Creator(s)`,
/// `Writer(s)`, `Studio(s)`/`Network(s)`).
///
/// Collapses to `SizedBox.shrink()` when [rows] is empty so zero dead vertical
/// space is introduced. Strictly uses zero `BackdropFilter` layers and honors
/// Reduced Transparency mode via `subtleSurface` tokens.
final class MediaDetailKeyCreditsBlockWidget extends StatelessWidget {
  /// Creates a [MediaDetailKeyCreditsBlockWidget].
  const MediaDetailKeyCreditsBlockWidget({required this.rows, super.key});

  /// Ordered Key Credit rows to render inside the Glass block.
  final List<MediaDetailCreditRowData> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }

    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;

    final Color fillColor = glassTheme.subtleSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color borderColor = glassTheme.subtleSurface.resolveBorderColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: OpenfinRadius.medium,
        border: Border.all(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OpenfinSpacing.medium,
          vertical: OpenfinSpacing.small,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (
              int rowIndex = 0;
              rowIndex < rows.length;
              rowIndex += 1
            ) ...<Widget>[
              if (rowIndex > 0)
                const SizedBox(height: OpenfinSpacing.extraSmall),
              MediaDetailCreditRowWidget(row: rows[rowIndex]),
            ],
          ],
        ),
      ),
    );
  }
}
