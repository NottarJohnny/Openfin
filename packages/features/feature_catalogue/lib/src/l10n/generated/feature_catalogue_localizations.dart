import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'feature_catalogue_localizations_en.dart';
import 'feature_catalogue_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of FeatureCatalogueLocalizations
/// returned by `FeatureCatalogueLocalizations.of(context)`.
///
/// Applications need to include `FeatureCatalogueLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/feature_catalogue_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: FeatureCatalogueLocalizations.localizationsDelegates,
///   supportedLocales: FeatureCatalogueLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the FeatureCatalogueLocalizations.supportedLocales
/// property.
abstract class FeatureCatalogueLocalizations {
  FeatureCatalogueLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static FeatureCatalogueLocalizations of(BuildContext context) {
    return Localizations.of<FeatureCatalogueLocalizations>(
      context,
      FeatureCatalogueLocalizations,
    )!;
  }

  static const LocalizationsDelegate<FeatureCatalogueLocalizations> delegate =
      _FeatureCatalogueLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @catalogueTabMovies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get catalogueTabMovies;

  /// No description provided for @catalogueTabSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get catalogueTabSeries;

  /// No description provided for @catalogueTabForYou.
  ///
  /// In en, this message translates to:
  /// **'For You'**
  String get catalogueTabForYou;

  /// No description provided for @catalogueSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search titles…'**
  String get catalogueSearchHint;

  /// No description provided for @catalogueSearchClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get catalogueSearchClearTooltip;

  /// No description provided for @catalogueFilterButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get catalogueFilterButtonLabel;

  /// No description provided for @catalogueFilterButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open discovery filters'**
  String get catalogueFilterButtonTooltip;

  /// No description provided for @catalogueFilterDisabledDuringSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filters are unavailable while searching'**
  String get catalogueFilterDisabledDuringSearchTooltip;

  /// No description provided for @catalogueFilterDisabledOnForYouTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filters apply to Movies and Series discovery'**
  String get catalogueFilterDisabledOnForYouTooltip;

  /// No description provided for @catalogueFilterDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort & Filter'**
  String get catalogueFilterDialogTitle;

  /// No description provided for @catalogueFilterDialogCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close filters'**
  String get catalogueFilterDialogCloseTooltip;

  /// No description provided for @catalogueFilterApplyAction.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get catalogueFilterApplyAction;

  /// No description provided for @catalogueFilterResetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get catalogueFilterResetAction;

  /// No description provided for @catalogueFilterSortSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get catalogueFilterSortSectionTitle;

  /// No description provided for @catalogueSortPopularityDesc.
  ///
  /// In en, this message translates to:
  /// **'Popularity (High to Low)'**
  String get catalogueSortPopularityDesc;

  /// No description provided for @catalogueSortPopularityAsc.
  ///
  /// In en, this message translates to:
  /// **'Popularity (Low to High)'**
  String get catalogueSortPopularityAsc;

  /// No description provided for @catalogueSortReleaseDateDesc.
  ///
  /// In en, this message translates to:
  /// **'Release Date (Newest)'**
  String get catalogueSortReleaseDateDesc;

  /// No description provided for @catalogueSortReleaseDateAsc.
  ///
  /// In en, this message translates to:
  /// **'Release Date (Oldest)'**
  String get catalogueSortReleaseDateAsc;

  /// No description provided for @catalogueSortRatingDesc.
  ///
  /// In en, this message translates to:
  /// **'TMDB Rating (Highest)'**
  String get catalogueSortRatingDesc;

  /// No description provided for @catalogueSortRatingAsc.
  ///
  /// In en, this message translates to:
  /// **'TMDB Rating (Lowest)'**
  String get catalogueSortRatingAsc;

  /// No description provided for @catalogueSortTitleAsc.
  ///
  /// In en, this message translates to:
  /// **'Title (A–Z)'**
  String get catalogueSortTitleAsc;

  /// No description provided for @catalogueSortTitleDesc.
  ///
  /// In en, this message translates to:
  /// **'Title (Z–A)'**
  String get catalogueSortTitleDesc;

  /// No description provided for @catalogueFilterGenreSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get catalogueFilterGenreSectionTitle;

  /// No description provided for @catalogueFilterGenreAllOption.
  ///
  /// In en, this message translates to:
  /// **'All Genres'**
  String get catalogueFilterGenreAllOption;

  /// No description provided for @catalogueFilterGenreLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading genres…'**
  String get catalogueFilterGenreLoading;

  /// No description provided for @catalogueFilterGenreLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to load genres right now.'**
  String get catalogueFilterGenreLoadFailed;

  /// No description provided for @catalogueFilterReleaseYearSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Release Year'**
  String get catalogueFilterReleaseYearSectionTitle;

  /// No description provided for @catalogueFilterYearFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get catalogueFilterYearFromLabel;

  /// No description provided for @catalogueFilterYearToLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get catalogueFilterYearToLabel;

  /// No description provided for @catalogueFilterYearHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2010'**
  String get catalogueFilterYearHint;

  /// No description provided for @catalogueFilterRatingSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'TMDB Rating (0–10)'**
  String get catalogueFilterRatingSectionTitle;

  /// No description provided for @catalogueFilterRatingMinLabel.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get catalogueFilterRatingMinLabel;

  /// No description provided for @catalogueFilterRatingMaxLabel.
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get catalogueFilterRatingMaxLabel;

  /// No description provided for @catalogueFilterRatingHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 7.5'**
  String get catalogueFilterRatingHint;

  /// No description provided for @catalogueFilterMinVoteCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Minimum Vote Count'**
  String get catalogueFilterMinVoteCountLabel;

  /// No description provided for @catalogueFilterMinVoteCountHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 100'**
  String get catalogueFilterMinVoteCountHint;

  /// No description provided for @catalogueFilterRuntimeSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Runtime (minutes)'**
  String get catalogueFilterRuntimeSectionTitle;

  /// No description provided for @catalogueFilterRuntimeMinLabel.
  ///
  /// In en, this message translates to:
  /// **'Min minutes'**
  String get catalogueFilterRuntimeMinLabel;

  /// No description provided for @catalogueFilterRuntimeMaxLabel.
  ///
  /// In en, this message translates to:
  /// **'Max minutes'**
  String get catalogueFilterRuntimeMaxLabel;

  /// No description provided for @catalogueFilterRuntimeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 90'**
  String get catalogueFilterRuntimeHint;

  /// No description provided for @catalogueFilterOriginalLanguageSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Original Language'**
  String get catalogueFilterOriginalLanguageSectionTitle;

  /// No description provided for @catalogueFilterLanguageAnyOption.
  ///
  /// In en, this message translates to:
  /// **'Any Language'**
  String get catalogueFilterLanguageAnyOption;

  /// No description provided for @catalogueLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get catalogueLanguageEnglish;

  /// No description provided for @catalogueLanguageFrench.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get catalogueLanguageFrench;

  /// No description provided for @catalogueLanguageJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get catalogueLanguageJapanese;

  /// No description provided for @catalogueLanguageKorean.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get catalogueLanguageKorean;

  /// No description provided for @catalogueLanguageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get catalogueLanguageSpanish;

  /// No description provided for @catalogueLanguageGerman.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get catalogueLanguageGerman;

  /// No description provided for @catalogueLanguageItalian.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get catalogueLanguageItalian;

  /// No description provided for @catalogueLanguagePortuguese.
  ///
  /// In en, this message translates to:
  /// **'Portuguese'**
  String get catalogueLanguagePortuguese;

  /// No description provided for @catalogueLanguageChinese.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get catalogueLanguageChinese;

  /// No description provided for @catalogueLanguageHindi.
  ///
  /// In en, this message translates to:
  /// **'Hindi'**
  String get catalogueLanguageHindi;

  /// No description provided for @catalogueValidationInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get catalogueValidationInvalidNumber;

  /// No description provided for @catalogueValidationYearRangeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Start year cannot exceed end year.'**
  String get catalogueValidationYearRangeInvalid;

  /// No description provided for @catalogueValidationRatingOutOfBounds.
  ///
  /// In en, this message translates to:
  /// **'Rating must be between 0 and 10.'**
  String get catalogueValidationRatingOutOfBounds;

  /// No description provided for @catalogueValidationRatingRangeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Minimum rating cannot exceed maximum rating.'**
  String get catalogueValidationRatingRangeInvalid;

  /// No description provided for @catalogueValidationVoteCountNegative.
  ///
  /// In en, this message translates to:
  /// **'Vote count must be 0 or greater.'**
  String get catalogueValidationVoteCountNegative;

  /// No description provided for @catalogueValidationRuntimeNegative.
  ///
  /// In en, this message translates to:
  /// **'Runtime must be 0 or greater.'**
  String get catalogueValidationRuntimeNegative;

  /// No description provided for @catalogueValidationRuntimeRangeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Minimum runtime cannot exceed maximum runtime.'**
  String get catalogueValidationRuntimeRangeInvalid;

  /// No description provided for @catalogueStatusAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get catalogueStatusAvailable;

  /// No description provided for @catalogueStatusPartiallyAvailable.
  ///
  /// In en, this message translates to:
  /// **'Partially Available'**
  String get catalogueStatusPartiallyAvailable;

  /// No description provided for @catalogueStatusRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get catalogueStatusRequested;

  /// No description provided for @catalogueStatusProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get catalogueStatusProcessing;

  /// No description provided for @catalogueStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get catalogueStatusPending;

  /// No description provided for @catalogueDetailCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close detail'**
  String get catalogueDetailCloseTooltip;

  /// No description provided for @catalogueDetailCloseLabel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get catalogueDetailCloseLabel;

  /// No description provided for @catalogueDetailMediaTypeMovie.
  ///
  /// In en, this message translates to:
  /// **'Movie'**
  String get catalogueDetailMediaTypeMovie;

  /// No description provided for @catalogueDetailMediaTypeSeries.
  ///
  /// In en, this message translates to:
  /// **'TV Series'**
  String get catalogueDetailMediaTypeSeries;

  /// No description provided for @catalogueDetailUnrated.
  ///
  /// In en, this message translates to:
  /// **'Unrated'**
  String get catalogueDetailUnrated;

  /// No description provided for @catalogueDetailNoOverview.
  ///
  /// In en, this message translates to:
  /// **'No synopsis is available for this title yet.'**
  String get catalogueDetailNoOverview;

  /// No description provided for @catalogueDetailPreviewNotice.
  ///
  /// In en, this message translates to:
  /// **'Preview card — full details and Seerr request actions will plug into this slot in an upcoming update.'**
  String get catalogueDetailPreviewNotice;

  /// No description provided for @catalogueForYouTrendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Trending Now'**
  String get catalogueForYouTrendingTitle;

  /// No description provided for @catalogueForYouRecommendedWatchedTitle.
  ///
  /// In en, this message translates to:
  /// **'Because you watched {title}'**
  String catalogueForYouRecommendedWatchedTitle(String title);

  /// No description provided for @catalogueForYouRecommendedRequestedTitle.
  ///
  /// In en, this message translates to:
  /// **'Because you requested {title}'**
  String catalogueForYouRecommendedRequestedTitle(String title);

  /// No description provided for @catalogueForYouWatchlistTitle.
  ///
  /// In en, this message translates to:
  /// **'My Wishlist'**
  String get catalogueForYouWatchlistTitle;

  /// No description provided for @catalogueForYouRecentRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Recent Requests'**
  String get catalogueForYouRecentRequestsTitle;

  /// No description provided for @catalogueForYouPopularMoviesTitle.
  ///
  /// In en, this message translates to:
  /// **'Popular Movies'**
  String get catalogueForYouPopularMoviesTitle;

  /// No description provided for @catalogueForYouPopularSeriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Popular Series'**
  String get catalogueForYouPopularSeriesTitle;

  /// No description provided for @catalogueForYouUpcomingMoviesTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Movies'**
  String get catalogueForYouUpcomingMoviesTitle;

  /// No description provided for @catalogueForYouUpcomingSeriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Series'**
  String get catalogueForYouUpcomingSeriesTitle;

  /// No description provided for @catalogueForYouSeeAllAction.
  ///
  /// In en, this message translates to:
  /// **'See All'**
  String get catalogueForYouSeeAllAction;

  /// No description provided for @catalogueForYouRailErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Could not load this section right now.'**
  String get catalogueForYouRailErrorMessage;

  /// No description provided for @catalogueForYouRailAuthExpiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr session expired. Reconnect in Settings → Integrations.'**
  String get catalogueForYouRailAuthExpiredMessage;

  /// No description provided for @catalogueForYouOpenSettingsAction.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get catalogueForYouOpenSettingsAction;

  /// No description provided for @catalogueForYouResetCarouselVariantAction.
  ///
  /// In en, this message translates to:
  /// **'Reset Carousel Style'**
  String get catalogueForYouResetCarouselVariantAction;

  /// No description provided for @catalogueForYouEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No For You sections enabled'**
  String get catalogueForYouEmptyTitle;

  /// No description provided for @catalogueForYouEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Enable one or more For You sections in Settings → Modules & Feature Flags, or browse Movies and Series.'**
  String get catalogueForYouEmptyMessage;

  /// No description provided for @catalogueOpenModulesSettingsAction.
  ///
  /// In en, this message translates to:
  /// **'Open Modules Settings'**
  String get catalogueOpenModulesSettingsAction;

  /// No description provided for @cataloguePaginationLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading more titles…'**
  String get cataloguePaginationLoading;

  /// No description provided for @cataloguePaginationError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the next page.'**
  String get cataloguePaginationError;

  /// No description provided for @cataloguePaginationRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get cataloguePaginationRetryAction;

  /// No description provided for @catalogueUnconfiguredTitle.
  ///
  /// In en, this message translates to:
  /// **'Seerr is not configured'**
  String get catalogueUnconfiguredTitle;

  /// No description provided for @catalogueUnconfiguredMessage.
  ///
  /// In en, this message translates to:
  /// **'Connect your Seerr server in Settings → Integrations to browse, search, and filter the global catalogue.'**
  String get catalogueUnconfiguredMessage;

  /// No description provided for @catalogueOpenIntegrationsAction.
  ///
  /// In en, this message translates to:
  /// **'Open Integrations'**
  String get catalogueOpenIntegrationsAction;

  /// No description provided for @catalogueAuthExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Seerr session expired'**
  String get catalogueAuthExpiredTitle;

  /// No description provided for @catalogueAuthExpiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr session or permissions are no longer valid. Sign in again in Settings → Integrations.'**
  String get catalogueAuthExpiredMessage;

  /// No description provided for @catalogueReauthenticateAction.
  ///
  /// In en, this message translates to:
  /// **'Reconnect Seerr'**
  String get catalogueReauthenticateAction;

  /// No description provided for @catalogueErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to load catalogue'**
  String get catalogueErrorTitle;

  /// No description provided for @catalogueRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get catalogueRetryAction;

  /// No description provided for @catalogueEmptySearchTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching titles'**
  String get catalogueEmptySearchTitle;

  /// No description provided for @catalogueEmptySearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No results matched your search query in this tab.'**
  String get catalogueEmptySearchMessage;

  /// No description provided for @catalogueClearSearchAction.
  ///
  /// In en, this message translates to:
  /// **'Clear Search'**
  String get catalogueClearSearchAction;

  /// No description provided for @catalogueEmptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'No titles match these filters'**
  String get catalogueEmptyFilteredTitle;

  /// No description provided for @catalogueEmptyFilteredMessage.
  ///
  /// In en, this message translates to:
  /// **'Try broadening your criteria or resetting all discovery filters.'**
  String get catalogueEmptyFilteredMessage;

  /// No description provided for @catalogueResetFiltersAction.
  ///
  /// In en, this message translates to:
  /// **'Reset Filters'**
  String get catalogueResetFiltersAction;

  /// No description provided for @catalogueEmptyDiscoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to display yet'**
  String get catalogueEmptyDiscoveryTitle;

  /// No description provided for @catalogueEmptyDiscoveryMessage.
  ///
  /// In en, this message translates to:
  /// **'Seerr returned no items for this catalogue feed.'**
  String get catalogueEmptyDiscoveryMessage;

  /// No description provided for @catalogueRefreshAction.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get catalogueRefreshAction;

  /// No description provided for @catalogueRefreshTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh catalogue'**
  String get catalogueRefreshTooltip;

  /// No description provided for @catalogueErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'Could not reach your Seerr server. Check your network connection and server address.'**
  String get catalogueErrorOffline;

  /// No description provided for @catalogueErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr server took too long to respond. Try again in a moment.'**
  String get catalogueErrorTimeout;

  /// No description provided for @catalogueErrorTls.
  ///
  /// In en, this message translates to:
  /// **'TLS certificate verification failed while connecting to Seerr.'**
  String get catalogueErrorTls;

  /// No description provided for @catalogueErrorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr session has expired. Please reconnect in Settings → Integrations.'**
  String get catalogueErrorUnauthorized;

  /// No description provided for @catalogueErrorForbidden.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr account does not have permission to view this catalogue.'**
  String get catalogueErrorForbidden;

  /// No description provided for @catalogueErrorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Seerr returned an unexpected response.'**
  String get catalogueErrorUnexpected;

  /// No description provided for @catalogueErrorConnectorUnconfigured.
  ///
  /// In en, this message translates to:
  /// **'No Seerr catalogue connector is active in this app build.'**
  String get catalogueErrorConnectorUnconfigured;

  /// No description provided for @catalogueDetailActionRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get catalogueDetailActionRequest;

  /// No description provided for @catalogueDetailActionRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get catalogueDetailActionRequested;

  /// No description provided for @catalogueDetailActionPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get catalogueDetailActionPending;

  /// No description provided for @catalogueDetailActionRequestMissingSeasons.
  ///
  /// In en, this message translates to:
  /// **'Request Missing Seasons'**
  String get catalogueDetailActionRequestMissingSeasons;

  /// No description provided for @catalogueDetailActionRequestSeason.
  ///
  /// In en, this message translates to:
  /// **'Request Season {seasonNumber}'**
  String catalogueDetailActionRequestSeason(int seasonNumber);

  /// No description provided for @catalogueDetailActionAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get catalogueDetailActionAvailable;

  /// No description provided for @catalogueDetailActionOpenOnJellyfin.
  ///
  /// In en, this message translates to:
  /// **'Open on Jellyfin'**
  String get catalogueDetailActionOpenOnJellyfin;

  /// No description provided for @catalogueDetailBadgeOnJellyfin.
  ///
  /// In en, this message translates to:
  /// **'On Jellyfin'**
  String get catalogueDetailBadgeOnJellyfin;

  /// No description provided for @catalogueDetailTooltipCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel pending request'**
  String get catalogueDetailTooltipCancelRequest;

  /// No description provided for @catalogueDetailTooltipRemoveMedia.
  ///
  /// In en, this message translates to:
  /// **'Remove from Seerr'**
  String get catalogueDetailTooltipRemoveMedia;

  /// No description provided for @catalogueDetailTooltipRequestRemoval.
  ///
  /// In en, this message translates to:
  /// **'Request removal'**
  String get catalogueDetailTooltipRequestRemoval;

  /// No description provided for @catalogueDetailSeeMore.
  ///
  /// In en, this message translates to:
  /// **'See more'**
  String get catalogueDetailSeeMore;

  /// No description provided for @catalogueDetailSeeLess.
  ///
  /// In en, this message translates to:
  /// **'See less'**
  String get catalogueDetailSeeLess;

  /// No description provided for @catalogueDetailSeasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Season {seasonNumber}'**
  String catalogueDetailSeasonLabel(int seasonNumber);

  /// No description provided for @catalogueDetailSpecialsLabel.
  ///
  /// In en, this message translates to:
  /// **'Specials'**
  String get catalogueDetailSpecialsLabel;

  /// No description provided for @catalogueDetailSeasonsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 season} other{{count} seasons}}'**
  String catalogueDetailSeasonsCount(int count);

  /// No description provided for @catalogueDetailAvgEpisodeDuration.
  ///
  /// In en, this message translates to:
  /// **'~{minutes}m / ep'**
  String catalogueDetailAvgEpisodeDuration(int minutes);

  /// No description provided for @catalogueDetailRuntimeHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String catalogueDetailRuntimeHoursMinutes(int hours, int minutes);

  /// No description provided for @catalogueDetailRuntimeMinutesOnly.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String catalogueDetailRuntimeMinutesOnly(int minutes);

  /// No description provided for @catalogueDetailYearRange.
  ///
  /// In en, this message translates to:
  /// **'{startYear}–{endYear}'**
  String catalogueDetailYearRange(int startYear, int endYear);

  /// No description provided for @catalogueDetailUpcomingBadge.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get catalogueDetailUpcomingBadge;

  /// No description provided for @catalogueDetailAudioLanguagesLabel.
  ///
  /// In en, this message translates to:
  /// **'Spoken languages'**
  String get catalogueDetailAudioLanguagesLabel;

  /// No description provided for @catalogueDetailNoSeasons.
  ///
  /// In en, this message translates to:
  /// **'No seasons available'**
  String get catalogueDetailNoSeasons;

  /// No description provided for @catalogueDetailNoEpisodes.
  ///
  /// In en, this message translates to:
  /// **'No episodes available'**
  String get catalogueDetailNoEpisodes;

  /// No description provided for @catalogueDetailRequestDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Request {title}'**
  String catalogueDetailRequestDialogTitle(String title);

  /// No description provided for @catalogueDetailRequestProfileLabel.
  ///
  /// In en, this message translates to:
  /// **'Quality Profile'**
  String get catalogueDetailRequestProfileLabel;

  /// No description provided for @catalogueDetailRequestServerLabel.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get catalogueDetailRequestServerLabel;

  /// No description provided for @catalogueDetailRequestRootFolderLabel.
  ///
  /// In en, this message translates to:
  /// **'Root Folder'**
  String get catalogueDetailRequestRootFolderLabel;

  /// No description provided for @catalogueDetailRequest4kToggle.
  ///
  /// In en, this message translates to:
  /// **'Request in 4K'**
  String get catalogueDetailRequest4kToggle;

  /// No description provided for @catalogueDetailRequestSeasonsLabel.
  ///
  /// In en, this message translates to:
  /// **'Select Seasons'**
  String get catalogueDetailRequestSeasonsLabel;

  /// No description provided for @catalogueDetailRequestDefaultProfileHint.
  ///
  /// In en, this message translates to:
  /// **'This request will use your Seerr server\'s default quality profile.'**
  String get catalogueDetailRequestDefaultProfileHint;

  /// No description provided for @catalogueDetailRequestSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit Request'**
  String get catalogueDetailRequestSubmit;

  /// No description provided for @catalogueDetailRequestCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get catalogueDetailRequestCancel;

  /// No description provided for @catalogueDetailRequestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Request submitted to Seerr.'**
  String get catalogueDetailRequestSuccess;

  /// No description provided for @catalogueDetailCancelRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel pending request?'**
  String get catalogueDetailCancelRequestTitle;

  /// No description provided for @catalogueDetailCancelRequestMessage.
  ///
  /// In en, this message translates to:
  /// **'This cancels your pending Seerr request for {title}.'**
  String catalogueDetailCancelRequestMessage(String title);

  /// No description provided for @catalogueDetailCancelRequestConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel Request'**
  String get catalogueDetailCancelRequestConfirm;

  /// No description provided for @catalogueDetailCancelRequestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Pending request cancelled.'**
  String get catalogueDetailCancelRequestSuccess;

  /// No description provided for @catalogueDetailAdminRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {title}?'**
  String catalogueDetailAdminRemoveTitle(String title);

  /// No description provided for @catalogueDetailAdminRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'This removes the media record from Seerr so it can be requested again later.'**
  String get catalogueDetailAdminRemoveMessage;

  /// No description provided for @catalogueDetailAdminRemoveDeleteFilesToggle.
  ///
  /// In en, this message translates to:
  /// **'Also delete files from Radarr / Sonarr'**
  String get catalogueDetailAdminRemoveDeleteFilesToggle;

  /// No description provided for @catalogueDetailAdminRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get catalogueDetailAdminRemoveConfirm;

  /// No description provided for @catalogueDetailAdminRemoveSuccess.
  ///
  /// In en, this message translates to:
  /// **'Media removed from Seerr.'**
  String get catalogueDetailAdminRemoveSuccess;

  /// No description provided for @catalogueDetailUserRemovalTitle.
  ///
  /// In en, this message translates to:
  /// **'Request removal of {title}?'**
  String catalogueDetailUserRemovalTitle(String title);

  /// No description provided for @catalogueDetailUserRemovalMessage.
  ///
  /// In en, this message translates to:
  /// **'Submit a removal request issue to your Seerr administrators.'**
  String get catalogueDetailUserRemovalMessage;

  /// No description provided for @catalogueDetailUserRemovalNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Optional note (e.g., watched, no longer needed)'**
  String get catalogueDetailUserRemovalNoteHint;

  /// No description provided for @catalogueDetailUserRemovalIssuePrefix.
  ///
  /// In en, this message translates to:
  /// **'Removal request'**
  String get catalogueDetailUserRemovalIssuePrefix;

  /// No description provided for @catalogueDetailUserRemovalSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send Removal Request'**
  String get catalogueDetailUserRemovalSubmit;

  /// No description provided for @catalogueDetailUserRemovalSuccess.
  ///
  /// In en, this message translates to:
  /// **'Removal request submitted to Seerr.'**
  String get catalogueDetailUserRemovalSuccess;

  /// No description provided for @catalogueDetailPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Your Seerr account does not have permission for this action.'**
  String get catalogueDetailPermissionDenied;

  /// No description provided for @catalogueDetailSessionExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Seerr session expired'**
  String get catalogueDetailSessionExpiredTitle;

  /// No description provided for @catalogueDetailSessionExpiredAction.
  ///
  /// In en, this message translates to:
  /// **'Open Settings → Integrations'**
  String get catalogueDetailSessionExpiredAction;

  /// No description provided for @catalogueDetailEpisodesErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to load episodes'**
  String get catalogueDetailEpisodesErrorTitle;

  /// No description provided for @catalogueDetailResetVariantAction.
  ///
  /// In en, this message translates to:
  /// **'Reset to Default Layout'**
  String get catalogueDetailResetVariantAction;

  /// No description provided for @catalogueDetailActionError.
  ///
  /// In en, this message translates to:
  /// **'Unable to complete Seerr action. Please try again.'**
  String get catalogueDetailActionError;

  /// No description provided for @catalogueDetailTooltipAddToWishlist.
  ///
  /// In en, this message translates to:
  /// **'Add to Wishlist'**
  String get catalogueDetailTooltipAddToWishlist;

  /// No description provided for @catalogueDetailTooltipRemoveFromWishlist.
  ///
  /// In en, this message translates to:
  /// **'Remove from Wishlist'**
  String get catalogueDetailTooltipRemoveFromWishlist;

  /// No description provided for @catalogueDetailWishlistAddedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Added to your Seerr wishlist.'**
  String get catalogueDetailWishlistAddedSuccess;

  /// No description provided for @catalogueDetailWishlistRemovedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Removed from your Seerr wishlist.'**
  String get catalogueDetailWishlistRemovedSuccess;

  /// No description provided for @catalogueDetailWishlistError.
  ///
  /// In en, this message translates to:
  /// **'Could not update your Seerr wishlist. Please try again.'**
  String get catalogueDetailWishlistError;

  /// No description provided for @catalogueDetailActionWatchTrailer.
  ///
  /// In en, this message translates to:
  /// **'Watch Trailer'**
  String get catalogueDetailActionWatchTrailer;

  /// No description provided for @catalogueDetailTooltipMuteTrailer.
  ///
  /// In en, this message translates to:
  /// **'Mute trailer preview'**
  String get catalogueDetailTooltipMuteTrailer;

  /// No description provided for @catalogueDetailTooltipUnmuteTrailer.
  ///
  /// In en, this message translates to:
  /// **'Unmute trailer preview'**
  String get catalogueDetailTooltipUnmuteTrailer;

  /// No description provided for @catalogueVpnSetupRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'WireGuard VPN setup required'**
  String get catalogueVpnSetupRequiredTitle;

  /// No description provided for @catalogueVpnSetupRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'VPN mode is active without a configured WireGuard profile. All Seerr traffic is blocked until you configure a tunnel or switch to Web mode.'**
  String get catalogueVpnSetupRequiredMessage;

  /// No description provided for @catalogueVpnDisconnectedTitle.
  ///
  /// In en, this message translates to:
  /// **'WireGuard VPN disconnected'**
  String get catalogueVpnDisconnectedTitle;

  /// No description provided for @catalogueVpnDisconnectedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your WireGuard tunnel is currently disconnected. Connect the tunnel in Network & VPN or switch to Web mode to browse the catalogue.'**
  String get catalogueVpnDisconnectedMessage;

  /// No description provided for @catalogueMissingModeUrlTitle.
  ///
  /// In en, this message translates to:
  /// **'Server URL required for active mode'**
  String get catalogueMissingModeUrlTitle;

  /// No description provided for @catalogueMissingModeUrlMessage.
  ///
  /// In en, this message translates to:
  /// **'No Seerr server URL is configured for the current transport mode. Edit your server URLs in Settings → Integrations.'**
  String get catalogueMissingModeUrlMessage;

  /// No description provided for @catalogueOpenNetworkVpnAction.
  ///
  /// In en, this message translates to:
  /// **'Open Network & VPN Settings'**
  String get catalogueOpenNetworkVpnAction;

  /// No description provided for @catalogueDetailCreditsDirectorLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Director} other{Directors}}'**
  String catalogueDetailCreditsDirectorLabel(int count);

  /// No description provided for @catalogueDetailCreditsCreatorLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Creator} other{Creators}}'**
  String catalogueDetailCreditsCreatorLabel(int count);

  /// No description provided for @catalogueDetailCreditsWriterLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Writer} other{Writers}}'**
  String catalogueDetailCreditsWriterLabel(int count);

  /// No description provided for @catalogueDetailCreditsStudioLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Studio} other{Studios}}'**
  String catalogueDetailCreditsStudioLabel(int count);

  /// No description provided for @catalogueDetailCreditsNetworkLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Network} other{Networks}}'**
  String catalogueDetailCreditsNetworkLabel(int count);

  /// No description provided for @catalogueDetailCreditsOverflowMore.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String catalogueDetailCreditsOverflowMore(int count);

  /// No description provided for @catalogueDetailCreditsCastTitle.
  ///
  /// In en, this message translates to:
  /// **'Cast'**
  String get catalogueDetailCreditsCastTitle;

  /// No description provided for @catalogueDetailCreditsCastRoleSemantics.
  ///
  /// In en, this message translates to:
  /// **'{actor} as {role}'**
  String catalogueDetailCreditsCastRoleSemantics(String actor, String role);
}

class _FeatureCatalogueLocalizationsDelegate
    extends LocalizationsDelegate<FeatureCatalogueLocalizations> {
  const _FeatureCatalogueLocalizationsDelegate();

  @override
  Future<FeatureCatalogueLocalizations> load(Locale locale) {
    return SynchronousFuture<FeatureCatalogueLocalizations>(
      lookupFeatureCatalogueLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_FeatureCatalogueLocalizationsDelegate old) => false;
}

FeatureCatalogueLocalizations lookupFeatureCatalogueLocalizations(
  Locale locale,
) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return FeatureCatalogueLocalizationsEn();
    case 'fr':
      return FeatureCatalogueLocalizationsFr();
  }

  throw FlutterError(
    'FeatureCatalogueLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
