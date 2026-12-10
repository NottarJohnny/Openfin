import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/library_tab.dart';
import '../../../l10n/generated/feature_library_localizations.dart';
import '../../../l10n/library_error_message_resolver.dart';

/// Contextual Glass feedback panel handling Library initial-load failures
/// (auth expired `401`/`403`, offline/timeout/TLS), zero-libraries states,
/// and distinct empty states (empty server library vs. zero matches for active
/// search and/or filters).
final class LibraryFeedStatePanelWidget extends StatelessWidget {
  /// Creates a [LibraryFeedStatePanelWidget].
  const LibraryFeedStatePanelWidget({
    required this.activeTab,
    required this.error,
    required this.isAuthExpired,
    required this.hasNoLibraries,
    required this.isSearchActive,
    required this.hasActiveFilters,
    required this.onRetry,
    required this.onOpenIntegrations,
    required this.onClearSearch,
    required this.onResetFilters,
    super.key,
  });

  /// Active Library tab determining Movies vs. Series empty-state copy.
  final LibraryTab activeTab;

  /// Optional initial-load failure error; when `null`, renders a contextual
  /// empty-state panel.
  final OpenfinError? error;

  /// Whether [error] represents a `401`/`403` authentication or permission
  /// failure requiring re-authentication in Settings.
  final bool isAuthExpired;

  /// Whether Jellyfin returned `0` libraries for [activeTab].
  final bool hasNoLibraries;

  /// Whether a search query is currently active.
  final bool isSearchActive;

  /// Whether non-default sort, scope, or filter criteria are currently active.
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
    final FeatureLibraryLocalizations l10n = FeatureLibraryLocalizations.of(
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
      panelTitle = l10n.libraryAuthExpiredTitle;
      panelMessage = l10n.libraryAuthExpiredMessage;
      primaryActionLabel = l10n.libraryReauthenticateAction;
      primaryAction = onOpenIntegrations;
      secondaryActionLabel = l10n.libraryRetryAction;
      secondaryAction = onRetry;
    } else if (error != null) {
      panelIcon = Icons.cloud_off_rounded;
      panelTitle = l10n.libraryErrorTitle;
      panelMessage = LibraryErrorMessageResolver.resolveMessage(
        error: error,
        localizations: l10n,
      );
      primaryActionLabel = l10n.libraryRetryAction;
      primaryAction = onRetry;
      secondaryActionLabel = l10n.libraryOpenIntegrationsAction;
      secondaryAction = onOpenIntegrations;
    } else if (hasNoLibraries) {
      panelIcon = activeTab == LibraryTab.movies
          ? Icons.movie_outlined
          : Icons.tv_outlined;
      panelTitle = activeTab == LibraryTab.movies
          ? l10n.libraryNoMovieLibrariesTitle
          : l10n.libraryNoSeriesLibrariesTitle;
      panelMessage = activeTab == LibraryTab.movies
          ? l10n.libraryNoMovieLibrariesMessage
          : l10n.libraryNoSeriesLibrariesMessage;
      primaryActionLabel = l10n.libraryRefreshAction;
      primaryAction = onRetry;
    } else if (isSearchActive || hasActiveFilters) {
      panelIcon = isSearchActive
          ? Icons.search_off_rounded
          : Icons.filter_alt_off_outlined;
      panelTitle = l10n.libraryEmptyMatchesTitle;
      panelMessage = l10n.libraryEmptyMatchesMessage;
      if (hasActiveFilters) {
        primaryActionLabel = l10n.libraryResetFiltersAction;
        primaryAction = onResetFilters;
        if (isSearchActive) {
          secondaryActionLabel = l10n.libraryClearSearchAction;
          secondaryAction = onClearSearch;
        }
      } else {
        primaryActionLabel = l10n.libraryClearSearchAction;
        primaryAction = onClearSearch;
      }
    } else {
      panelIcon = activeTab == LibraryTab.movies
          ? Icons.movie_outlined
          : Icons.tv_outlined;
      panelTitle = activeTab == LibraryTab.movies
          ? l10n.libraryEmptyMoviesTitle
          : l10n.libraryEmptySeriesTitle;
      panelMessage = activeTab == LibraryTab.movies
          ? l10n.libraryEmptyMoviesMessage
          : l10n.libraryEmptySeriesMessage;
      primaryActionLabel = l10n.libraryRefreshAction;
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
