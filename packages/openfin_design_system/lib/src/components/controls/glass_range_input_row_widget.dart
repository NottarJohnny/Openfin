import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import 'glass_text_field_widget.dart';

/// Domain-agnostic side-by-side minimum/maximum numeric input row with
/// localized section heading and optional inline validation error text.
///
/// Reused across Glass Filter Popups in `feature_catalogue` and
/// `feature_library` for Release/Premiere Year, Rating, and Runtime ranges.
final class GlassRangeInputRowWidget extends StatelessWidget {
  /// Creates a [GlassRangeInputRowWidget].
  const GlassRangeInputRowWidget({
    required this.sectionTitle,
    required this.minLabel,
    required this.maxLabel,
    required this.minController,
    required this.maxController,
    this.minHintText,
    this.maxHintText,
    this.errorText,
    this.allowDecimal = false,
    this.minFieldKey,
    this.maxFieldKey,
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

  /// Whether decimal input is allowed (for example community ratings `7.5`).
  final bool allowDecimal;

  /// Optional widget key attached to the minimum bound field.
  final Key? minFieldKey;

  /// Optional widget key attached to the maximum bound field.
  final Key? maxFieldKey;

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
                key: minFieldKey,
                label: minLabel,
                controller: minController,
                hintText: minHintText,
                keyboardType: keyboardType,
              ),
            ),
            const SizedBox(width: OpenfinSpacing.small),
            Expanded(
              child: GlassTextFieldWidget(
                key: maxFieldKey,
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
