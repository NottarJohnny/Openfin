import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_button_variant.dart';
import '../../tokens/openfin_spacing.dart';
import 'glass_action_button_widget.dart';
import 'glass_chip_widget.dart';

/// Domain-agnostic titled `Wrap` of selectable [GlassChipWidget] options with
/// optional inline status feedback and retry action.
///
/// Designed for reuse inside Glass Filter Popups across `feature_movies`,
/// `feature_series`, and `feature_catalogue` without coupling to feature
/// domain models.
final class GlassFilterChipSelectorWidget<T> extends StatelessWidget {
  /// Creates a [GlassFilterChipSelectorWidget].
  const GlassFilterChipSelectorWidget({
    required this.sectionTitle,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
    this.statusMessage,
    this.retryActionLabel,
    this.onRetry,
    super.key,
  });

  /// Localized heading displayed above the chip wrap.
  final String sectionTitle;

  /// Ordered `(value, label)` pairs rendered as selectable Glass chips.
  final List<({T value, String label})> options;

  /// Currently active option value.
  final T selectedValue;

  /// Callback invoked when the user taps an option chip.
  final ValueChanged<T> onSelected;

  /// Optional inline status notice (for example while loading metadata or when
  /// a non-blocking metadata request fails).
  final String? statusMessage;

  /// Optional localized label for an inline Retry button rendered next to
  /// [statusMessage] when [onRetry] is also provided.
  final String? retryActionLabel;

  /// Optional callback invoked when the user taps the inline Retry button.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool hasStatusMessage =
        statusMessage != null && statusMessage!.trim().isNotEmpty;
    final bool hasRetryAction =
        onRetry != null &&
        retryActionLabel != null &&
        retryActionLabel!.trim().isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          sectionTitle,
          style: textTheme.titleSmall?.copyWith(color: colorScheme.onSurface),
        ),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        if (hasStatusMessage) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  statusMessage!,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (hasRetryAction) ...<Widget>[
                const SizedBox(width: OpenfinSpacing.small),
                GlassActionButtonWidget(
                  label: retryActionLabel!,
                  icon: Icons.refresh_rounded,
                  variant: GlassButtonVariant.secondary,
                  onPressed: onRetry,
                ),
              ],
            ],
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
