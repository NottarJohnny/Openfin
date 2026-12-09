// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_movies_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class FeatureMoviesLocalizationsFr extends FeatureMoviesLocalizations {
  FeatureMoviesLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get moviesHeaderTitle => 'Films';

  @override
  String get moviesLibraryAllLabel => 'Tous';

  @override
  String get moviesFilterButtonTooltip => 'Trier et filtrer les films';

  @override
  String get moviesSearchToggleTooltip => 'Rechercher des films';

  @override
  String get moviesSearchHint => 'Rechercher des films...';

  @override
  String get moviesSearchClearTooltip => 'Effacer la recherche';

  @override
  String get moviesFilterDialogTitle => 'Trier et filtrer';

  @override
  String get moviesFilterCloseTooltip => 'Fermer les filtres';

  @override
  String get moviesFilterSortSectionTitle => 'Trier par';

  @override
  String get moviesFilterSortTitleAsc => 'Titre (A–Z)';

  @override
  String get moviesFilterSortTitleDesc => 'Titre (Z–A)';

  @override
  String get moviesFilterSortDateAddedDesc => 'Date d\'ajout (Récent)';

  @override
  String get moviesFilterSortDateAddedAsc => 'Date d\'ajout (Ancien)';

  @override
  String get moviesFilterSortReleaseDateDesc => 'Date de sortie (Récente)';

  @override
  String get moviesFilterSortReleaseDateAsc => 'Date de sortie (Ancienne)';

  @override
  String get moviesFilterSortRatingDesc => 'Note (Plus élevée)';

  @override
  String get moviesFilterSortRatingAsc => 'Note (Plus basse)';

  @override
  String get moviesFilterGenreSectionTitle => 'Genre';

  @override
  String get moviesFilterGenreAllOption => 'Tous les genres';

  @override
  String get moviesFilterGenreLoading => 'Chargement des genres...';

  @override
  String get moviesFilterGenreUnavailable =>
      'Les genres sont actuellement indisponibles.';

  @override
  String get moviesFilterGenreRetryAction => 'Réessayer';

  @override
  String get moviesFilterWatchedSectionTitle => 'Statut de visionnage';

  @override
  String get moviesFilterWatchedAll => 'Tous';

  @override
  String get moviesFilterWatchedUnwatched => 'Non vus';

  @override
  String get moviesFilterWatchedPlayed => 'Vus';

  @override
  String get moviesFilterFavoritesOnlyTitle => 'Favoris uniquement';

  @override
  String get moviesFilterFavoritesOnlySubtitle =>
      'Afficher uniquement les films marqués comme favoris sur Jellyfin.';

  @override
  String get moviesFilterResetAction => 'Réinitialiser';

  @override
  String get moviesFilterApplyAction => 'Appliquer';

  @override
  String get moviesPosterWatchedBadge => 'Vu';

  @override
  String moviesPosterResumeSemanticLabel(int percent) {
    return '$percent% visionné';
  }

  @override
  String moviesPosterRatingSemanticLabel(String rating) {
    return 'Note communautaire $rating';
  }

  @override
  String get moviesPaginationLoading => 'Chargement de plus de films...';

  @override
  String get moviesPaginationError => 'Impossible de charger plus de films.';

  @override
  String get moviesPaginationRetryAction => 'Réessayer';

  @override
  String get moviesDetailCloseLabel => 'Fermer';

  @override
  String get moviesDetailCloseTooltip => 'Fermer l\'aperçu du film';

  @override
  String get moviesDetailUnrated => 'Non noté';

  @override
  String get moviesDetailNoOverview =>
      'Aucun synopsis n\'est disponible pour ce film.';

  @override
  String get moviesDetailStatusWatched => 'Vu';

  @override
  String moviesDetailStatusInProgress(int percent) {
    return 'En cours ($percent%)';
  }

  @override
  String moviesDetailRuntimeHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String moviesDetailRuntimeMinutesOnly(int minutes) {
    return '$minutes min';
  }

  @override
  String get moviesDetailPreviewNotice =>
      'Conteneur d\'aperçu — la vue détaillée complète avec ambiance visuelle, distribution et lecture arrivera dans une prochaine mise à jour.';

  @override
  String get moviesUnconfiguredTitle =>
      'Connectez Jellyfin pour parcourir vos films';

  @override
  String get moviesUnconfiguredMessage =>
      'Configurez votre serveur Jellyfin dans les Paramètres pour parcourir, rechercher et filtrer vos bibliothèques de films.';

  @override
  String get moviesOpenIntegrationsAction => 'Ouvrir les intégrations';

  @override
  String get moviesAuthExpiredTitle => 'Session Jellyfin expirée';

  @override
  String get moviesAuthExpiredMessage =>
      'Votre session Jellyfin n\'est plus valide ou manque d\'autorisations. Reconnectez-vous dans les Paramètres pour continuer.';

  @override
  String get moviesReauthenticateAction => 'Reconnecter Jellyfin';

  @override
  String get moviesErrorTitle => 'Impossible de charger les films';

  @override
  String get moviesErrorOffline =>
      'Votre serveur Jellyfin est inaccessible. Vérifiez votre connexion réseau et l\'état du serveur.';

  @override
  String get moviesErrorTimeout =>
      'Le serveur Jellyfin a mis trop de temps à répondre. Veuillez réessayer.';

  @override
  String get moviesErrorTls =>
      'La vérification HTTPS du certificat de votre serveur Jellyfin a échoué.';

  @override
  String get moviesErrorUnexpected =>
      'Jellyfin a renvoyé une réponse inattendue lors du chargement des films.';

  @override
  String get moviesRetryAction => 'Réessayer';

  @override
  String get moviesEmptyLibraryTitle => 'Aucun film trouvé';

  @override
  String get moviesEmptyLibraryMessage =>
      'Aucun film n\'a encore été trouvé dans cette bibliothèque Jellyfin.';

  @override
  String get moviesRefreshAction => 'Actualiser';

  @override
  String get moviesEmptyMatchesTitle => 'Aucun film correspondant';

  @override
  String get moviesEmptyMatchesMessage =>
      'Aucun film ne correspond à votre recherche ou à vos filtres actifs.';

  @override
  String get moviesClearFiltersAction => 'Effacer les filtres';

  @override
  String get moviesClearSearchAction => 'Effacer la recherche';
}
