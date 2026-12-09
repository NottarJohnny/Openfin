import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_button_variant.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_action_button_widget.dart';
import '../surfaces/glass_surface_widget.dart';

/// Domain-agnostic, zero-blur bottom pagination footer rendered beneath
/// infinite-scrolling grids during page `N > 1` loading or non-destructive
/// retry recovery.
///
/// Strictly uses `enableBlur: false` so scrolling lists stay within Openfin's
/// `<= 2` active `BackdropFilter` GPU budget.
final class GlassPaginationFooterWidget extends StatelessWidget {
  /// Creates a [GlassPaginationFooterWidget].
  const GlassPaginationFooterWidget({
    required this.isLoadingMore,
    required this.loadingLabel,
    required this.retryActionLabel,
    required this.onRetry,
    this.errorMessage,
    super.key,
  });

  /// Compact circular indicator diameter (`20dp`).
  static const double _spinnerSize = 20.0;

  /// Compact circular indicator stroke thickness (`2.2dp`).
  static const double _spinnerStrokeWidth = 2.2;

  /// `true` while the next page is actively loading.
  final bool isLoadingMore;

  /// Localized progress label displayed alongside the loading spinner.
  final String loadingLabel;

  /// Optional localized error message shown when page `N > 1` fails. When
  /// non-null and [isLoadingMore] is `false`, renders the inline Retry card.
  final String? errorMessage;

  /// Localized Retry button label rendered when [errorMessage] is non-null.
  final String retryActionLabel;

  /// Callback invoked when the user taps the inline Retry button.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    if (isLoadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: OpenfinSpacing.medium),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              width: _spinnerSize,
              height: _spinnerSize,
              child: CircularProgressIndicator(
                strokeWidth: _spinnerStrokeWidth,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(width: OpenfinSpacing.small),
            Text(
              loadingLabel,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (errorMessage != null && errorMessage!.trim().isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OpenfinSpacing.medium,
          vertical: OpenfinSpacing.small,
        ),
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.subtle,
          enableBlur: false,
          borderRadius: OpenfinRadius.medium,
          padding: const EdgeInsets.symmetric(
            horizontal: OpenfinSpacing.medium,
            vertical: OpenfinSpacing.small,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  errorMessage!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: OpenfinSpacing.small),
              GlassActionButtonWidget(
                label: retryActionLabel,
                icon: Icons.refresh_rounded,
                variant: GlassButtonVariant.secondary,
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
