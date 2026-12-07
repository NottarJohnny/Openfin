// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'openfin_mobile_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class OpenfinMobileLocalizationsFr extends OpenfinMobileLocalizations {
  OpenfinMobileLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Openfin';

  @override
  String get dockDestinationCatalogue => 'Catalogue';

  @override
  String get dockDestinationMovies => 'Films';

  @override
  String get dockDestinationSeries => 'Séries';

  @override
  String get dockDestinationSettings => 'Paramètres';

  @override
  String dockDestinationSemantics(String label) {
    return 'Onglet $label';
  }

  @override
  String get compactDetailBackLabel => 'Retour';

  @override
  String get compactDetailBackTooltip => 'Revenir à la liste';

  @override
  String get showcaseOfflinePreviewBadge => 'Aperçu hors ligne';

  @override
  String get showcaseOfflinePreviewCaption =>
      'Données locales de démonstration. Les serveurs Jellyfin et Seerr seront configurés dans Paramètres lors d\'une prochaine étape.';

  @override
  String get showcaseCatalogueSubtitle => 'Aperçu découverte Seerr';

  @override
  String get showcaseMoviesSubtitle => 'Aperçu bibliothèque films Jellyfin';

  @override
  String get showcaseSeriesSubtitle => 'Aperçu bibliothèque séries Jellyfin';

  @override
  String get showcaseSettingsSubtitle =>
      'Apparence, Liquid Glass et diagnostics';

  @override
  String get showcaseStatusAvailable => 'Disponible';

  @override
  String get showcaseStatusRequested => 'Demandé';

  @override
  String get showcaseStatusNotRequested => 'Non demandé';

  @override
  String get showcaseStatusContinueWatching => 'Continuer';

  @override
  String get showcaseStatusWatched => 'Vu';

  @override
  String get showcaseStatusInProgress => 'En cours';

  @override
  String get showcaseSpec4kHdr => '4K HDR';

  @override
  String get showcaseSpecDolbyAtmos => 'Dolby Atmos';

  @override
  String get showcaseSpecFullHd => '1080p';

  @override
  String get showcaseSynopsisHeader => 'Synopsis';

  @override
  String get showcaseEpisodesHeader => 'Épisodes';

  @override
  String showcaseWatchProgressLabel(int percent) {
    return '$percent % visionné';
  }

  @override
  String get showcaseActionPlayPreview => 'Lire l\'aperçu';

  @override
  String get showcaseActionResumePreview => 'Reprendre l\'aperçu';

  @override
  String get showcaseActionRequestPreview => 'Demander (aperçu)';

  @override
  String get showcaseActionCancelRequestPreview => 'Annuler la demande';

  @override
  String get showcaseActionAvailableReady => 'Prêt dans la bibliothèque';

  @override
  String get showcasePlaybackPreviewTitle => 'Aperçu du lecteur';

  @override
  String showcasePlaybackPreviewMessage(String mediaTitle) {
    return '« $mediaTitle » est lancé en mode démonstration hors ligne. Le lecteur vidéo sera intégré lors d\'une prochaine étape.';
  }

  @override
  String get showcaseCatalogueItem1Title => 'Eclipse Horizon';

  @override
  String get showcaseCatalogueItem1Meta => '2026 • Science-fiction • 2h 14min';

  @override
  String get showcaseCatalogueItem1Synopsis =>
      'Une cartographe spatiale décode une lentille gravitationnelle lumineuse près d\'Europe, révélant un relais silencieux laissé par une civilisation disparue.';

  @override
  String get showcaseCatalogueItem2Title => 'Protocole Starfall';

  @override
  String get showcaseCatalogueItem2Meta => '2025 • Thriller • 1h 58min';

  @override
  String get showcaseCatalogueItem2Synopsis =>
      'Lorsqu\'un observatoire atmosphérique perd le contact avec trois stations polaires, un analyste acoustique dispose de douze heures avant une tempête solaire.';

  @override
  String get showcaseCatalogueItem3Title => 'Archives de Minuit';

  @override
  String get showcaseCatalogueItem3Meta => '2026 • Mystère • 2h 06min';

  @override
  String get showcaseCatalogueItem3Synopsis =>
      'Dans une cinémathèque souterraine à Lyon, un restaurateur découvre une bobine 70 mm non répertoriée dont les scènes font écho à de réelles disparitions.';

  @override
  String get showcaseMovieItem1Title => 'Méridien Néon';

  @override
  String get showcaseMovieItem1Meta => '2025 • Néo-Noir • 2h 08min';

  @override
  String get showcaseMovieItem1Synopsis =>
      'Au fil des lignes aériennes détrempées par la pluie, un ingénieur du son retraité remonte la piste d\'une transmission mystérieuse sur le réseau nocturne.';

  @override
  String get showcaseMovieItem2Title => 'Écho Solaris';

  @override
  String get showcaseMovieItem2Meta => '2024 • Drame • 1h 52min';

  @override
  String get showcaseMovieItem2Synopsis =>
      'Deux proches longtemps séparés se retrouvent dans un radiotélescope du désert pour enregistrer un ultime transit astronomique avant la fermeture du site.';

  @override
  String get showcaseMovieItem3Title => 'Velours Noir';

  @override
  String get showcaseMovieItem3Meta => '2023 • Policier • 1h 46min';

  @override
  String get showcaseMovieItem3Synopsis =>
      'Lors d\'un festival de cinéma alpin isolé par la neige, un projectionniste reconstitue un casse audacieux dissimulé entre deux photogrammes.';

  @override
  String get showcaseSeriesItem1Title => 'Chroniques de Verre';

  @override
  String get showcaseSeriesItem1Meta => '2025 • 2 saisons • 16 épisodes';

  @override
  String get showcaseSeriesItem1Synopsis =>
      'Des architectes bâtissant un sanctuaire océanique flottant mettent au jour rivalités politiques et technologies maritimes enfouies sous les dômes de verre.';

  @override
  String get showcaseSeriesItem1Ep1Code => 'S01E01';

  @override
  String get showcaseSeriesItem1Ep1Title => 'Point de réfraction';

  @override
  String get showcaseSeriesItem1Ep1Duration => '52 min';

  @override
  String get showcaseSeriesItem1Ep2Code => 'S01E02';

  @override
  String get showcaseSeriesItem1Ep2Title => 'Fondations marines';

  @override
  String get showcaseSeriesItem1Ep2Duration => '48 min';

  @override
  String get showcaseSeriesItem1Ep3Code => 'S01E03';

  @override
  String get showcaseSeriesItem1Ep3Title => 'Courant profond';

  @override
  String get showcaseSeriesItem1Ep3Duration => '55 min';

  @override
  String get showcaseSeriesItem2Title => 'Dérive Orbitale';

  @override
  String get showcaseSeriesItem2Meta => '2024 • 1 saison • 10 épisodes';

  @override
  String get showcaseSeriesItem2Synopsis =>
      'Un équipage de récupération dérivant au-delà de Mars négocie de fragiles alliances avec l\'IA d\'une station autonome tout en économisant son carburant.';

  @override
  String get showcaseSeriesItem2Ep1Code => 'S01E01';

  @override
  String get showcaseSeriesItem2Ep1Title => 'Poussée d\'apogée';

  @override
  String get showcaseSeriesItem2Ep1Duration => '49 min';

  @override
  String get showcaseSeriesItem2Ep2Code => 'S01E02';

  @override
  String get showcaseSeriesItem2Ep2Title => 'Télémétrie silencieuse';

  @override
  String get showcaseSeriesItem2Ep2Duration => '51 min';

  @override
  String get showcaseSeriesItem3Title => 'Le Signal Calme';

  @override
  String get showcaseSeriesItem3Meta => '2026 • 1 saison • 8 épisodes';

  @override
  String get showcaseSeriesItem3Synopsis =>
      'Dans un village côtier nordique, une biologiste marine et un gardien de phare traquent une harmonique sous-marine récurrente à chaque solstice d\'hiver.';

  @override
  String get showcaseSeriesItem3Ep1Code => 'S01E01';

  @override
  String get showcaseSeriesItem3Ep1Title => 'Solstice d\'hiver';

  @override
  String get showcaseSeriesItem3Ep1Duration => '54 min';

  @override
  String get showcaseSeriesItem3Ep2Code => 'S01E02';

  @override
  String get showcaseSeriesItem3Ep2Title => 'Balise engloutie';

  @override
  String get showcaseSeriesItem3Ep2Duration => '50 min';

  @override
  String get settingsCategoryAppearanceTitle => 'Apparence';

  @override
  String get settingsCategoryAppearanceSubtitle =>
      'Mode de thème, palettes et 3 couleurs d\'accent';

  @override
  String get settingsCategoryGlassTitle => 'Verre et accessibilité';

  @override
  String get settingsCategoryGlassSubtitle =>
      'Transparence réduite, budget flou et galerie';

  @override
  String get settingsCategoryDiagnosticsTitle => 'À propos et diagnostics';

  @override
  String get settingsCategoryDiagnosticsSubtitle =>
      'État du noyau, langue et point de rupture';

  @override
  String bootstrapGreetingHeadline(String applicationName) {
    return 'Bonjour, $applicationName !';
  }

  @override
  String bootstrapGreetingSubtitle(String corePackage) {
    return 'Connecté localement à $corePackage. Interface Dark Cinema Liquid Glass active.';
  }

  @override
  String bootstrapGreetingLocaleBadge(String localeCode) {
    return 'Langue : $localeCode';
  }

  @override
  String get bootstrapGreetingFallbackNotice =>
      'La langue de votre appareil n\'est pas encore prise en charge. Affichage en anglais par défaut.';

  @override
  String get bootstrapGreetingFallbackTitle => 'Repli linguistique actif';

  @override
  String get bootstrapGreetingLoadingLabel =>
      'Chargement des diagnostics Openfin';

  @override
  String get themeModeSectionTitle => 'Mode de thème';

  @override
  String get themeModeSectionSubtitle =>
      'Basculez en direct entre Dark Cinema et Light Pearlescent.';

  @override
  String get themeModeSystem => 'Système';

  @override
  String get themeModeLight => 'Clair';

  @override
  String get themeModeDark => 'Sombre';

  @override
  String get accentPaletteSectionTitle => 'Palette d\'accent';

  @override
  String get accentPaletteSectionSubtitle =>
      'Personnalisez Primaire, Secondaire et Tertiaire avec contraste WCAG AA garanti.';

  @override
  String get accentPalettePresetsLabel => 'Palettes prédéfinies';

  @override
  String get accentPaletteLiveContrastLabel =>
      'Aperçu contraste WCAG AA en direct';

  @override
  String get accentPresetOpenfinCrimson => 'Openfin Crimson';

  @override
  String get accentPresetOpenfinAurora => 'Openfin Aurora';

  @override
  String get accentPresetCinemaViolet => 'Cinema Violet';

  @override
  String get accentPresetEmeraldStudio => 'Emerald Studio';

  @override
  String get accentPresetSunsetAmber => 'Sunset Amber';

  @override
  String get accentRolePrimary => 'Primaire';

  @override
  String get accentRoleSecondary => 'Secondaire';

  @override
  String get accentRoleTertiary => 'Tertiaire';

  @override
  String accentSwatchSemantics(String roleLabel, String hexCode) {
    return 'Nuance d\'accent $roleLabel $hexCode';
  }

  @override
  String get accentPaletteResetButton => 'Réinitialiser par défaut';

  @override
  String get reducedTransparencySwitchTitle => 'Réduire la transparence';

  @override
  String get reducedTransparencySwitchSubtitle =>
      'Désactive le flou d\'arrière-plan partout et bascule les panneaux, cartes et le dock en surfaces opaques à fort contraste.';

  @override
  String get osHighContrastBannerTitle => 'Contraste élevé système actif';

  @override
  String get osHighContrastBannerMessage =>
      'Votre système demande un contraste élevé ou une transparence réduite. Openfin applique automatiquement des surfaces opaques sans flou.';

  @override
  String get glassGallerySectionTitle => 'Niveaux Liquid Glass et composants';

  @override
  String get glassGallerySectionSubtitle =>
      'Aperçu des quatre niveaux de verre et des composants atomiques. Les cartes imbriquées désactivent le flou pour respecter le budget <= 2 couches.';

  @override
  String get glassTierSubtleBadge => 'Subtil';

  @override
  String get glassTierRegularBadge => 'Régulier';

  @override
  String get glassTierElevatedBadge => 'Élevé';

  @override
  String get glassTierDockBadge => 'Dock';

  @override
  String get glassTierSubtleTitle => 'Niveau Subtil';

  @override
  String get glassTierSubtleDescription =>
      'Flou 0 • Cartes défilantes et éléments internes';

  @override
  String get glassTierRegularTitle => 'Niveau Régulier';

  @override
  String get glassTierRegularDescription =>
      'Flou 16 • Panneaux Maître et Détail flottants';

  @override
  String get glassTierElevatedTitle => 'Niveau Élevé';

  @override
  String get glassTierElevatedDescription =>
      'Flou 22 • Modales, feuilles et superpositions';

  @override
  String get glassTierDockTitle => 'Niveau Dock';

  @override
  String get glassTierDockDescription =>
      'Flou 26 • Pilule de navigation flottante';

  @override
  String get glassGallerySamplePrimaryButton => 'Action principale';

  @override
  String get glassGallerySampleSecondaryButton => 'Verre secondaire';

  @override
  String get glassGallerySampleChipLabel => 'Puce sélectionnée';

  @override
  String get diagnosticsRuntimeSectionTitle =>
      'État d\'affichage et Liquid Glass';

  @override
  String diagnosticsBreakpointLabel(String breakpointName) {
    return 'Format : $breakpointName';
  }

  @override
  String get diagnosticsBreakpointCompact => 'Compact (< 600dp)';

  @override
  String get diagnosticsBreakpointMedium => 'Moyen (600–1024dp)';

  @override
  String get diagnosticsBreakpointExpanded => 'Étendu (>= 1024dp)';

  @override
  String get diagnosticsTransparencyLiquidGlass => 'Mode : Liquid Glass';

  @override
  String get diagnosticsTransparencyReducedUser =>
      'Mode : Transparence réduite (utilisateur)';

  @override
  String get diagnosticsTransparencyReducedOs =>
      'Mode : Transparence réduite (système)';

  @override
  String get emptyStatePreviewSectionTitle => 'Aperçu d\'état vide';

  @override
  String get emptyStatePreviewTitle => 'Aucun serveur configuré';

  @override
  String get emptyStatePreviewMessage =>
      'La configuration Jellyfin et Seerr apparaîtra ici dès l\'ajout des modules connecteurs.';

  @override
  String get emptyDetailFallbackTitle => 'Sélectionnez un élément';

  @override
  String get emptyDetailFallbackMessage =>
      'Choisissez un élément dans la liste Maître pour afficher ses détails Glass.';

  @override
  String get errorBannerTitle => 'Impossible d\'effectuer l\'action';

  @override
  String get errorBannerDismissButton => 'Fermer';

  @override
  String get errorInvalidLocaleCode =>
      'Le code de langue demandé est invalide.';

  @override
  String get errorEmptyThemePreferencesUpdate =>
      'Aucune modification d\'apparence n\'a été fournie.';

  @override
  String get errorInvalidAccentColor =>
      'La couleur d\'accent sélectionnée est invalide. L\'apparence précédente a été conservée.';

  @override
  String get errorUnexpected =>
      'Une erreur inattendue est survenue. L\'apparence par défaut reste active.';
}
