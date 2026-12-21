// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_catalogue_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class FeatureCatalogueLocalizationsFr extends FeatureCatalogueLocalizations {
  FeatureCatalogueLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get catalogueTabMovies => 'Films';

  @override
  String get catalogueTabSeries => 'Séries';

  @override
  String get catalogueTabForYou => 'Pour vous';

  @override
  String get catalogueSearchHint => 'Rechercher un titre…';

  @override
  String get catalogueSearchClearTooltip => 'Effacer la recherche';

  @override
  String get catalogueFilterButtonLabel => 'Filtres';

  @override
  String get catalogueFilterButtonTooltip => 'Ouvrir les filtres de découverte';

  @override
  String get catalogueFilterDisabledDuringSearchTooltip =>
      'Les filtres ne sont pas disponibles pendant une recherche';

  @override
  String get catalogueFilterDisabledOnForYouTooltip =>
      'Les filtres s\'appliquent aux onglets Films et Séries';

  @override
  String get catalogueFilterDialogTitle => 'Trier et filtrer';

  @override
  String get catalogueFilterDialogCloseTooltip => 'Fermer les filtres';

  @override
  String get catalogueFilterApplyAction => 'Appliquer';

  @override
  String get catalogueFilterResetAction => 'Réinitialiser';

  @override
  String get catalogueFilterSortSectionTitle => 'Trier par';

  @override
  String get catalogueSortPopularityDesc => 'Popularité (décroissante)';

  @override
  String get catalogueSortPopularityAsc => 'Popularité (croissante)';

  @override
  String get catalogueSortReleaseDateDesc => 'Date de sortie (récente)';

  @override
  String get catalogueSortReleaseDateAsc => 'Date de sortie (ancienne)';

  @override
  String get catalogueSortRatingDesc => 'Note TMDB (la plus haute)';

  @override
  String get catalogueSortRatingAsc => 'Note TMDB (la plus basse)';

  @override
  String get catalogueSortTitleAsc => 'Titre (A–Z)';

  @override
  String get catalogueSortTitleDesc => 'Titre (Z–A)';

  @override
  String get catalogueFilterGenreSectionTitle => 'Genre';

  @override
  String get catalogueFilterGenreAllOption => 'Tous les genres';

  @override
  String get catalogueFilterGenreLoading => 'Chargement des genres…';

  @override
  String get catalogueFilterGenreLoadFailed =>
      'Impossible de charger les genres pour le moment.';

  @override
  String get catalogueFilterReleaseYearSectionTitle => 'Année de sortie';

  @override
  String get catalogueFilterYearFromLabel => 'De';

  @override
  String get catalogueFilterYearToLabel => 'À';

  @override
  String get catalogueFilterYearHint => 'ex. 2010';

  @override
  String get catalogueFilterRatingSectionTitle => 'Note TMDB (0–10)';

  @override
  String get catalogueFilterRatingMinLabel => 'Minimum';

  @override
  String get catalogueFilterRatingMaxLabel => 'Maximum';

  @override
  String get catalogueFilterRatingHint => 'ex. 7.5';

  @override
  String get catalogueFilterMinVoteCountLabel => 'Nombre minimum de votes';

  @override
  String get catalogueFilterMinVoteCountHint => 'ex. 100';

  @override
  String get catalogueFilterRuntimeSectionTitle => 'Durée (minutes)';

  @override
  String get catalogueFilterRuntimeMinLabel => 'Durée min';

  @override
  String get catalogueFilterRuntimeMaxLabel => 'Durée max';

  @override
  String get catalogueFilterRuntimeHint => 'ex. 90';

  @override
  String get catalogueFilterOriginalLanguageSectionTitle => 'Langue originale';

  @override
  String get catalogueFilterLanguageAnyOption => 'Toutes les langues';

  @override
  String get catalogueLanguageEnglish => 'Anglais';

  @override
  String get catalogueLanguageFrench => 'Français';

  @override
  String get catalogueLanguageJapanese => 'Japonais';

  @override
  String get catalogueLanguageKorean => 'Coréen';

  @override
  String get catalogueLanguageSpanish => 'Espagnol';

  @override
  String get catalogueLanguageGerman => 'Allemand';

  @override
  String get catalogueLanguageItalian => 'Italien';

  @override
  String get catalogueLanguagePortuguese => 'Portugais';

  @override
  String get catalogueLanguageChinese => 'Chinois';

  @override
  String get catalogueLanguageHindi => 'Hindi';

  @override
  String get catalogueValidationInvalidNumber =>
      'Veuillez saisir un nombre valide.';

  @override
  String get catalogueValidationYearRangeInvalid =>
      'L\'année de début ne peut pas dépasser l\'année de fin.';

  @override
  String get catalogueValidationRatingOutOfBounds =>
      'La note doit être comprise entre 0 et 10.';

  @override
  String get catalogueValidationRatingRangeInvalid =>
      'La note minimale ne peut pas dépasser la note maximale.';

  @override
  String get catalogueValidationVoteCountNegative =>
      'Le nombre de votes doit être supérieur ou égal à 0.';

  @override
  String get catalogueValidationRuntimeNegative =>
      'La durée doit être supérieure ou égale à 0.';

  @override
  String get catalogueValidationRuntimeRangeInvalid =>
      'La durée minimale ne peut pas dépasser la durée maximale.';

  @override
  String get catalogueStatusAvailable => 'Disponible';

  @override
  String get catalogueStatusPartiallyAvailable => 'Partiellement disponible';

  @override
  String get catalogueStatusRequested => 'Demandé';

  @override
  String get catalogueStatusProcessing => 'En cours';

  @override
  String get catalogueStatusPending => 'En attente';

  @override
  String get catalogueDetailCloseTooltip => 'Fermer le détail';

  @override
  String get catalogueDetailCloseLabel => 'Fermer';

  @override
  String get catalogueDetailMediaTypeMovie => 'Film';

  @override
  String get catalogueDetailMediaTypeSeries => 'Série TV';

  @override
  String get catalogueDetailUnrated => 'Non noté';

  @override
  String get catalogueDetailNoOverview =>
      'Aucun synopsis n\'est disponible pour ce titre pour le moment.';

  @override
  String get catalogueDetailPreviewNotice =>
      'Aperçu temporaire — les détails complets et les actions de demande Seerr s\'intégreront dans cet emplacement prochainement.';

  @override
  String get catalogueForYouTrendingTitle => 'Tendances';

  @override
  String catalogueForYouRecommendedWatchedTitle(String title) {
    return 'Parce que vous avez regardé $title';
  }

  @override
  String catalogueForYouRecommendedRequestedTitle(String title) {
    return 'Parce que vous avez demandé $title';
  }

  @override
  String get catalogueForYouWatchlistTitle => 'Ma liste d\'envies';

  @override
  String get catalogueForYouRecentRequestsTitle => 'Mes demandes récentes';

  @override
  String get catalogueForYouPopularMoviesTitle => 'Films populaires';

  @override
  String get catalogueForYouPopularSeriesTitle => 'Séries populaires';

  @override
  String get catalogueForYouUpcomingMoviesTitle => 'Films à venir';

  @override
  String get catalogueForYouUpcomingSeriesTitle => 'Séries à venir';

  @override
  String get catalogueForYouSeeAllAction => 'Voir tout';

  @override
  String get catalogueForYouRailErrorMessage =>
      'Impossible de charger cette section pour le moment.';

  @override
  String get catalogueForYouRailAuthExpiredMessage =>
      'Votre session Seerr a expiré. Reconnectez-vous dans Paramètres → Intégrations.';

  @override
  String get catalogueForYouOpenSettingsAction => 'Ouvrir les paramètres';

  @override
  String get catalogueForYouResetCarouselVariantAction =>
      'Réinitialiser le style de carrousel';

  @override
  String get catalogueForYouEmptyTitle =>
      'Aucune section « Pour vous » activée';

  @override
  String get catalogueForYouEmptyMessage =>
      'Activez une ou plusieurs sections Pour vous dans Paramètres → Modules et drapeaux, ou parcourez Films et Séries.';

  @override
  String get catalogueOpenModulesSettingsAction => 'Ouvrir les modules';

  @override
  String get cataloguePaginationLoading =>
      'Chargement de titres supplémentaires…';

  @override
  String get cataloguePaginationError =>
      'Impossible de charger la page suivante.';

  @override
  String get cataloguePaginationRetryAction => 'Réessayer';

  @override
  String get catalogueUnconfiguredTitle => 'Seerr n\'est pas configuré';

  @override
  String get catalogueUnconfiguredMessage =>
      'Connectez votre serveur Seerr dans Paramètres → Intégrations pour parcourir, rechercher et filtrer le catalogue.';

  @override
  String get catalogueOpenIntegrationsAction => 'Ouvrir les intégrations';

  @override
  String get catalogueAuthExpiredTitle => 'Session Seerr expirée';

  @override
  String get catalogueAuthExpiredMessage =>
      'Votre session ou vos autorisations Seerr ne sont plus valides. Reconnectez-vous dans Paramètres → Intégrations.';

  @override
  String get catalogueReauthenticateAction => 'Reconnecter Seerr';

  @override
  String get catalogueErrorTitle => 'Impossible de charger le catalogue';

  @override
  String get catalogueRetryAction => 'Réessayer';

  @override
  String get catalogueEmptySearchTitle => 'Aucun titre trouvé';

  @override
  String get catalogueEmptySearchMessage =>
      'Aucun résultat ne correspond à votre recherche dans cet onglet.';

  @override
  String get catalogueClearSearchAction => 'Effacer la recherche';

  @override
  String get catalogueEmptyFilteredTitle =>
      'Aucun titre ne correspond à ces filtres';

  @override
  String get catalogueEmptyFilteredMessage =>
      'Essayez d\'élargir vos critères ou de réinitialiser tous les filtres.';

  @override
  String get catalogueResetFiltersAction => 'Réinitialiser les filtres';

  @override
  String get catalogueEmptyDiscoveryTitle => 'Rien à afficher pour le moment';

  @override
  String get catalogueEmptyDiscoveryMessage =>
      'Seerr n\'a retourné aucun élément pour ce flux.';

  @override
  String get catalogueRefreshAction => 'Actualiser';

  @override
  String get catalogueRefreshTooltip => 'Actualiser le catalogue';

  @override
  String get catalogueErrorOffline =>
      'Impossible de joindre votre serveur Seerr. Vérifiez votre réseau et l\'adresse du serveur.';

  @override
  String get catalogueErrorTimeout =>
      'Votre serveur Seerr a mis trop de temps à répondre. Réessayez dans un instant.';

  @override
  String get catalogueErrorTls =>
      'La vérification du certificat TLS a échoué lors de la connexion à Seerr.';

  @override
  String get catalogueErrorUnauthorized =>
      'Votre session Seerr a expiré. Veuillez vous reconnecter dans Paramètres → Intégrations.';

  @override
  String get catalogueErrorForbidden =>
      'Votre compte Seerr ne dispose pas des droits nécessaires pour consulter ce catalogue.';

  @override
  String get catalogueErrorUnexpected =>
      'Seerr a renvoyé une réponse inattendue.';

  @override
  String get catalogueErrorConnectorUnconfigured =>
      'Aucun connecteur de catalogue Seerr n\'est actif dans cette version.';

  @override
  String get catalogueDetailActionRequest => 'Demander';

  @override
  String get catalogueDetailActionRequested => 'Demandé';

  @override
  String get catalogueDetailActionPending => 'En attente';

  @override
  String get catalogueDetailActionRequestMissingSeasons =>
      'Demander les saisons manquantes';

  @override
  String catalogueDetailActionRequestSeason(int seasonNumber) {
    return 'Demander la saison $seasonNumber';
  }

  @override
  String get catalogueDetailActionAvailable => 'Disponible';

  @override
  String get catalogueDetailActionOpenOnJellyfin => 'Ouvrir sur Jellyfin';

  @override
  String get catalogueDetailBadgeOnJellyfin => 'Sur Jellyfin';

  @override
  String get catalogueDetailTooltipCancelRequest =>
      'Annuler la demande en attente';

  @override
  String get catalogueDetailTooltipRemoveMedia => 'Supprimer de Seerr';

  @override
  String get catalogueDetailTooltipRequestRemoval => 'Demander la suppression';

  @override
  String get catalogueDetailSeeMore => 'Voir plus';

  @override
  String get catalogueDetailSeeLess => 'Voir moins';

  @override
  String catalogueDetailSeasonLabel(int seasonNumber) {
    return 'Saison $seasonNumber';
  }

  @override
  String get catalogueDetailSpecialsLabel => 'Spéciaux';

  @override
  String catalogueDetailSeasonsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saisons',
      one: '1 saison',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailAvgEpisodeDuration(int minutes) {
    return '~$minutes min / ép.';
  }

  @override
  String catalogueDetailRuntimeHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String catalogueDetailRuntimeMinutesOnly(int minutes) {
    return '$minutes min';
  }

  @override
  String catalogueDetailYearRange(int startYear, int endYear) {
    return '$startYear–$endYear';
  }

  @override
  String get catalogueDetailUpcomingBadge => 'À venir';

  @override
  String get catalogueDetailAudioLanguagesLabel => 'Langues parlées';

  @override
  String get catalogueDetailNoSeasons => 'Aucune saison disponible';

  @override
  String get catalogueDetailNoEpisodes => 'Aucun épisode disponible';

  @override
  String catalogueDetailRequestDialogTitle(String title) {
    return 'Demander $title';
  }

  @override
  String get catalogueDetailRequestProfileLabel => 'Profil de qualité';

  @override
  String get catalogueDetailRequestServerLabel => 'Serveur';

  @override
  String get catalogueDetailRequestRootFolderLabel => 'Dossier racine';

  @override
  String get catalogueDetailRequest4kToggle => 'Demander en 4K';

  @override
  String get catalogueDetailRequestSeasonsLabel => 'Sélectionner les saisons';

  @override
  String get catalogueDetailRequestDefaultProfileHint =>
      'Cette demande utilisera le profil de qualité par défaut de votre serveur Seerr.';

  @override
  String get catalogueDetailRequestSubmit => 'Envoyer la demande';

  @override
  String get catalogueDetailRequestCancel => 'Annuler';

  @override
  String get catalogueDetailRequestSuccess => 'Demande envoyée à Seerr.';

  @override
  String get catalogueDetailCancelRequestTitle =>
      'Annuler la demande en attente ?';

  @override
  String catalogueDetailCancelRequestMessage(String title) {
    return 'Cette action annule votre demande Seerr en attente pour $title.';
  }

  @override
  String get catalogueDetailCancelRequestConfirm => 'Annuler la demande';

  @override
  String get catalogueDetailCancelRequestSuccess =>
      'Demande en attente annulée.';

  @override
  String catalogueDetailAdminRemoveTitle(String title) {
    return 'Supprimer $title ?';
  }

  @override
  String get catalogueDetailAdminRemoveMessage =>
      'Cette action supprime la fiche média de Seerr afin qu’elle puisse être redemandée ultérieurement.';

  @override
  String get catalogueDetailAdminRemoveDeleteFilesToggle =>
      'Supprimer également les fichiers dans Radarr / Sonarr';

  @override
  String get catalogueDetailAdminRemoveConfirm => 'Supprimer';

  @override
  String get catalogueDetailAdminRemoveSuccess => 'Média supprimé de Seerr.';

  @override
  String catalogueDetailUserRemovalTitle(String title) {
    return 'Demander la suppression de $title ?';
  }

  @override
  String get catalogueDetailUserRemovalMessage =>
      'Envoie un signalement de demande de suppression aux administrateurs Seerr.';

  @override
  String get catalogueDetailUserRemovalNoteHint =>
      'Note facultative (ex. déjà vu, plus nécessaire)';

  @override
  String get catalogueDetailUserRemovalIssuePrefix => 'Demande de suppression';

  @override
  String get catalogueDetailUserRemovalSubmit => 'Envoyer la demande';

  @override
  String get catalogueDetailUserRemovalSuccess =>
      'Demande de suppression envoyée à Seerr.';

  @override
  String get catalogueDetailPermissionDenied =>
      'Votre compte Seerr ne dispose pas des autorisations pour cette action.';

  @override
  String get catalogueDetailSessionExpiredTitle => 'Session Seerr expirée';

  @override
  String get catalogueDetailSessionExpiredAction =>
      'Ouvrir Paramètres → Intégrations';

  @override
  String get catalogueDetailEpisodesErrorTitle =>
      'Impossible de charger les épisodes';

  @override
  String get catalogueDetailResetVariantAction =>
      'Rétablir la mise en page par défaut';

  @override
  String get catalogueDetailActionError =>
      'Impossible de terminer l’action Seerr. Veuillez réessayer.';

  @override
  String get catalogueDetailTooltipAddToWishlist =>
      'Ajouter à ma liste d\'envies';

  @override
  String get catalogueDetailTooltipRemoveFromWishlist =>
      'Retirer de ma liste d\'envies';

  @override
  String get catalogueDetailWishlistAddedSuccess =>
      'Ajouté à votre liste d\'envies Seerr.';

  @override
  String get catalogueDetailWishlistRemovedSuccess =>
      'Retiré de votre liste d\'envies Seerr.';

  @override
  String get catalogueDetailWishlistError =>
      'Impossible de mettre à jour votre liste d\'envies Seerr. Veuillez réessayer.';

  @override
  String get catalogueDetailActionWatchTrailer => 'Voir la bande-annonce';

  @override
  String get catalogueDetailTooltipMuteTrailer => 'Couper le son de l\'aperçu';

  @override
  String get catalogueDetailTooltipUnmuteTrailer =>
      'Activer le son de l\'aperçu';

  @override
  String get catalogueVpnSetupRequiredTitle =>
      'Configuration VPN WireGuard requise';

  @override
  String get catalogueVpnSetupRequiredMessage =>
      'Le mode VPN est actif sans profil WireGuard configuré. Tout le trafic Seerr est bloqué jusqu\'à la configuration d\'un tunnel ou le passage en mode Web.';

  @override
  String get catalogueVpnDisconnectedTitle => 'VPN WireGuard déconnecté';

  @override
  String get catalogueVpnDisconnectedMessage =>
      'Votre tunnel WireGuard est déconnecté. Connectez le tunnel dans Réseau & VPN ou passez en mode Web pour parcourir le catalogue.';

  @override
  String get catalogueMissingModeUrlTitle =>
      'URL du serveur requise pour le mode actif';

  @override
  String get catalogueMissingModeUrlMessage =>
      'Aucune URL Seerr n\'est configurée pour le mode de transport actuel. Modifiez les URL du serveur dans Paramètres → Intégrations.';

  @override
  String get catalogueOpenNetworkVpnAction => 'Ouvrir Réseau & VPN';

  @override
  String catalogueDetailCreditsDirectorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Réalisateurs',
      one: 'Réalisateur',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailCreditsCreatorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Créateurs',
      one: 'Créateur',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailCreditsWriterLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Scénaristes',
      one: 'Scénariste',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailCreditsStudioLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Studios',
      one: 'Studio',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailCreditsNetworkLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Chaînes',
      one: 'Chaîne',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailCreditsOverflowMore(int count) {
    return '+$count autres';
  }

  @override
  String get catalogueDetailCreditsCastTitle => 'Distribution';

  @override
  String catalogueDetailCreditsCastRoleSemantics(String actor, String role) {
    return '$actor dans le rôle de $role';
  }
}
