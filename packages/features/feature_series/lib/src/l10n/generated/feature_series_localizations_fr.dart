// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_series_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class FeatureSeriesLocalizationsFr extends FeatureSeriesLocalizations {
  FeatureSeriesLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get seriesHeaderTitle => 'Séries';

  @override
  String get seriesLibraryAllLabel => 'Tout';

  @override
  String get seriesFilterButtonTooltip => 'Trier et filtrer les séries';

  @override
  String get seriesSearchToggleTooltip => 'Rechercher des séries';

  @override
  String get seriesSearchHint => 'Rechercher des séries...';

  @override
  String get seriesSearchClearTooltip => 'Effacer la recherche';

  @override
  String get seriesFilterDialogTitle => 'Trier et filtrer';

  @override
  String get seriesFilterCloseTooltip => 'Fermer les filtres';

  @override
  String get seriesFilterSortSectionTitle => 'Trier par';

  @override
  String get seriesFilterSortTitleAsc => 'Titre (A–Z)';

  @override
  String get seriesFilterSortTitleDesc => 'Titre (Z–A)';

  @override
  String get seriesFilterSortDateAddedDesc => 'Date d\'ajout (Récent)';

  @override
  String get seriesFilterSortDateAddedAsc => 'Date d\'ajout (Ancien)';

  @override
  String get seriesFilterSortPremiereDateDesc => 'Première diffusion (Récente)';

  @override
  String get seriesFilterSortPremiereDateAsc => 'Première diffusion (Ancienne)';

  @override
  String get seriesFilterSortRatingDesc => 'Note (Plus élevée)';

  @override
  String get seriesFilterSortRatingAsc => 'Note (Plus basse)';

  @override
  String get seriesFilterGenreSectionTitle => 'Genre';

  @override
  String get seriesFilterGenreAllOption => 'Tous les genres';

  @override
  String get seriesFilterGenreLoading => 'Chargement des genres...';

  @override
  String get seriesFilterGenreUnavailable =>
      'Les genres sont actuellement indisponibles.';

  @override
  String get seriesFilterGenreRetryAction => 'Réessayer';

  @override
  String get seriesFilterWatchedSectionTitle => 'Statut de visionnage';

  @override
  String get seriesFilterWatchedAll => 'Toutes';

  @override
  String get seriesFilterWatchedUnwatched => 'Non vues';

  @override
  String get seriesFilterWatchedPlayed => 'Vues';

  @override
  String get seriesFilterFavoritesOnlyTitle => 'Favoris uniquement';

  @override
  String get seriesFilterFavoritesOnlySubtitle =>
      'Afficher uniquement les séries marquées comme favorites sur Jellyfin.';

  @override
  String get seriesFilterResetAction => 'Réinitialiser';

  @override
  String get seriesFilterApplyAction => 'Appliquer';

  @override
  String get seriesPosterWatchedBadge => 'Vue';

  @override
  String seriesPosterRatingSemanticLabel(String rating) {
    return 'Note communautaire $rating';
  }

  @override
  String seriesPosterUnplayedEpisodesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count épisodes non vus',
      one: '1 épisode non vu',
    );
    return '$_temp0';
  }

  @override
  String get seriesPaginationLoading => 'Chargement de plus de séries...';

  @override
  String get seriesPaginationError => 'Impossible de charger plus de séries.';

  @override
  String get seriesPaginationRetryAction => 'Réessayer';

  @override
  String get seriesDetailCloseLabel => 'Fermer';

  @override
  String get seriesDetailCloseTooltip => 'Fermer l\'aperçu de la série';

  @override
  String get seriesDetailUnrated => 'Non notée';

  @override
  String get seriesDetailNoOverview =>
      'Aucun synopsis n\'est disponible pour cette série.';

  @override
  String get seriesDetailStatusContinuing => 'En cours';

  @override
  String get seriesDetailStatusEnded => 'Terminée';

  @override
  String seriesDetailYearRange(int startYear, int endYear) {
    return '$startYear–$endYear';
  }

  @override
  String seriesDetailYearRangeOngoing(int startYear) {
    return '$startYear–';
  }

  @override
  String get seriesDetailStatusWatched => 'Vue';

  @override
  String seriesDetailUnplayedEpisodesSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count épisodes non vus',
      one: '1 épisode non vu',
    );
    return '$_temp0';
  }

  @override
  String get seriesDetailPreviewNotice =>
      'Conteneur d\'aperçu — la vue détaillée complète avec saisons, épisodes, distribution et lecture arrivera dans une prochaine mise à jour.';

  @override
  String get seriesUnconfiguredTitle =>
      'Connectez Jellyfin pour parcourir vos séries';

  @override
  String get seriesUnconfiguredMessage =>
      'Configurez votre serveur Jellyfin dans les Paramètres pour parcourir, rechercher et filtrer vos bibliothèques de séries.';

  @override
  String get seriesOpenIntegrationsAction => 'Ouvrir les intégrations';

  @override
  String get seriesAuthExpiredTitle => 'Session Jellyfin expirée';

  @override
  String get seriesAuthExpiredMessage =>
      'Votre session Jellyfin n\'est plus valide ou manque d\'autorisations. Reconnectez-vous dans les Paramètres pour continuer.';

  @override
  String get seriesReauthenticateAction => 'Reconnecter Jellyfin';

  @override
  String get seriesErrorTitle => 'Impossible de charger les séries';

  @override
  String get seriesErrorOffline =>
      'Votre serveur Jellyfin est inaccessible. Vérifiez votre connexion réseau et l\'état du serveur.';

  @override
  String get seriesErrorTimeout =>
      'Le serveur Jellyfin a mis trop de temps à répondre. Veuillez réessayer.';

  @override
  String get seriesErrorTls =>
      'La vérification HTTPS du certificat de votre serveur Jellyfin a échoué.';

  @override
  String get seriesErrorUnexpected =>
      'Jellyfin a renvoyé une réponse inattendue lors du chargement des séries.';

  @override
  String get seriesRetryAction => 'Réessayer';

  @override
  String get seriesEmptyLibraryTitle => 'Aucune série trouvée';

  @override
  String get seriesEmptyLibraryMessage =>
      'Aucune série n\'a encore été trouvée dans cette bibliothèque Jellyfin.';

  @override
  String get seriesRefreshAction => 'Actualiser';

  @override
  String get seriesEmptyMatchesTitle => 'Aucune série correspondante';

  @override
  String get seriesEmptyMatchesMessage =>
      'Aucune série ne correspond à votre recherche ou à vos filtres actifs.';

  @override
  String get seriesClearFiltersAction => 'Effacer les filtres';

  @override
  String get seriesClearSearchAction => 'Effacer la recherche';
}
