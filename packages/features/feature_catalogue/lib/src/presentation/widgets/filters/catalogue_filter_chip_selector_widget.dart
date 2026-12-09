import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Reusable titled wrap of selectable [GlassChipWidget] options used inside
/// the Catalogue Filter Popup for Sort, Genre, and Original Language selection.
final class CatalogueFilterChipSelectorWidget<T> extends StatelessWidget {
  /// Creates a [CatalogueFilterChipSelectorWidget].
  const CatalogueFilterChipSelectorWidget({
    required this.sectionTitle,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
    this.statusMessage,
    super.key,
  });

  /// Localized heading displayed above the chip wrap.
  final String sectionTitle;

  /// Ordered `(value, label)` pairs rendered as Glass chips.
  final List<({T value, String label})> options;

  /// Currently active value.
  final T selectedValue;

  /// Callback invoked when the user taps an option chip.
  final ValueChanged<T> onSelected;

  /// Optional inline status notice (for example while loading genres or if
  /// genre loading failed).
  final String? statusMessage;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          sectionTitle,
          style: textTheme.titleSmall?.copyWith(color: colorScheme.onSurface),
        ),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        if (statusMessage != null &&
            statusMessage!.trim().isNotEmpty) ...<Widget>[
          Text(
            statusMessage!,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.extraSmall),
        ],
        Wrap(
          spacing: OpenfinSpacing.extraSmall,
          runSpacing: OpenfinSpacing.extraSmall,
          children: <Widget>[
            for (final ({T value, String label}) option in options)
              GlassChipWidget(
                label: option.label,
                isSelected: option.value == selectedValue,
                onSelected: () => onSelected(option.value),
              ),
          ],
        ),
      ],
    );
  }
}
