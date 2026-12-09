import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Reusable side-by-side minimum/maximum numeric input row used inside the
/// Catalogue Filter Popup for Release Year, TMDB Rating, and Runtime ranges.
final class CatalogueRangeInputRowWidget extends StatelessWidget {
  /// Creates a [CatalogueRangeInputRowWidget].
  const CatalogueRangeInputRowWidget({
    required this.sectionTitle,
    required this.minLabel,
    required this.maxLabel,
    required this.minController,
    required this.maxController,
    this.minHintText,
    this.maxHintText,
    this.errorText,
    this.allowDecimal = false,
    super.key,
  });

  /// Localized section heading rendered above the min/max fields.
  final String sectionTitle;

  /// Localized label for the minimum bound input.
  final String minLabel;

  /// Localized label for the maximum bound input.
  final String maxLabel;

  /// Controller for the minimum bound field.
  final TextEditingController minController;

  /// Controller for the maximum bound field.
  final TextEditingController maxController;

  /// Optional placeholder hint for the minimum bound field.
  final String? minHintText;

  /// Optional placeholder hint for the maximum bound field.
  final String? maxHintText;

  /// Optional inline validation error displayed below the pair.
  final String? errorText;

  /// Whether decimal input is allowed (e.g. TMDB ratings `7.5`).
  final bool allowDecimal;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final TextInputType keyboardType = TextInputType.numberWithOptions(
      decimal: allowDecimal,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          sectionTitle,
          style: textTheme.titleSmall?.copyWith(color: colorScheme.onSurface),
        ),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: GlassTextFieldWidget(
                label: minLabel,
                controller: minController,
                hintText: minHintText,
                keyboardType: keyboardType,
              ),
            ),
            const SizedBox(width: OpenfinSpacing.small),
            Expanded(
              child: GlassTextFieldWidget(
                label: maxLabel,
                controller: maxController,
                hintText: maxHintText,
                keyboardType: keyboardType,
              ),
            ),
          ],
        ),
        if (errorText != null && errorText!.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.extraExtraSmall),
          Text(
            errorText!,
            style: textTheme.bodySmall?.copyWith(color: colorScheme.error),
          ),
        ],
      ],
    );
  }
}
