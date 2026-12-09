import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'feature_movies_localizations_en.dart';
import 'feature_movies_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of FeatureMoviesLocalizations
/// returned by `FeatureMoviesLocalizations.of(context)`.
///
/// Applications need to include `FeatureMoviesLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/feature_movies_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: FeatureMoviesLocalizations.localizationsDelegates,
///   supportedLocales: FeatureMoviesLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the FeatureMoviesLocalizations.supportedLocales
/// property.
abstract class FeatureMoviesLocalizations {
  FeatureMoviesLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static FeatureMoviesLocalizations of(BuildContext context) {
    return Localizations.of<FeatureMoviesLocalizations>(
      context,
      FeatureMoviesLocalizations,
    )!;
  }

  static const LocalizationsDelegate<FeatureMoviesLocalizations> delegate =
      _FeatureMoviesLocalizationsDelegate();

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

  /// No description provided for @moviesHeaderTitle.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get moviesHeaderTitle;

  /// No description provided for @moviesLibraryAllLabel.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get moviesLibraryAllLabel;

  /// No description provided for @moviesFilterButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sort and filter movies'**
  String get moviesFilterButtonTooltip;

  /// No description provided for @moviesSearchToggleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search movies'**
  String get moviesSearchToggleTooltip;

  /// No description provided for @moviesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search movies...'**
  String get moviesSearchHint;

  /// No description provided for @moviesSearchClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get moviesSearchClearTooltip;

  /// No description provided for @moviesFilterDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort & Filter'**
  String get moviesFilterDialogTitle;

  /// No description provided for @moviesFilterCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close filters'**
  String get moviesFilterCloseTooltip;

  /// No description provided for @moviesFilterSortSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort By'**
  String get moviesFilterSortSectionTitle;

  /// No description provided for @moviesFilterSortTitleAsc.
  ///
  /// In en, this message translates to:
  /// **'Title (A–Z)'**
  String get moviesFilterSortTitleAsc;

  /// No description provided for @moviesFilterSortTitleDesc.
  ///
  /// In en, this message translates to:
  /// **'Title (Z–A)'**
  String get moviesFilterSortTitleDesc;

  /// No description provided for @moviesFilterSortDateAddedDesc.
  ///
  /// In en, this message translates to:
  /// **'Date Added (Newest)'**
  String get moviesFilterSortDateAddedDesc;

  /// No description provided for @moviesFilterSortDateAddedAsc.
  ///
  /// In en, this message translates to:
  /// **'Date Added (Oldest)'**
  String get moviesFilterSortDateAddedAsc;

  /// No description provided for @moviesFilterSortReleaseDateDesc.
  ///
  /// In en, this message translates to:
  /// **'Release Date (Newest)'**
  String get moviesFilterSortReleaseDateDesc;

  /// No description provided for @moviesFilterSortReleaseDateAsc.
  ///
  /// In en, this message translates to:
  /// **'Release Date (Oldest)'**
  String get moviesFilterSortReleaseDateAsc;

  /// No description provided for @moviesFilterSortRatingDesc.
  ///
  /// In en, this message translates to:
  /// **'Rating (Highest)'**
  String get moviesFilterSortRatingDesc;

  /// No description provided for @moviesFilterSortRatingAsc.
  ///
  /// In en, this message translates to:
  /// **'Rating (Lowest)'**
  String get moviesFilterSortRatingAsc;

  /// No description provided for @moviesFilterGenreSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get moviesFilterGenreSectionTitle;

  /// No description provided for @moviesFilterGenreAllOption.
  ///
  /// In en, this message translates to:
  /// **'All Genres'**
  String get moviesFilterGenreAllOption;

  /// No description provided for @moviesFilterGenreLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading genres...'**
  String get moviesFilterGenreLoading;

  /// No description provided for @moviesFilterGenreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Genres are currently unavailable.'**
  String get moviesFilterGenreUnavailable;

  /// No description provided for @moviesFilterGenreRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get moviesFilterGenreRetryAction;

  /// No description provided for @moviesFilterWatchedSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Watched Status'**
  String get moviesFilterWatchedSectionTitle;

  /// No description provided for @moviesFilterWatchedAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get moviesFilterWatchedAll;

  /// No description provided for @moviesFilterWatchedUnwatched.
  ///
  /// In en, this message translates to:
  /// **'Unwatched'**
  String get moviesFilterWatchedUnwatched;

  /// No description provided for @moviesFilterWatchedPlayed.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get moviesFilterWatchedPlayed;

  /// No description provided for @moviesFilterFavoritesOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites Only'**
  String get moviesFilterFavoritesOnlyTitle;

  /// No description provided for @moviesFilterFavoritesOnlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show only movies marked as favorites on Jellyfin.'**
  String get moviesFilterFavoritesOnlySubtitle;

  /// No description provided for @moviesFilterResetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get moviesFilterResetAction;

  /// No description provided for @moviesFilterApplyAction.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get moviesFilterApplyAction;

  /// No description provided for @moviesPosterWatchedBadge.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get moviesPosterWatchedBadge;

  /// No description provided for @moviesPosterResumeSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'{percent}% watched'**
  String moviesPosterResumeSemanticLabel(int percent);

  /// No description provided for @moviesPosterRatingSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'Community rating {rating}'**
  String moviesPosterRatingSemanticLabel(String rating);

  /// No description provided for @moviesPaginationLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading more movies...'**
  String get moviesPaginationLoading;

  /// No description provided for @moviesPaginationError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more movies.'**
  String get moviesPaginationError;

  /// No description provided for @moviesPaginationRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get moviesPaginationRetryAction;

  /// No description provided for @moviesDetailCloseLabel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get moviesDetailCloseLabel;

  /// No description provided for @moviesDetailCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close movie preview'**
  String get moviesDetailCloseTooltip;

  /// No description provided for @moviesDetailUnrated.
  ///
  /// In en, this message translates to:
  /// **'Unrated'**
  String get moviesDetailUnrated;

  /// No description provided for @moviesDetailNoOverview.
  ///
  /// In en, this message translates to:
  /// **'No synopsis is available for this movie.'**
  String get moviesDetailNoOverview;

  /// No description provided for @moviesDetailStatusWatched.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get moviesDetailStatusWatched;

  /// No description provided for @moviesDetailStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In Progress ({percent}%)'**
  String moviesDetailStatusInProgress(int percent);

  /// No description provided for @moviesDetailRuntimeHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String moviesDetailRuntimeHoursMinutes(int hours, int minutes);

  /// No description provided for @moviesDetailRuntimeMinutesOnly.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String moviesDetailRuntimeMinutesOnly(int minutes);

  /// No description provided for @moviesDetailPreviewNotice.
  ///
  /// In en, this message translates to:
  /// **'Preview container — full Movie Detail view with backdrop ambiance, cast, and playback actions arrives in an upcoming update.'**
  String get moviesDetailPreviewNotice;

  /// No description provided for @moviesUnconfiguredTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect Jellyfin to Browse Movies'**
  String get moviesUnconfiguredTitle;

  /// No description provided for @moviesUnconfiguredMessage.
  ///
  /// In en, this message translates to:
  /// **'Configure your Jellyfin server in Settings to browse, search, and filter your movie libraries.'**
  String get moviesUnconfiguredMessage;

  /// No description provided for @moviesOpenIntegrationsAction.
  ///
  /// In en, this message translates to:
  /// **'Open Integrations'**
  String get moviesOpenIntegrationsAction;

  /// No description provided for @moviesAuthExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin Session Expired'**
  String get moviesAuthExpiredTitle;

  /// No description provided for @moviesAuthExpiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin session is no longer valid or lacks permission. Sign in again in Settings to continue browsing.'**
  String get moviesAuthExpiredMessage;

  /// No description provided for @moviesReauthenticateAction.
  ///
  /// In en, this message translates to:
  /// **'Re-authenticate Jellyfin'**
  String get moviesReauthenticateAction;

  /// No description provided for @moviesErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to Load Movies'**
  String get moviesErrorTitle;

  /// No description provided for @moviesErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin server could not be reached. Check your network connection and server status.'**
  String get moviesErrorOffline;

  /// No description provided for @moviesErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The Jellyfin server took too long to respond. Please try again.'**
  String get moviesErrorTimeout;

  /// No description provided for @moviesErrorTls.
  ///
  /// In en, this message translates to:
  /// **'Secure HTTPS verification failed for your Jellyfin server certificate.'**
  String get moviesErrorTls;

  /// No description provided for @moviesErrorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin returned an unexpected response while loading movies.'**
  String get moviesErrorUnexpected;

  /// No description provided for @moviesRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get moviesRetryAction;

  /// No description provided for @moviesEmptyLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'No Movies Found'**
  String get moviesEmptyLibraryTitle;

  /// No description provided for @moviesEmptyLibraryMessage.
  ///
  /// In en, this message translates to:
  /// **'No movies were found in this Jellyfin library yet.'**
  String get moviesEmptyLibraryMessage;

  /// No description provided for @moviesRefreshAction.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get moviesRefreshAction;

  /// No description provided for @moviesEmptyMatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'No Matching Movies'**
  String get moviesEmptyMatchesTitle;

  /// No description provided for @moviesEmptyMatchesMessage.
  ///
  /// In en, this message translates to:
  /// **'No movies match your active search or filter criteria.'**
  String get moviesEmptyMatchesMessage;

  /// No description provided for @moviesClearFiltersAction.
  ///
  /// In en, this message translates to:
  /// **'Clear Filters'**
  String get moviesClearFiltersAction;

  /// No description provided for @moviesClearSearchAction.
  ///
  /// In en, this message translates to:
  /// **'Clear Search'**
  String get moviesClearSearchAction;
}

class _FeatureMoviesLocalizationsDelegate
    extends LocalizationsDelegate<FeatureMoviesLocalizations> {
  const _FeatureMoviesLocalizationsDelegate();

  @override
  Future<FeatureMoviesLocalizations> load(Locale locale) {
    return SynchronousFuture<FeatureMoviesLocalizations>(
      lookupFeatureMoviesLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_FeatureMoviesLocalizationsDelegate old) => false;
}

FeatureMoviesLocalizations lookupFeatureMoviesLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return FeatureMoviesLocalizationsEn();
    case 'fr':
      return FeatureMoviesLocalizationsFr();
  }

  throw FlutterError(
    'FeatureMoviesLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
