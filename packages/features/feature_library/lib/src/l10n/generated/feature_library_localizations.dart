import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'feature_library_localizations_en.dart';
import 'feature_library_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of FeatureLibraryLocalizations
/// returned by `FeatureLibraryLocalizations.of(context)`.
///
/// Applications need to include `FeatureLibraryLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/feature_library_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: FeatureLibraryLocalizations.localizationsDelegates,
///   supportedLocales: FeatureLibraryLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the FeatureLibraryLocalizations.supportedLocales
/// property.
abstract class FeatureLibraryLocalizations {
  FeatureLibraryLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static FeatureLibraryLocalizations of(BuildContext context) {
    return Localizations.of<FeatureLibraryLocalizations>(
      context,
      FeatureLibraryLocalizations,
    )!;
  }

  static const LocalizationsDelegate<FeatureLibraryLocalizations> delegate =
      _FeatureLibraryLocalizationsDelegate();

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

  /// No description provided for @libraryTabMovies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get libraryTabMovies;

  /// No description provided for @libraryTabSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get libraryTabSeries;

  /// No description provided for @librarySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search your library'**
  String get librarySearchHint;

  /// No description provided for @librarySearchClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get librarySearchClearTooltip;

  /// No description provided for @libraryFilterButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sort & filter library'**
  String get libraryFilterButtonTooltip;

  /// No description provided for @libraryFilterDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort & Filter'**
  String get libraryFilterDialogTitle;

  /// No description provided for @libraryFilterDialogCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close filters'**
  String get libraryFilterDialogCloseTooltip;

  /// No description provided for @libraryFilterScopeSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Library Scope'**
  String get libraryFilterScopeSectionTitle;

  /// No description provided for @libraryFilterAllLibrariesOption.
  ///
  /// In en, this message translates to:
  /// **'All Libraries'**
  String get libraryFilterAllLibrariesOption;

  /// No description provided for @libraryFilterSortSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort By'**
  String get libraryFilterSortSectionTitle;

  /// No description provided for @librarySortTitleAsc.
  ///
  /// In en, this message translates to:
  /// **'Title (A–Z)'**
  String get librarySortTitleAsc;

  /// No description provided for @librarySortTitleDesc.
  ///
  /// In en, this message translates to:
  /// **'Title (Z–A)'**
  String get librarySortTitleDesc;

  /// No description provided for @librarySortDateAddedDesc.
  ///
  /// In en, this message translates to:
  /// **'Date Added (Newest)'**
  String get librarySortDateAddedDesc;

  /// No description provided for @librarySortDateAddedAsc.
  ///
  /// In en, this message translates to:
  /// **'Date Added (Oldest)'**
  String get librarySortDateAddedAsc;

  /// No description provided for @librarySortReleaseDateDesc.
  ///
  /// In en, this message translates to:
  /// **'Release Date (Newest)'**
  String get librarySortReleaseDateDesc;

  /// No description provided for @librarySortReleaseDateAsc.
  ///
  /// In en, this message translates to:
  /// **'Release Date (Oldest)'**
  String get librarySortReleaseDateAsc;

  /// No description provided for @librarySortPremiereDateDesc.
  ///
  /// In en, this message translates to:
  /// **'Premiere Date (Newest)'**
  String get librarySortPremiereDateDesc;

  /// No description provided for @librarySortPremiereDateAsc.
  ///
  /// In en, this message translates to:
  /// **'Premiere Date (Oldest)'**
  String get librarySortPremiereDateAsc;

  /// No description provided for @librarySortRatingDesc.
  ///
  /// In en, this message translates to:
  /// **'Rating (Highest)'**
  String get librarySortRatingDesc;

  /// No description provided for @librarySortRatingAsc.
  ///
  /// In en, this message translates to:
  /// **'Rating (Lowest)'**
  String get librarySortRatingAsc;

  /// No description provided for @libraryFilterGenreSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get libraryFilterGenreSectionTitle;

  /// No description provided for @libraryFilterAllGenresOption.
  ///
  /// In en, this message translates to:
  /// **'All Genres'**
  String get libraryFilterAllGenresOption;

  /// No description provided for @libraryFilterGenreLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading genres…'**
  String get libraryFilterGenreLoading;

  /// No description provided for @libraryFilterGenreLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load genres.'**
  String get libraryFilterGenreLoadFailed;

  /// No description provided for @libraryFilterGenreRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get libraryFilterGenreRetryAction;

  /// No description provided for @libraryFilterReleaseYearSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Release Year'**
  String get libraryFilterReleaseYearSectionTitle;

  /// No description provided for @libraryFilterPremiereYearSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Premiere Year'**
  String get libraryFilterPremiereYearSectionTitle;

  /// No description provided for @libraryFilterYearFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get libraryFilterYearFromLabel;

  /// No description provided for @libraryFilterYearToLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get libraryFilterYearToLabel;

  /// No description provided for @libraryFilterYearHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2015'**
  String get libraryFilterYearHint;

  /// No description provided for @libraryFilterMinRatingLabel.
  ///
  /// In en, this message translates to:
  /// **'Minimum Rating (0–10)'**
  String get libraryFilterMinRatingLabel;

  /// No description provided for @libraryFilterMinRatingHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 7.5'**
  String get libraryFilterMinRatingHint;

  /// No description provided for @libraryFilterWatchStatusSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Watch Status'**
  String get libraryFilterWatchStatusSectionTitle;

  /// No description provided for @libraryFilterWatchStatusAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get libraryFilterWatchStatusAll;

  /// No description provided for @libraryFilterWatchStatusUnplayed.
  ///
  /// In en, this message translates to:
  /// **'Unplayed'**
  String get libraryFilterWatchStatusUnplayed;

  /// No description provided for @libraryFilterWatchStatusPlayed.
  ///
  /// In en, this message translates to:
  /// **'Played'**
  String get libraryFilterWatchStatusPlayed;

  /// No description provided for @libraryFilterFavoritesOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites Only'**
  String get libraryFilterFavoritesOnlyTitle;

  /// No description provided for @libraryFilterFavoritesOnlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show only items marked as favorite on Jellyfin'**
  String get libraryFilterFavoritesOnlySubtitle;

  /// No description provided for @libraryFilterResetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get libraryFilterResetAction;

  /// No description provided for @libraryFilterApplyAction.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get libraryFilterApplyAction;

  /// No description provided for @libraryValidationInvalidYear.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid whole year.'**
  String get libraryValidationInvalidYear;

  /// No description provided for @libraryValidationYearOutOfBounds.
  ///
  /// In en, this message translates to:
  /// **'Year must be between {minYear} and {maxYear}.'**
  String libraryValidationYearOutOfBounds(int minYear, int maxYear);

  /// No description provided for @libraryValidationYearRangeInverted.
  ///
  /// In en, this message translates to:
  /// **'Start year must be less than or equal to end year.'**
  String get libraryValidationYearRangeInverted;

  /// No description provided for @libraryValidationInvalidRating.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid numeric rating.'**
  String get libraryValidationInvalidRating;

  /// No description provided for @libraryValidationRatingOutOfBounds.
  ///
  /// In en, this message translates to:
  /// **'Rating must be between 0.0 and 10.0.'**
  String get libraryValidationRatingOutOfBounds;

  /// No description provided for @libraryUnconfiguredTitle.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin is not configured'**
  String get libraryUnconfiguredTitle;

  /// No description provided for @libraryUnconfiguredMessage.
  ///
  /// In en, this message translates to:
  /// **'Connect your Jellyfin server in Settings to browse your personal Movies and Series library.'**
  String get libraryUnconfiguredMessage;

  /// No description provided for @libraryOpenIntegrationsAction.
  ///
  /// In en, this message translates to:
  /// **'Open Settings → Integrations'**
  String get libraryOpenIntegrationsAction;

  /// No description provided for @libraryErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to load library'**
  String get libraryErrorTitle;

  /// No description provided for @libraryErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin server appears unreachable. Check your connection and try again.'**
  String get libraryErrorOffline;

  /// No description provided for @libraryErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The request to your Jellyfin server timed out. Please try again.'**
  String get libraryErrorTimeout;

  /// No description provided for @libraryErrorTls.
  ///
  /// In en, this message translates to:
  /// **'A secure HTTPS connection could not be verified with your Jellyfin server.'**
  String get libraryErrorTls;

  /// No description provided for @libraryErrorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred while loading your Jellyfin library.'**
  String get libraryErrorUnexpected;

  /// No description provided for @libraryAuthExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin session expired'**
  String get libraryAuthExpiredTitle;

  /// No description provided for @libraryAuthExpiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin access token is no longer valid or lacks permissions. Re-authenticate in Settings to continue.'**
  String get libraryAuthExpiredMessage;

  /// No description provided for @libraryReauthenticateAction.
  ///
  /// In en, this message translates to:
  /// **'Go to Settings'**
  String get libraryReauthenticateAction;

  /// No description provided for @libraryRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get libraryRetryAction;

  /// No description provided for @libraryRefreshAction.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get libraryRefreshAction;

  /// No description provided for @libraryRefreshTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh library'**
  String get libraryRefreshTooltip;

  /// No description provided for @libraryNoMovieLibrariesTitle.
  ///
  /// In en, this message translates to:
  /// **'No movie libraries found'**
  String get libraryNoMovieLibrariesTitle;

  /// No description provided for @libraryNoMovieLibrariesMessage.
  ///
  /// In en, this message translates to:
  /// **'No Jellyfin movie libraries are available for your account.'**
  String get libraryNoMovieLibrariesMessage;

  /// No description provided for @libraryNoSeriesLibrariesTitle.
  ///
  /// In en, this message translates to:
  /// **'No series libraries found'**
  String get libraryNoSeriesLibrariesTitle;

  /// No description provided for @libraryNoSeriesLibrariesMessage.
  ///
  /// In en, this message translates to:
  /// **'No Jellyfin TV series libraries are available for your account.'**
  String get libraryNoSeriesLibrariesMessage;

  /// No description provided for @libraryEmptyMoviesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Movies library is empty'**
  String get libraryEmptyMoviesTitle;

  /// No description provided for @libraryEmptyMoviesMessage.
  ///
  /// In en, this message translates to:
  /// **'Movies added to your Jellyfin server will appear here.'**
  String get libraryEmptyMoviesMessage;

  /// No description provided for @libraryEmptySeriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Series library is empty'**
  String get libraryEmptySeriesTitle;

  /// No description provided for @libraryEmptySeriesMessage.
  ///
  /// In en, this message translates to:
  /// **'TV series added to your Jellyfin server will appear here.'**
  String get libraryEmptySeriesMessage;

  /// No description provided for @libraryEmptyMatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching titles'**
  String get libraryEmptyMatchesTitle;

  /// No description provided for @libraryEmptyMatchesMessage.
  ///
  /// In en, this message translates to:
  /// **'No items match your current search or filter criteria.'**
  String get libraryEmptyMatchesMessage;

  /// No description provided for @libraryClearSearchAction.
  ///
  /// In en, this message translates to:
  /// **'Clear Search'**
  String get libraryClearSearchAction;

  /// No description provided for @libraryResetFiltersAction.
  ///
  /// In en, this message translates to:
  /// **'Reset Filters'**
  String get libraryResetFiltersAction;

  /// No description provided for @libraryPaginationLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading more items…'**
  String get libraryPaginationLoading;

  /// No description provided for @libraryPaginationError.
  ///
  /// In en, this message translates to:
  /// **'Could not load more items.'**
  String get libraryPaginationError;

  /// No description provided for @libraryPaginationRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get libraryPaginationRetryAction;

  /// No description provided for @libraryPosterWatchedBadge.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get libraryPosterWatchedBadge;

  /// No description provided for @libraryPosterResumeSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'{percent}% watched'**
  String libraryPosterResumeSemanticLabel(int percent);

  /// No description provided for @libraryPosterUnplayedEpisodesSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unwatched episode} other{{count} unwatched episodes}}'**
  String libraryPosterUnplayedEpisodesSemanticLabel(int count);

  /// No description provided for @libraryDetailCloseLabel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get libraryDetailCloseLabel;

  /// No description provided for @libraryDetailCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close detail view'**
  String get libraryDetailCloseTooltip;

  /// No description provided for @libraryDetailUnselectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Select a title'**
  String get libraryDetailUnselectedTitle;

  /// No description provided for @libraryDetailUnselectedMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose a movie or series from your library to inspect its details.'**
  String get libraryDetailUnselectedMessage;

  /// No description provided for @libraryDetailUnrated.
  ///
  /// In en, this message translates to:
  /// **'Unrated'**
  String get libraryDetailUnrated;

  /// No description provided for @libraryDetailNoOverview.
  ///
  /// In en, this message translates to:
  /// **'No overview is available for this title on Jellyfin.'**
  String get libraryDetailNoOverview;

  /// No description provided for @libraryDetailStatusWatched.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get libraryDetailStatusWatched;

  /// No description provided for @libraryDetailStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress ({percent}%)'**
  String libraryDetailStatusInProgress(int percent);

  /// No description provided for @libraryDetailRuntimeHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String libraryDetailRuntimeHoursMinutes(int hours, int minutes);

  /// No description provided for @libraryDetailRuntimeMinutesOnly.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String libraryDetailRuntimeMinutesOnly(int minutes);

  /// No description provided for @libraryDetailYearRange.
  ///
  /// In en, this message translates to:
  /// **'{startYear}–{endYear}'**
  String libraryDetailYearRange(int startYear, int endYear);

  /// No description provided for @libraryDetailYearRangeOngoing.
  ///
  /// In en, this message translates to:
  /// **'{startYear}–Present'**
  String libraryDetailYearRangeOngoing(int startYear);

  /// No description provided for @libraryDetailSeriesStatusContinuing.
  ///
  /// In en, this message translates to:
  /// **'Continuing'**
  String get libraryDetailSeriesStatusContinuing;

  /// No description provided for @libraryDetailSeriesStatusEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get libraryDetailSeriesStatusEnded;

  /// No description provided for @libraryDetailSeriesUnplayedSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unwatched episode} other{{count} unwatched episodes}}'**
  String libraryDetailSeriesUnplayedSummary(int count);

  /// No description provided for @libraryDetailMoviePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Movie preview'**
  String get libraryDetailMoviePreviewTitle;

  /// No description provided for @libraryDetailMoviePreviewNotice.
  ///
  /// In en, this message translates to:
  /// **'Temporary Library movie preview. Full Movie Detail view, cast, technical specs, and video playback are coming in upcoming updates.'**
  String get libraryDetailMoviePreviewNotice;

  /// No description provided for @libraryDetailSeriesPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Series preview'**
  String get libraryDetailSeriesPreviewTitle;

  /// No description provided for @libraryDetailSeriesPreviewNotice.
  ///
  /// In en, this message translates to:
  /// **'Temporary Library series preview. Full Series Detail view, seasons, episodes, cast, and playback are coming in upcoming updates.'**
  String get libraryDetailSeriesPreviewNotice;

  /// No description provided for @libraryDetailActionWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get libraryDetailActionWatch;

  /// No description provided for @libraryDetailActionResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get libraryDetailActionResume;

  /// No description provided for @libraryDetailActionResumeWithRemaining.
  ///
  /// In en, this message translates to:
  /// **'Resume • {remaining} left'**
  String libraryDetailActionResumeWithRemaining(String remaining);

  /// No description provided for @libraryDetailActionWatchEpisode.
  ///
  /// In en, this message translates to:
  /// **'Watch {episodeCode}'**
  String libraryDetailActionWatchEpisode(String episodeCode);

  /// No description provided for @libraryDetailActionResumeEpisode.
  ///
  /// In en, this message translates to:
  /// **'Resume {episodeCode}'**
  String libraryDetailActionResumeEpisode(String episodeCode);

  /// No description provided for @libraryDetailTooltipFavoriteAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get libraryDetailTooltipFavoriteAdd;

  /// No description provided for @libraryDetailTooltipFavoriteRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get libraryDetailTooltipFavoriteRemove;

  /// No description provided for @libraryDetailTooltipMarkWatched.
  ///
  /// In en, this message translates to:
  /// **'Mark as watched'**
  String get libraryDetailTooltipMarkWatched;

  /// No description provided for @libraryDetailTooltipMarkUnwatched.
  ///
  /// In en, this message translates to:
  /// **'Mark as unwatched'**
  String get libraryDetailTooltipMarkUnwatched;

  /// No description provided for @libraryDetailTooltipRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart from beginning'**
  String get libraryDetailTooltipRestart;

  /// No description provided for @libraryDetailTooltipWatchEpisode.
  ///
  /// In en, this message translates to:
  /// **'Watch episode'**
  String get libraryDetailTooltipWatchEpisode;

  /// No description provided for @libraryDetailTooltipResumeEpisode.
  ///
  /// In en, this message translates to:
  /// **'Resume episode'**
  String get libraryDetailTooltipResumeEpisode;

  /// No description provided for @libraryDetailTooltipEpisodeMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get libraryDetailTooltipEpisodeMoreOptions;

  /// No description provided for @libraryDetailActionMarkSeasonWatched.
  ///
  /// In en, this message translates to:
  /// **'Mark season as watched'**
  String get libraryDetailActionMarkSeasonWatched;

  /// No description provided for @libraryDetailActionMarkSeasonUnwatched.
  ///
  /// In en, this message translates to:
  /// **'Mark season as unwatched'**
  String get libraryDetailActionMarkSeasonUnwatched;

  /// No description provided for @libraryDetailPlaybackComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Video player coming soon'**
  String get libraryDetailPlaybackComingSoon;

  /// No description provided for @libraryDetailSeeMore.
  ///
  /// In en, this message translates to:
  /// **'See more'**
  String get libraryDetailSeeMore;

  /// No description provided for @libraryDetailSeeLess.
  ///
  /// In en, this message translates to:
  /// **'See less'**
  String get libraryDetailSeeLess;

  /// No description provided for @libraryDetailSeasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Season {seasonNumber}'**
  String libraryDetailSeasonLabel(int seasonNumber);

  /// No description provided for @libraryDetailSpecialsLabel.
  ///
  /// In en, this message translates to:
  /// **'Specials'**
  String get libraryDetailSpecialsLabel;

  /// No description provided for @libraryDetailSeasonsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 season} other{{count} seasons}}'**
  String libraryDetailSeasonsCount(int count);

  /// No description provided for @libraryDetailAvgEpisodeDuration.
  ///
  /// In en, this message translates to:
  /// **'~{minutes}m / ep'**
  String libraryDetailAvgEpisodeDuration(int minutes);

  /// No description provided for @libraryDetailUpcomingBadge.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get libraryDetailUpcomingBadge;

  /// No description provided for @libraryDetailAudioLanguagesLabel.
  ///
  /// In en, this message translates to:
  /// **'Audio languages'**
  String get libraryDetailAudioLanguagesLabel;

  /// No description provided for @libraryDetailSubtitleLanguagesLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtitle languages'**
  String get libraryDetailSubtitleLanguagesLabel;

  /// No description provided for @libraryDetailNoSeasons.
  ///
  /// In en, this message translates to:
  /// **'No seasons available'**
  String get libraryDetailNoSeasons;

  /// No description provided for @libraryDetailNoEpisodes.
  ///
  /// In en, this message translates to:
  /// **'No episodes available'**
  String get libraryDetailNoEpisodes;

  /// No description provided for @libraryDetailMutationFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update item on Jellyfin. Please try again.'**
  String get libraryDetailMutationFailed;

  /// No description provided for @libraryDetailEpisodesErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to load episodes'**
  String get libraryDetailEpisodesErrorTitle;

  /// No description provided for @libraryDetailSessionExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin session expired'**
  String get libraryDetailSessionExpiredTitle;

  /// No description provided for @libraryDetailSessionExpiredAction.
  ///
  /// In en, this message translates to:
  /// **'Open Settings → Integrations'**
  String get libraryDetailSessionExpiredAction;

  /// No description provided for @libraryDetailResetVariantAction.
  ///
  /// In en, this message translates to:
  /// **'Reset to Default Layout'**
  String get libraryDetailResetVariantAction;

  /// No description provided for @libraryDetailVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get libraryDetailVersionLabel;

  /// No description provided for @libraryDetailVersionPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Version'**
  String get libraryDetailVersionPickerTitle;

  /// No description provided for @libraryDetailVersionFallback.
  ///
  /// In en, this message translates to:
  /// **'Version {index}'**
  String libraryDetailVersionFallback(int index);

  /// No description provided for @libraryDetailVersionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Select media version'**
  String get libraryDetailVersionTooltip;

  /// No description provided for @libraryDetailActionWatchTrailer.
  ///
  /// In en, this message translates to:
  /// **'Watch Trailer'**
  String get libraryDetailActionWatchTrailer;

  /// No description provided for @libraryDetailTooltipMuteTrailer.
  ///
  /// In en, this message translates to:
  /// **'Mute trailer preview'**
  String get libraryDetailTooltipMuteTrailer;

  /// No description provided for @libraryDetailTooltipUnmuteTrailer.
  ///
  /// In en, this message translates to:
  /// **'Unmute trailer preview'**
  String get libraryDetailTooltipUnmuteTrailer;

  /// No description provided for @libraryVpnSetupRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'WireGuard VPN setup required'**
  String get libraryVpnSetupRequiredTitle;

  /// No description provided for @libraryVpnSetupRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'VPN mode is active without a configured WireGuard profile. All Jellyfin traffic is blocked until you configure a tunnel or switch to Web mode.'**
  String get libraryVpnSetupRequiredMessage;

  /// No description provided for @libraryVpnDisconnectedTitle.
  ///
  /// In en, this message translates to:
  /// **'WireGuard VPN disconnected'**
  String get libraryVpnDisconnectedTitle;

  /// No description provided for @libraryVpnDisconnectedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your WireGuard tunnel is currently disconnected. Connect the tunnel in Network & VPN or switch to Web mode to browse your library.'**
  String get libraryVpnDisconnectedMessage;

  /// No description provided for @libraryMissingModeUrlTitle.
  ///
  /// In en, this message translates to:
  /// **'Server URL required for active mode'**
  String get libraryMissingModeUrlTitle;

  /// No description provided for @libraryMissingModeUrlMessage.
  ///
  /// In en, this message translates to:
  /// **'No Jellyfin server URL is configured for the current transport mode. Edit your server URLs in Settings → Integrations.'**
  String get libraryMissingModeUrlMessage;

  /// No description provided for @libraryOpenNetworkVpnAction.
  ///
  /// In en, this message translates to:
  /// **'Open Network & VPN Settings'**
  String get libraryOpenNetworkVpnAction;

  /// No description provided for @libraryDetailCreditsDirectorLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Director} other{Directors}}'**
  String libraryDetailCreditsDirectorLabel(int count);

  /// No description provided for @libraryDetailCreditsCreatorLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Creator} other{Creators}}'**
  String libraryDetailCreditsCreatorLabel(int count);

  /// No description provided for @libraryDetailCreditsWriterLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Writer} other{Writers}}'**
  String libraryDetailCreditsWriterLabel(int count);

  /// No description provided for @libraryDetailCreditsStudioLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Studio} other{Studios}}'**
  String libraryDetailCreditsStudioLabel(int count);

  /// No description provided for @libraryDetailCreditsNetworkLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Network} other{Networks}}'**
  String libraryDetailCreditsNetworkLabel(int count);

  /// No description provided for @libraryDetailCreditsOverflowMore.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String libraryDetailCreditsOverflowMore(int count);

  /// No description provided for @libraryDetailCreditsCastTitle.
  ///
  /// In en, this message translates to:
  /// **'Cast'**
  String get libraryDetailCreditsCastTitle;

  /// No description provided for @libraryDetailCreditsCastRoleSemantics.
  ///
  /// In en, this message translates to:
  /// **'{actor} as {role}'**
  String libraryDetailCreditsCastRoleSemantics(String actor, String role);
}

class _FeatureLibraryLocalizationsDelegate
    extends LocalizationsDelegate<FeatureLibraryLocalizations> {
  const _FeatureLibraryLocalizationsDelegate();

  @override
  Future<FeatureLibraryLocalizations> load(Locale locale) {
    return SynchronousFuture<FeatureLibraryLocalizations>(
      lookupFeatureLibraryLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_FeatureLibraryLocalizationsDelegate old) => false;
}

FeatureLibraryLocalizations lookupFeatureLibraryLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return FeatureLibraryLocalizationsEn();
    case 'fr':
      return FeatureLibraryLocalizationsFr();
  }

  throw FlutterError(
    'FeatureLibraryLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
