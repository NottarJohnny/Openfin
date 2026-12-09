import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Non-blocking bottom footer rendered beneath the Catalogue poster grid during
/// infinite-scroll pagination or when page `N > 1` fails to load.
final class CataloguePaginationFooterWidget extends StatelessWidget {
  /// Creates a [CataloguePaginationFooterWidget].
  const CataloguePaginationFooterWidget({
    required this.isLoadingMore,
    required this.paginationError,
    required this.onRetryNextPage,
    super.key,
  });

  /// Size of the compact loading indicator (`20dp`).
  static const double _spinnerSize = 20.0;

  /// Stroke width of the compact loading indicator (`2.2dp`).
  static const double _spinnerStrokeWidth = 2.2;

  /// `true` while page `N > 1` is actively loading.
  final bool isLoadingMore;

  /// Non-null when page `N > 1` failed and an inline Retry action is needed.
  final OpenfinError? paginationError;

  /// Callback re-attempting the failed page without clearing existing items.
  final VoidCallback onRetryNextPage;

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );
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
              l10n.cataloguePaginationLoading,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (paginationError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OpenfinSpacing.medium,
          vertical: OpenfinSpacing.small,
        ),
        child: GlassSurfaceWidget(
          key: const ValueKey<String>('catalogue_pagination_retry_footer'),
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
                  l10n.cataloguePaginationError,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: OpenfinSpacing.small),
              GlassActionButtonWidget(
                label: l10n.cataloguePaginationRetryAction,
                icon: Icons.refresh_rounded,
                variant: GlassButtonVariant.secondary,
                onPressed: onRetryNextPage,
              ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
