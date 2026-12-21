// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_library_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class FeatureLibraryLocalizationsFr extends FeatureLibraryLocalizations {
  FeatureLibraryLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get libraryTabMovies => 'Films';

  @override
  String get libraryTabSeries => 'Séries';

  @override
  String get librarySearchHint => 'Rechercher dans votre bibliothèque';

  @override
  String get librarySearchClearTooltip => 'Effacer la recherche';

  @override
  String get libraryFilterButtonTooltip => 'Trier et filtrer la bibliothèque';

  @override
  String get libraryFilterDialogTitle => 'Trier et filtrer';

  @override
  String get libraryFilterDialogCloseTooltip => 'Fermer les filtres';

  @override
  String get libraryFilterScopeSectionTitle => 'Bibliothèque';

  @override
  String get libraryFilterAllLibrariesOption => 'Toutes les bibliothèques';

  @override
  String get libraryFilterSortSectionTitle => 'Trier par';

  @override
  String get librarySortTitleAsc => 'Titre (A–Z)';

  @override
  String get librarySortTitleDesc => 'Titre (Z–A)';

  @override
  String get librarySortDateAddedDesc => 'Date d’ajout (Récent)';

  @override
  String get librarySortDateAddedAsc => 'Date d’ajout (Ancien)';

  @override
  String get librarySortReleaseDateDesc => 'Date de sortie (Récent)';

  @override
  String get librarySortReleaseDateAsc => 'Date de sortie (Ancien)';

  @override
  String get librarySortPremiereDateDesc => 'Première diffusion (Récent)';

  @override
  String get librarySortPremiereDateAsc => 'Première diffusion (Ancien)';

  @override
  String get librarySortRatingDesc => 'Note (Plus élevée)';

  @override
  String get librarySortRatingAsc => 'Note (Plus basse)';

  @override
  String get libraryFilterGenreSectionTitle => 'Genre';

  @override
  String get libraryFilterAllGenresOption => 'Tous les genres';

  @override
  String get libraryFilterGenreLoading => 'Chargement des genres…';

  @override
  String get libraryFilterGenreLoadFailed =>
      'Impossible de charger les genres.';

  @override
  String get libraryFilterGenreRetryAction => 'Réessayer';

  @override
  String get libraryFilterReleaseYearSectionTitle => 'Année de sortie';

  @override
  String get libraryFilterPremiereYearSectionTitle =>
      'Année de première diffusion';

  @override
  String get libraryFilterYearFromLabel => 'De';

  @override
  String get libraryFilterYearToLabel => 'À';

  @override
  String get libraryFilterYearHint => 'ex. 2015';

  @override
  String get libraryFilterMinRatingLabel => 'Note minimale (0–10)';

  @override
  String get libraryFilterMinRatingHint => 'ex. 7,5';

  @override
  String get libraryFilterWatchStatusSectionTitle => 'Statut de visionnage';

  @override
  String get libraryFilterWatchStatusAll => 'Tous';

  @override
  String get libraryFilterWatchStatusUnplayed => 'Non vus';

  @override
  String get libraryFilterWatchStatusPlayed => 'Vus';

  @override
  String get libraryFilterFavoritesOnlyTitle => 'Favoris uniquement';

  @override
  String get libraryFilterFavoritesOnlySubtitle =>
      'Afficher uniquement les titres favoris sur Jellyfin';

  @override
  String get libraryFilterResetAction => 'Réinitialiser';

  @override
  String get libraryFilterApplyAction => 'Appliquer';

  @override
  String get libraryValidationInvalidYear =>
      'Saisissez une année entière valide.';

  @override
  String libraryValidationYearOutOfBounds(int minYear, int maxYear) {
    return 'L’année doit être comprise entre $minYear et $maxYear.';
  }

  @override
  String get libraryValidationYearRangeInverted =>
      'L’année de début doit être inférieure ou égale à l’année de fin.';

  @override
  String get libraryValidationInvalidRating =>
      'Saisissez une note numérique valide.';

  @override
  String get libraryValidationRatingOutOfBounds =>
      'La note doit être comprise entre 0,0 et 10,0.';

  @override
  String get libraryUnconfiguredTitle => 'Jellyfin n’est pas configuré';

  @override
  String get libraryUnconfiguredMessage =>
      'Connectez votre serveur Jellyfin dans les Paramètres pour parcourir votre bibliothèque personnelle de films et de séries.';

  @override
  String get libraryOpenIntegrationsAction =>
      'Ouvrir Paramètres → Intégrations';

  @override
  String get libraryErrorTitle => 'Impossible de charger la bibliothèque';

  @override
  String get libraryErrorOffline =>
      'Votre serveur Jellyfin semble injoignable. Vérifiez votre connexion et réessayez.';

  @override
  String get libraryErrorTimeout =>
      'La requête vers votre serveur Jellyfin a expiré. Veuillez réessayer.';

  @override
  String get libraryErrorTls =>
      'Impossible de vérifier une connexion HTTPS sécurisée avec votre serveur Jellyfin.';

  @override
  String get libraryErrorUnexpected =>
      'Une erreur inattendue s’est produite lors du chargement de votre bibliothèque Jellyfin.';

  @override
  String get libraryAuthExpiredTitle => 'Session Jellyfin expirée';

  @override
  String get libraryAuthExpiredMessage =>
      'Votre jeton d’accès Jellyfin n’est plus valide ou ne dispose pas des autorisations nécessaires. Reconnectez-vous dans les Paramètres pour continuer.';

  @override
  String get libraryReauthenticateAction => 'Ouvrir les Paramètres';

  @override
  String get libraryRetryAction => 'Réessayer';

  @override
  String get libraryRefreshAction => 'Actualiser';

  @override
  String get libraryRefreshTooltip => 'Actualiser la bibliothèque';

  @override
  String get libraryNoMovieLibrariesTitle =>
      'Aucune bibliothèque de films trouvée';

  @override
  String get libraryNoMovieLibrariesMessage =>
      'Aucune bibliothèque de films Jellyfin n’est disponible pour votre compte.';

  @override
  String get libraryNoSeriesLibrariesTitle =>
      'Aucune bibliothèque de séries trouvée';

  @override
  String get libraryNoSeriesLibrariesMessage =>
      'Aucune bibliothèque de séries Jellyfin n’est disponible pour votre compte.';

  @override
  String get libraryEmptyMoviesTitle => 'Votre bibliothèque de films est vide';

  @override
  String get libraryEmptyMoviesMessage =>
      'Les films ajoutés à votre serveur Jellyfin apparaîtront ici.';

  @override
  String get libraryEmptySeriesTitle => 'Votre bibliothèque de séries est vide';

  @override
  String get libraryEmptySeriesMessage =>
      'Les séries ajoutées à votre serveur Jellyfin apparaîtront ici.';

  @override
  String get libraryEmptyMatchesTitle => 'Aucun résultat trouvé';

  @override
  String get libraryEmptyMatchesMessage =>
      'Aucun titre ne correspond à votre recherche ou à vos filtres actuels.';

  @override
  String get libraryClearSearchAction => 'Effacer la recherche';

  @override
  String get libraryResetFiltersAction => 'Réinitialiser les filtres';

  @override
  String get libraryPaginationLoading =>
      'Chargement de titres supplémentaires…';

  @override
  String get libraryPaginationError => 'Impossible de charger plus de titres.';

  @override
  String get libraryPaginationRetryAction => 'Réessayer';

  @override
  String get libraryPosterWatchedBadge => 'Vu';

  @override
  String libraryPosterResumeSemanticLabel(int percent) {
    return 'Regardé à $percent %';
  }

  @override
  String libraryPosterUnplayedEpisodesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count épisodes non vus',
      one: '1 épisode non vu',
    );
    return '$_temp0';
  }

  @override
  String get libraryDetailCloseLabel => 'Fermer';

  @override
  String get libraryDetailCloseTooltip => 'Fermer la vue détaillée';

  @override
  String get libraryDetailUnselectedTitle => 'Sélectionnez un titre';

  @override
  String get libraryDetailUnselectedMessage =>
      'Choisissez un film ou une série dans votre bibliothèque pour afficher ses détails.';

  @override
  String get libraryDetailUnrated => 'Non noté';

  @override
  String get libraryDetailNoOverview =>
      'Aucun synopsis n’est disponible pour ce titre sur Jellyfin.';

  @override
  String get libraryDetailStatusWatched => 'Vu';

  @override
  String libraryDetailStatusInProgress(int percent) {
    return 'En cours ($percent %)';
  }

  @override
  String libraryDetailRuntimeHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String libraryDetailRuntimeMinutesOnly(int minutes) {
    return '$minutes min';
  }

  @override
  String libraryDetailYearRange(int startYear, int endYear) {
    return '$startYear–$endYear';
  }

  @override
  String libraryDetailYearRangeOngoing(int startYear) {
    return '$startYear–En cours';
  }

  @override
  String get libraryDetailSeriesStatusContinuing => 'En cours';

  @override
  String get libraryDetailSeriesStatusEnded => 'Terminée';

  @override
  String libraryDetailSeriesUnplayedSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count épisodes non vus',
      one: '1 épisode non vu',
    );
    return '$_temp0';
  }

  @override
  String get libraryDetailMoviePreviewTitle => 'Aperçu du film';

  @override
  String get libraryDetailMoviePreviewNotice =>
      'Aperçu temporaire de la bibliothèque. La vue détaillée complète du film, la distribution, les informations techniques et la lecture vidéo arriveront prochainement.';

  @override
  String get libraryDetailSeriesPreviewTitle => 'Aperçu de la série';

  @override
  String get libraryDetailSeriesPreviewNotice =>
      'Aperçu temporaire de la bibliothèque. La vue détaillée complète de la série, les saisons, les épisodes, la distribution et la lecture arriveront prochainement.';

  @override
  String get libraryDetailActionWatch => 'Regarder';

  @override
  String get libraryDetailActionResume => 'Reprendre';

  @override
  String libraryDetailActionResumeWithRemaining(String remaining) {
    return 'Reprendre • $remaining rest.';
  }

  @override
  String libraryDetailActionWatchEpisode(String episodeCode) {
    return 'Regarder $episodeCode';
  }

  @override
  String libraryDetailActionResumeEpisode(String episodeCode) {
    return 'Reprendre $episodeCode';
  }

  @override
  String get libraryDetailTooltipFavoriteAdd => 'Ajouter aux favoris';

  @override
  String get libraryDetailTooltipFavoriteRemove => 'Retirer des favoris';

  @override
  String get libraryDetailTooltipMarkWatched => 'Marquer comme vu';

  @override
  String get libraryDetailTooltipMarkUnwatched => 'Marquer comme non vu';

  @override
  String get libraryDetailTooltipRestart => 'Recommencer depuis le début';

  @override
  String get libraryDetailTooltipWatchEpisode => 'Regarder l’épisode';

  @override
  String get libraryDetailTooltipResumeEpisode => 'Reprendre l’épisode';

  @override
  String get libraryDetailTooltipEpisodeMoreOptions => 'Plus d’options';

  @override
  String get libraryDetailActionMarkSeasonWatched =>
      'Marquer la saison comme vue';

  @override
  String get libraryDetailActionMarkSeasonUnwatched =>
      'Marquer la saison comme non vue';

  @override
  String get libraryDetailPlaybackComingSoon =>
      'Lecteur vidéo bientôt disponible';

  @override
  String get libraryDetailSeeMore => 'Voir plus';

  @override
  String get libraryDetailSeeLess => 'Voir moins';

  @override
  String libraryDetailSeasonLabel(int seasonNumber) {
    return 'Saison $seasonNumber';
  }

  @override
  String get libraryDetailSpecialsLabel => 'Spéciaux';

  @override
  String libraryDetailSeasonsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saisons',
      one: '1 saison',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailAvgEpisodeDuration(int minutes) {
    return '~$minutes min / ép.';
  }

  @override
  String get libraryDetailUpcomingBadge => 'À venir';

  @override
  String get libraryDetailAudioLanguagesLabel => 'Langues audio';

  @override
  String get libraryDetailSubtitleLanguagesLabel => 'Langues de sous-titres';

  @override
  String get libraryDetailNoSeasons => 'Aucune saison disponible';

  @override
  String get libraryDetailNoEpisodes => 'Aucun épisode disponible';

  @override
  String get libraryDetailMutationFailed =>
      'Impossible de mettre à jour l’élément sur Jellyfin. Veuillez réessayer.';

  @override
  String get libraryDetailEpisodesErrorTitle =>
      'Impossible de charger les épisodes';

  @override
  String get libraryDetailSessionExpiredTitle => 'Session Jellyfin expirée';

  @override
  String get libraryDetailSessionExpiredAction =>
      'Ouvrir Paramètres → Intégrations';

  @override
  String get libraryDetailResetVariantAction =>
      'Rétablir la mise en page par défaut';

  @override
  String get libraryDetailVersionLabel => 'Version';

  @override
  String get libraryDetailVersionPickerTitle => 'Choisir la version';

  @override
  String libraryDetailVersionFallback(int index) {
    return 'Version $index';
  }

  @override
  String get libraryDetailVersionTooltip => 'Choisir la version du média';

  @override
  String get libraryDetailActionWatchTrailer => 'Voir la bande-annonce';

  @override
  String get libraryDetailTooltipMuteTrailer => 'Couper le son de l\'aperçu';

  @override
  String get libraryDetailTooltipUnmuteTrailer => 'Activer le son de l\'aperçu';

  @override
  String get libraryVpnSetupRequiredTitle =>
      'Configuration VPN WireGuard requise';

  @override
  String get libraryVpnSetupRequiredMessage =>
      'Le mode VPN est actif sans profil WireGuard configuré. Tout le trafic Jellyfin est bloqué jusqu\'à la configuration d\'un tunnel ou le passage en mode Web.';

  @override
  String get libraryVpnDisconnectedTitle => 'VPN WireGuard déconnecté';

  @override
  String get libraryVpnDisconnectedMessage =>
      'Votre tunnel WireGuard est déconnecté. Connectez le tunnel dans Réseau & VPN ou passez en mode Web pour accéder à votre bibliothèque.';

  @override
  String get libraryMissingModeUrlTitle =>
      'URL du serveur requise pour le mode actif';

  @override
  String get libraryMissingModeUrlMessage =>
      'Aucune URL Jellyfin n\'est configurée pour le mode de transport actuel. Modifiez les URL du serveur dans Paramètres → Intégrations.';

  @override
  String get libraryOpenNetworkVpnAction => 'Ouvrir Réseau & VPN';

  @override
  String libraryDetailCreditsDirectorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Réalisateurs',
      one: 'Réalisateur',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailCreditsCreatorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Créateurs',
      one: 'Créateur',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailCreditsWriterLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Scénaristes',
      one: 'Scénariste',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailCreditsStudioLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Studios',
      one: 'Studio',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailCreditsNetworkLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Chaînes',
      one: 'Chaîne',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailCreditsOverflowMore(int count) {
    return '+$count autres';
  }

  @override
  String get libraryDetailCreditsCastTitle => 'Distribution';

  @override
  String libraryDetailCreditsCastRoleSemantics(String actor, String role) {
    return '$actor dans le rôle de $role';
  }
}
