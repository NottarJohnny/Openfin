// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_catalogue_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class FeatureCatalogueLocalizationsEn extends FeatureCatalogueLocalizations {
  FeatureCatalogueLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get catalogueTabMovies => 'Movies';

  @override
  String get catalogueTabSeries => 'Series';

  @override
  String get catalogueTabForYou => 'For You';

  @override
  String get catalogueSearchHint => 'Search titles…';

  @override
  String get catalogueSearchClearTooltip => 'Clear search';

  @override
  String get catalogueFilterButtonLabel => 'Filters';

  @override
  String get catalogueFilterButtonTooltip => 'Open discovery filters';

  @override
  String get catalogueFilterDisabledDuringSearchTooltip =>
      'Filters are unavailable while searching';

  @override
  String get catalogueFilterDisabledOnForYouTooltip =>
      'Filters apply to Movies and Series discovery';

  @override
  String get catalogueFilterDialogTitle => 'Sort & Filter';

  @override
  String get catalogueFilterDialogCloseTooltip => 'Close filters';

  @override
  String get catalogueFilterApplyAction => 'Apply';

  @override
  String get catalogueFilterResetAction => 'Reset';

  @override
  String get catalogueFilterSortSectionTitle => 'Sort by';

  @override
  String get catalogueSortPopularityDesc => 'Popularity (High to Low)';

  @override
  String get catalogueSortPopularityAsc => 'Popularity (Low to High)';

  @override
  String get catalogueSortReleaseDateDesc => 'Release Date (Newest)';

  @override
  String get catalogueSortReleaseDateAsc => 'Release Date (Oldest)';

  @override
  String get catalogueSortRatingDesc => 'TMDB Rating (Highest)';

  @override
  String get catalogueSortRatingAsc => 'TMDB Rating (Lowest)';

  @override
  String get catalogueSortTitleAsc => 'Title (A–Z)';

  @override
  String get catalogueSortTitleDesc => 'Title (Z–A)';

  @override
  String get catalogueFilterGenreSectionTitle => 'Genre';

  @override
  String get catalogueFilterGenreAllOption => 'All Genres';

  @override
  String get catalogueFilterGenreLoading => 'Loading genres…';

  @override
  String get catalogueFilterGenreLoadFailed =>
      'Unable to load genres right now.';

  @override
  String get catalogueFilterReleaseYearSectionTitle => 'Release Year';

  @override
  String get catalogueFilterYearFromLabel => 'From';

  @override
  String get catalogueFilterYearToLabel => 'To';

  @override
  String get catalogueFilterYearHint => 'e.g. 2010';

  @override
  String get catalogueFilterRatingSectionTitle => 'TMDB Rating (0–10)';

  @override
  String get catalogueFilterRatingMinLabel => 'Minimum';

  @override
  String get catalogueFilterRatingMaxLabel => 'Maximum';

  @override
  String get catalogueFilterRatingHint => 'e.g. 7.5';

  @override
  String get catalogueFilterMinVoteCountLabel => 'Minimum Vote Count';

  @override
  String get catalogueFilterMinVoteCountHint => 'e.g. 100';

  @override
  String get catalogueFilterRuntimeSectionTitle => 'Runtime (minutes)';

  @override
  String get catalogueFilterRuntimeMinLabel => 'Min minutes';

  @override
  String get catalogueFilterRuntimeMaxLabel => 'Max minutes';

  @override
  String get catalogueFilterRuntimeHint => 'e.g. 90';

  @override
  String get catalogueFilterOriginalLanguageSectionTitle => 'Original Language';

  @override
  String get catalogueFilterLanguageAnyOption => 'Any Language';

  @override
  String get catalogueLanguageEnglish => 'English';

  @override
  String get catalogueLanguageFrench => 'French';

  @override
  String get catalogueLanguageJapanese => 'Japanese';

  @override
  String get catalogueLanguageKorean => 'Korean';

  @override
  String get catalogueLanguageSpanish => 'Spanish';

  @override
  String get catalogueLanguageGerman => 'German';

  @override
  String get catalogueLanguageItalian => 'Italian';

  @override
  String get catalogueLanguagePortuguese => 'Portuguese';

  @override
  String get catalogueLanguageChinese => 'Chinese';

  @override
  String get catalogueLanguageHindi => 'Hindi';

  @override
  String get catalogueValidationInvalidNumber => 'Enter a valid number.';

  @override
  String get catalogueValidationYearRangeInvalid =>
      'Start year cannot exceed end year.';

  @override
  String get catalogueValidationRatingOutOfBounds =>
      'Rating must be between 0 and 10.';

  @override
  String get catalogueValidationRatingRangeInvalid =>
      'Minimum rating cannot exceed maximum rating.';

  @override
  String get catalogueValidationVoteCountNegative =>
      'Vote count must be 0 or greater.';

  @override
  String get catalogueValidationRuntimeNegative =>
      'Runtime must be 0 or greater.';

  @override
  String get catalogueValidationRuntimeRangeInvalid =>
      'Minimum runtime cannot exceed maximum runtime.';

  @override
  String get catalogueStatusAvailable => 'Available';

  @override
  String get catalogueStatusPartiallyAvailable => 'Partial';

  @override
  String get catalogueStatusRequested => 'Requested';

  @override
  String get catalogueStatusPending => 'Pending';

  @override
  String get catalogueDetailCloseTooltip => 'Close detail';

  @override
  String get catalogueDetailCloseLabel => 'Close';

  @override
  String get catalogueDetailMediaTypeMovie => 'Movie';

  @override
  String get catalogueDetailMediaTypeSeries => 'TV Series';

  @override
  String get catalogueDetailUnrated => 'Unrated';

  @override
  String get catalogueDetailNoOverview =>
      'No synopsis is available for this title yet.';

  @override
  String get catalogueDetailPreviewNotice =>
      'Preview card — full details and Seerr request actions will plug into this slot in an upcoming update.';

  @override
  String get catalogueForYouTrendingTitle => 'Trending on Seerr';

  @override
  String get catalogueForYouEmptyTitle => 'No For You sections enabled';

  @override
  String get catalogueForYouEmptyMessage =>
      'Enable the Seerr Trending section in Modules & Feature Flags, or use search and Movies/Series tabs.';

  @override
  String get catalogueOpenModulesSettingsAction => 'Open Modules Settings';

  @override
  String get cataloguePaginationLoading => 'Loading more titles…';

  @override
  String get cataloguePaginationError => 'Couldn\'t load the next page.';

  @override
  String get cataloguePaginationRetryAction => 'Retry';

  @override
  String get catalogueUnconfiguredTitle => 'Seerr is not configured';

  @override
  String get catalogueUnconfiguredMessage =>
      'Connect your Seerr server in Settings → Integrations to browse, search, and filter the global catalogue.';

  @override
  String get catalogueOpenIntegrationsAction => 'Open Integrations';

  @override
  String get catalogueAuthExpiredTitle => 'Seerr session expired';

  @override
  String get catalogueAuthExpiredMessage =>
      'Your Seerr session or permissions are no longer valid. Sign in again in Settings → Integrations.';

  @override
  String get catalogueReauthenticateAction => 'Reconnect Seerr';

  @override
  String get catalogueErrorTitle => 'Unable to load catalogue';

  @override
  String get catalogueRetryAction => 'Retry';

  @override
  String get catalogueEmptySearchTitle => 'No matching titles';

  @override
  String get catalogueEmptySearchMessage =>
      'No results matched your search query in this tab.';

  @override
  String get catalogueClearSearchAction => 'Clear Search';

  @override
  String get catalogueEmptyFilteredTitle => 'No titles match these filters';

  @override
  String get catalogueEmptyFilteredMessage =>
      'Try broadening your criteria or resetting all discovery filters.';

  @override
  String get catalogueResetFiltersAction => 'Reset Filters';

  @override
  String get catalogueEmptyDiscoveryTitle => 'Nothing to display yet';

  @override
  String get catalogueEmptyDiscoveryMessage =>
      'Seerr returned no items for this catalogue feed.';

  @override
  String get catalogueRefreshAction => 'Refresh';

  @override
  String get catalogueErrorOffline =>
      'Could not reach your Seerr server. Check your network connection and server address.';

  @override
  String get catalogueErrorTimeout =>
      'Your Seerr server took too long to respond. Try again in a moment.';

  @override
  String get catalogueErrorTls =>
      'TLS certificate verification failed while connecting to Seerr.';

  @override
  String get catalogueErrorUnauthorized =>
      'Your Seerr session has expired. Please reconnect in Settings → Integrations.';

  @override
  String get catalogueErrorForbidden =>
      'Your Seerr account does not have permission to view this catalogue.';

  @override
  String get catalogueErrorUnexpected =>
      'Seerr returned an unexpected response.';

  @override
  String get catalogueErrorConnectorUnconfigured =>
      'No Seerr catalogue connector is active in this app build.';
}
