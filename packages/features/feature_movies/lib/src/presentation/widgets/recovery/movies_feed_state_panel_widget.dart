import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_movies_localizations.dart';
import '../../../l10n/movies_error_message_resolver.dart';

/// Contextual Glass feedback panel handling Movies initial-load failures
/// (auth expired `401`/`403`, offline/timeout/TLS) and distinct empty states
/// (empty server library vs. zero matches for active search and/or filters).
final class MoviesFeedStatePanelWidget extends StatelessWidget {
  /// Creates a [MoviesFeedStatePanelWidget].
  const MoviesFeedStatePanelWidget({
    required this.error,
    required this.isAuthExpired,
    required this.isSearchActive,
    required this.hasActiveFilters,
    required this.onRetry,
    required this.onOpenIntegrations,
    required this.onClearSearch,
    required this.onResetFilters,
    super.key,
  });

  /// Optional initial-load failure error; when `null`, renders an empty-state
  /// panel tailored to server-empty vs. active search/filter zero-match.
  final OpenfinError? error;

  /// Whether [error] represents a `401`/`403` authentication or permission
  /// failure requiring re-authentication in Settings.
  final bool isAuthExpired;

  /// Whether a search query is currently active.
  final bool isSearchActive;

  /// Whether non-default sort/filter criteria are currently active.
  final bool hasActiveFilters;

  /// Callback retrying the failed or empty initial load.
  final VoidCallback onRetry;

  /// Callback deep-linking directly to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  /// Callback clearing the active search query.
  final VoidCallback onClearSearch;

  /// Callback resetting active filter criteria back to defaults.
  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    final FeatureMoviesLocalizations l10n = FeatureMoviesLocalizations.of(
      context,
    );
    final double dockInset = context.openfinDockBottomInset;

    final IconData panelIcon;
    final String panelTitle;
    final String panelMessage;
    final String primaryActionLabel;
    final VoidCallback primaryAction;
    String? secondaryActionLabel;
    VoidCallback? secondaryAction;

    if (error != null && isAuthExpired) {
      panelIcon = Icons.lock_clock_outlined;
      panelTitle = l10n.moviesAuthExpiredTitle;
      panelMessage = l10n.moviesAuthExpiredMessage;
      primaryActionLabel = l10n.moviesReauthenticateAction;
      primaryAction = onOpenIntegrations;
    } else if (error != null) {
      panelIcon = Icons.cloud_off_rounded;
      panelTitle = l10n.moviesErrorTitle;
      panelMessage = MoviesErrorMessageResolver.resolveMessage(
        error: error,
        localizations: l10n,
      );
      primaryActionLabel = l10n.moviesRetryAction;
      primaryAction = onRetry;
      secondaryActionLabel = l10n.moviesOpenIntegrationsAction;
      secondaryAction = onOpenIntegrations;
    } else if (isSearchActive || hasActiveFilters) {
      panelIcon = isSearchActive
          ? Icons.search_off_rounded
          : Icons.filter_alt_off_outlined;
      panelTitle = l10n.moviesEmptyMatchesTitle;
      panelMessage = l10n.moviesEmptyMatchesMessage;
      if (hasActiveFilters) {
        primaryActionLabel = l10n.moviesClearFiltersAction;
        primaryAction = onResetFilters;
        if (isSearchActive) {
          secondaryActionLabel = l10n.moviesClearSearchAction;
          secondaryAction = onClearSearch;
        }
      } else {
        primaryActionLabel = l10n.moviesClearSearchAction;
        primaryAction = onClearSearch;
      }
    } else {
      panelIcon = Icons.movie_outlined;
      panelTitle = l10n.moviesEmptyLibraryTitle;
      panelMessage = l10n.moviesEmptyLibraryMessage;
      primaryActionLabel = l10n.moviesRefreshAction;
      primaryAction = onRetry;
    }

    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: dockInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GlassEmptyStateWidget(
            icon: panelIcon,
            title: panelTitle,
            message: panelMessage,
            actionLabel: primaryActionLabel,
            onActionPressed: primaryAction,
          ),
          if (secondaryActionLabel != null && secondaryAction != null)
            Padding(
              padding: const EdgeInsets.only(bottom: OpenfinSpacing.medium),
              child: GlassActionButtonWidget(
                label: secondaryActionLabel,
                variant: GlassButtonVariant.secondary,
                onPressed: secondaryAction,
              ),
            ),
        ],
      ),
    );
  }
}
