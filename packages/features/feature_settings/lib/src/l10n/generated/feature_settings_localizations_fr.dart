// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_settings_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class FeatureSettingsLocalizationsFr extends FeatureSettingsLocalizations {
  FeatureSettingsLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get settingsCategoryAppearanceTitle => 'Apparence et langue';

  @override
  String get settingsCategoryModulesTitle => 'Modules et drapeaux';

  @override
  String get settingsCategoryIntegrationsTitle => 'Intégrations';

  @override
  String get settingsCategoryComponentsTitle => 'Composants UI';

  @override
  String get settingsCategoryDiagnosticsTitle => 'À propos et diagnostics';

  @override
  String get compactDetailBackLabel => 'Retour';

  @override
  String get compactDetailBackTooltip => 'Revenir aux catégories de paramètres';

  @override
  String get emptyDetailFallbackTitle => 'Sélectionnez une catégorie';

  @override
  String get emptyDetailFallbackMessage =>
      'Choisissez une catégorie de paramètres dans la liste pour configurer Openfin.';

  @override
  String get languageSectionTitle => 'Langue';

  @override
  String get languageSectionSubtitle =>
      'Choisissez la langue de l\'interface Openfin en direct sans redémarrer.';

  @override
  String get languageOptionSystem => 'Système';

  @override
  String get languageOptionEnglish => 'English';

  @override
  String get languageOptionFrench => 'Français';

  @override
  String get themeModeSectionTitle => 'Mode de thème';

  @override
  String get themeModeSectionSubtitle =>
      'Basculez en direct entre Dark Cinema et Light Pearlescent Glass.';

  @override
  String get themeModeSystem => 'Système';

  @override
  String get themeModeLight => 'Clair';

  @override
  String get themeModeDark => 'Sombre';

  @override
  String get accentPaletteSectionTitle => 'Palette d\'accents';

  @override
  String get accentPaletteSectionSubtitle =>
      'Personnalisez les rôles Primaire, Secondaire et Tertiaire avec contraste WCAG AA automatique.';

  @override
  String get accentPalettePresetsLabel => 'Préréglages';

  @override
  String get accentPaletteLiveContrastLabel => 'Aperçu WCAG AA en direct';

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
  String get accentPaletteResetButton =>
      'Réinitialiser l\'apparence par défaut';

  @override
  String get reducedTransparencySectionTitle => 'Glass et accessibilité';

  @override
  String get reducedTransparencySwitchTitle => 'Transparence réduite';

  @override
  String get reducedTransparencySwitchSubtitle =>
      'Désactive globalement le flou Glass et bascule panneaux, cartes et dock vers des surfaces opaques à contraste élevé.';

  @override
  String get osHighContrastBannerTitle => 'Contraste élevé du système actif';

  @override
  String get osHighContrastBannerMessage =>
      'Votre système d\'exploitation demande un contraste élevé / une transparence réduite. Openfin applique automatiquement des surfaces opaques sans flou.';

  @override
  String get modulesSectionHeaderTitle => 'Modules de page (Dock)';

  @override
  String get modulesSectionHeaderSubtitle =>
      'Activez ou désactivez les destinations principales dans le Dock flottant.';

  @override
  String get sectionsSectionHeaderTitle => 'Sections UI (Emplacements)';

  @override
  String get sectionsSectionHeaderSubtitle =>
      'Activez ou désactivez les sections UI indépendantes dans les écrans.';

  @override
  String get featureFlagBadgeCore => 'Noyau';

  @override
  String get featureFlagBadgePermanent => 'Permanent';

  @override
  String get featureFlagBadgeExperimental => 'Expérimental';

  @override
  String get featureFlagCoreLockedHint =>
      'Noyau — Toujours activé afin de pouvoir gérer serveurs et réactiver les modules.';

  @override
  String get featureFlagDependencyLockedHint =>
      'Inactif car un module parent requis est désactivé.';

  @override
  String get featureFlagsResetButton => 'Réinitialiser par défaut';

  @override
  String get flagModuleCatalogueTitle => 'Catalogue';

  @override
  String get flagModuleCatalogueDescription =>
      'Destination de découverte et de demandes Seerr dans le Dock flottant.';

  @override
  String get flagModuleLibraryTitle => 'Bibliothèque';

  @override
  String get flagModuleLibraryDescription =>
      'Destination unifiée de votre bibliothèque personnelle Jellyfin (Films et Séries) dans le Dock flottant.';

  @override
  String get flagModuleSettingsTitle => 'Paramètres';

  @override
  String get flagModuleSettingsDescription =>
      'Configuration centrale, intégrations serveur et drapeaux de fonctionnalités.';

  @override
  String get flagSectionSettingsDiagnosticsTitle => 'Diagnostics d\'exécution';

  @override
  String get flagSectionSettingsDiagnosticsDescription =>
      'Affiche l\'accueil openfin_core, la langue active, le breakpoint et le mode Glass dans À propos et diagnostics.';

  @override
  String get flagSectionSettingsGlassGalleryTitle =>
      'Galerie des surfaces Glass';

  @override
  String get flagSectionSettingsGlassGalleryDescription =>
      'Ajoute un aperçu interactif des quatre niveaux Liquid Glass et composants atomiques dans Apparence.';

  @override
  String get flagSettingsIntegrationJellyfinTitle => 'Intégration Jellyfin';

  @override
  String get flagSettingsIntegrationJellyfinDescription =>
      'Connectez votre serveur multimédia Jellyfin auto-hébergé dans Paramètres → Intégrations.';

  @override
  String get jellyfinIntegrationTitle => 'Jellyfin';

  @override
  String get jellyfinIntegrationSubtitle =>
      'Connectez votre serveur Jellyfin en HTTPS pour les vidéothèques Films et Séries.';

  @override
  String get jellyfinStatusUnconfigured => 'Non configuré';

  @override
  String get jellyfinStatusConnecting => 'Connexion…';

  @override
  String get jellyfinStatusConnected => 'Connecté';

  @override
  String get jellyfinStatusSessionExpired => 'Session expirée';

  @override
  String get jellyfinStatusOffline => 'Hors ligne';

  @override
  String get jellyfinStatusVaultError => 'Erreur du trousseau';

  @override
  String get jellyfinServerUrlLabel => 'URL du serveur';

  @override
  String get jellyfinServerUrlHint =>
      'jellyfin.exemple.com ou https://media.exemple.com:8920/jellyfin';

  @override
  String get jellyfinServerUrlHelper =>
      'HTTPS est obligatoire. Si vous omettez https://, Openfin l\'ajoute automatiquement.';

  @override
  String get jellyfinUsernameLabel => 'Nom d\'utilisateur';

  @override
  String get jellyfinUsernameHint =>
      'Saisissez votre nom d\'utilisateur Jellyfin';

  @override
  String get jellyfinPasswordLabel => 'Mot de passe';

  @override
  String get jellyfinPasswordHint => 'Saisissez votre mot de passe';

  @override
  String get jellyfinPasswordHelper =>
      'Utilisé uniquement pour la connexion et jamais stocké sur votre appareil.';

  @override
  String get jellyfinShowPasswordTooltip => 'Afficher le mot de passe';

  @override
  String get jellyfinHidePasswordTooltip => 'Masquer le mot de passe';

  @override
  String get jellyfinValidationUsernameRequired =>
      'Saisissez votre nom d\'utilisateur Jellyfin.';

  @override
  String get jellyfinValidationPasswordRequired =>
      'Saisissez votre mot de passe.';

  @override
  String get jellyfinConnectButton => 'Se connecter';

  @override
  String get jellyfinReconnectButton => 'Se reconnecter';

  @override
  String get jellyfinConnectingButton => 'Connexion…';

  @override
  String get jellyfinTestConnectionButton => 'Tester la connexion';

  @override
  String get jellyfinRetryConnectionButton => 'Réessayer';

  @override
  String get jellyfinDisconnectButton => 'Déconnecter';

  @override
  String get jellyfinSummaryServerNameLabel => 'Nom du serveur';

  @override
  String get jellyfinSummaryServerUrlLabel => 'URL du serveur';

  @override
  String get jellyfinSummaryUserLabel => 'Compte';

  @override
  String get jellyfinSummaryVersionLabel => 'Version';

  @override
  String get jellyfinSessionExpiredBannerTitle => 'Session expirée';

  @override
  String get jellyfinSessionExpiredBannerMessage =>
      'Votre session Jellyfin a expiré. Saisissez à nouveau votre mot de passe pour vous reconnecter.';

  @override
  String get jellyfinVaultErrorBannerTitle => 'Trousseau chiffré indisponible';

  @override
  String get jellyfinVaultErrorRetryButton => 'Réessayer le trousseau';

  @override
  String get jellyfinDisconnectDialogTitle => 'Déconnecter Jellyfin ?';

  @override
  String get jellyfinDisconnectDialogMessage =>
      'Cela ferme votre session Jellyfin et supprime les identifiants Jellyfin de cet appareil. Vos identifiants Seerr et vos préférences restent intacts.';

  @override
  String get jellyfinDisconnectDialogConfirm => 'Déconnecter';

  @override
  String get jellyfinDisconnectDialogCancel => 'Annuler';

  @override
  String get flagSettingsIntegrationSeerrTitle => 'Intégration Seerr';

  @override
  String get flagSettingsIntegrationSeerrDescription =>
      'Connectez votre serveur Seerr, Jellyseerr ou Overseerr dans Paramètres → Intégrations.';

  @override
  String get seerrIntegrationTitle => 'Seerr';

  @override
  String get seerrIntegrationSubtitle =>
      'Connectez Seerr, Jellyseerr ou Overseerr en HTTPS pour la découverte et les demandes.';

  @override
  String get seerrStatusUnconfigured => 'Non configuré';

  @override
  String get seerrStatusConnecting => 'Connexion…';

  @override
  String get seerrStatusConnected => 'Connecté';

  @override
  String get seerrStatusSessionExpired => 'Session expirée';

  @override
  String get seerrStatusOffline => 'Hors ligne';

  @override
  String get seerrStatusVaultError => 'Erreur du trousseau';

  @override
  String get seerrServerUrlLabel => 'URL du serveur';

  @override
  String get seerrServerUrlHint =>
      'seerr.exemple.com ou https://media.exemple.com/seerr';

  @override
  String get seerrServerUrlHelper =>
      'HTTPS est obligatoire. Si vous omettez https://, Openfin l\'ajoute automatiquement.';

  @override
  String get seerrAuthModeLabel => 'Mode d\'authentification';

  @override
  String get seerrAuthModeJellyfin => 'Compte Jellyfin';

  @override
  String get seerrAuthModeLocal => 'Compte local';

  @override
  String get seerrUsernameLabel => 'Nom d\'utilisateur Jellyfin';

  @override
  String get seerrUsernameHint => 'Saisissez votre nom d\'utilisateur Jellyfin';

  @override
  String get seerrEmailLabel => 'E-mail Seerr';

  @override
  String get seerrEmailHint => 'utilisateur@exemple.com';

  @override
  String get seerrPasswordLabel => 'Mot de passe';

  @override
  String get seerrPasswordHint => 'Saisissez votre mot de passe';

  @override
  String get seerrPasswordHelper =>
      'Utilisé uniquement pour la connexion et jamais stocké sur votre appareil.';

  @override
  String get seerrShowPasswordTooltip => 'Afficher le mot de passe';

  @override
  String get seerrHidePasswordTooltip => 'Masquer le mot de passe';

  @override
  String get seerrValidationIdentifierRequired =>
      'Saisissez votre nom d\'utilisateur ou votre adresse e-mail.';

  @override
  String get seerrValidationPasswordRequired => 'Saisissez votre mot de passe.';

  @override
  String get seerrConnectButton => 'Se connecter';

  @override
  String get seerrReconnectButton => 'Se reconnecter';

  @override
  String get seerrConnectingButton => 'Connexion…';

  @override
  String get seerrTestConnectionButton => 'Tester la connexion';

  @override
  String get seerrRetryConnectionButton => 'Réessayer';

  @override
  String get seerrDisconnectButton => 'Déconnecter';

  @override
  String get seerrSummaryServerLabel => 'Serveur';

  @override
  String get seerrSummaryUserLabel => 'Compte';

  @override
  String get seerrSummaryAuthModeLabel => 'Mode de connexion';

  @override
  String get seerrSummaryVersionLabel => 'Version';

  @override
  String get seerrSessionExpiredBannerTitle => 'Session expirée';

  @override
  String get seerrSessionExpiredBannerMessage =>
      'Votre session Seerr a expiré. Saisissez à nouveau votre mot de passe pour vous reconnecter.';

  @override
  String get seerrVaultErrorBannerTitle => 'Trousseau chiffré indisponible';

  @override
  String get seerrVaultErrorRetryButton => 'Réessayer le trousseau';

  @override
  String get seerrDisconnectDialogTitle => 'Déconnecter Seerr ?';

  @override
  String get seerrDisconnectDialogMessage =>
      'Cela ferme votre session Seerr et supprime les identifiants Seerr de cet appareil. Vos identifiants Jellyfin et vos préférences restent intacts.';

  @override
  String get seerrDisconnectDialogConfirm => 'Déconnecter';

  @override
  String get seerrDisconnectDialogCancel => 'Annuler';

  @override
  String get integrationsEmptyTitle => 'Aucune intégration installée';

  @override
  String get integrationsEmptyMessage =>
      'Les connecteurs Jellyfin et Seerr apparaîtront dans cet emplacement dès que les modules seront ajoutés.';

  @override
  String get componentsEmptyTitle => 'Aucune extension UI installée';

  @override
  String get componentsEmptyMessage =>
      'Les injecteurs dynamiques de composants et extensions d\'interface apparaîtront ici une fois enregistrés.';

  @override
  String get diagnosticsEmptyTitle => 'Sections de diagnostics désactivées';

  @override
  String get diagnosticsEmptyMessage =>
      'Les sections de diagnostics sont actuellement désactivées dans Modules et drapeaux.';

  @override
  String get diagnosticsEmptyAction => 'Ouvrir Modules et drapeaux';

  @override
  String bootstrapGreetingHeadline(String applicationName) {
    return 'Bonjour, $applicationName !';
  }

  @override
  String bootstrapGreetingSubtitle(String corePackage) {
    return 'Connecté localement à $corePackage. Moteur modulaire Liquid Glass actif.';
  }

  @override
  String bootstrapGreetingLocaleBadge(String localeCode) {
    return 'Langue : $localeCode';
  }

  @override
  String get bootstrapGreetingFallbackNotice =>
      'La langue de votre appareil n\'est pas encore prise en charge. Affichage en anglais par défaut.';

  @override
  String get bootstrapGreetingFallbackTitle => 'Langue de secours active';

  @override
  String get bootstrapGreetingLoadingLabel =>
      'Chargement des diagnostics Openfin';

  @override
  String get diagnosticsRuntimeSectionTitle => 'Mise en page et état Glass';

  @override
  String diagnosticsBreakpointLabel(String breakpointName) {
    return 'Breakpoint : $breakpointName';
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
      'Mode : Transparence réduite (Utilisateur)';

  @override
  String get diagnosticsTransparencyReducedOs =>
      'Mode : Transparence réduite (Système)';

  @override
  String get glassGallerySectionTitle => 'Niveaux Liquid Glass et composants';

  @override
  String get glassGallerySectionSubtitle =>
      'Aperçu des quatre niveaux de surface et composants atomiques. Les cartes imbriquées désactivent le flou pour respecter la limite <= 2.';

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
      'Flou 0 • Cartes défilantes et éléments en ligne';

  @override
  String get glassTierRegularTitle => 'Niveau Régulier';

  @override
  String get glassTierRegularDescription =>
      'Flou 16 • Panneaux Master et Detail flottants';

  @override
  String get glassTierElevatedTitle => 'Niveau Élevé';

  @override
  String get glassTierElevatedDescription =>
      'Flou 22 • Modales, feuilles et superpositions HUD';

  @override
  String get glassTierDockTitle => 'Niveau Dock';

  @override
  String get glassTierDockDescription =>
      'Flou 26 • Pilule de navigation flottante';

  @override
  String get glassGallerySamplePrimaryButton => 'Action principale';

  @override
  String get glassGallerySampleSecondaryButton => 'Glass secondaire';

  @override
  String get glassGallerySampleChipLabel => 'Puce sélectionnée';

  @override
  String glassGallerySampleProgressLabel(int percent) {
    return '$percent % regardé';
  }

  @override
  String get moduleErrorFallbackTitle => 'Section indisponible';

  @override
  String get moduleErrorFallbackMessage =>
      'Cette section a rencontré une erreur inattendue et a été isolée en toute sécurité.';

  @override
  String get moduleErrorRetryButton => 'Réessayer';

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
  String get errorCoreModuleCannotBeDisabled =>
      'Paramètres est un module noyau et ne peut pas être désactivé.';

  @override
  String get errorFeatureFlagNotFound =>
      'Le drapeau de fonctionnalité demandé est introuvable.';

  @override
  String get errorPreferencesStorageCorrupted =>
      'Certaines préférences locales enregistrées étaient corrompues et ont été restaurées par défaut.';

  @override
  String get errorPreferencesStorageWriteFailed =>
      'Impossible d\'enregistrer votre préférence localement. Le réglage précédent reste actif.';

  @override
  String get errorInvalidServerUrl =>
      'Saisissez une URL de serveur HTTPS valide (https://...). Les connexions HTTP non chiffrées ne sont pas autorisées.';

  @override
  String get errorInvalidServerCredentials =>
      'Les identifiants du serveur sont incomplets. Vérifiez les champs de compte et de jeton requis.';

  @override
  String get errorSecureCredentialsCorrupted =>
      'Les identifiants de session enregistrés étaient corrompus. Veuillez vous reconnecter.';

  @override
  String get errorSecureStorageReadFailed =>
      'Impossible de lire les identifiants chiffrés du trousseau système. Déverrouillez le stockage de l\'appareil et réessayez.';

  @override
  String get errorSecureStorageWriteFailed =>
      'Impossible d\'enregistrer les identifiants chiffrés dans le trousseau système. Aucun secret n\'a été écrit en clair.';

  @override
  String get errorInsecureHttpUrlRejected =>
      'Les URL http:// non chiffrées sont bloquées pour votre sécurité. Utilisez https:// (ou omettez le protocole pour utiliser HTTPS).';

  @override
  String get errorSeerrServerNotInitialized =>
      'Ce serveur Seerr n\'a pas encore terminé sa configuration initiale. Terminez l\'installation côté serveur.';

  @override
  String get errorSeerrLocalLoginDisabled =>
      'La connexion par compte local est désactivée sur ce serveur Seerr. Utilisez la connexion via compte Jellyfin.';

  @override
  String get errorSeerrJellyfinLoginUnavailable =>
      'La connexion par compte Jellyfin n\'est pas configurée sur ce serveur Seerr. Essayez la connexion par compte local.';

  @override
  String get errorSeerrInvalidCredentials =>
      'Identifiant, e-mail ou mot de passe incorrect. Vérifiez vos identifiants et réessayez.';

  @override
  String get errorSeerrMissingSessionCookie =>
      'Seerr a accepté la connexion sans renvoyer de cookie de session. Vérifiez les en-têtes de votre proxy inverse.';

  @override
  String get errorSeerrSessionExpired =>
      'Votre session Seerr a expiré. Reconnectez-vous pour restaurer l\'accès.';

  @override
  String get errorSeerrInsufficientPermissions =>
      'Votre compte Seerr ne dispose pas des permissions nécessaires pour cette action.';

  @override
  String get errorSeerrServerUnreachable =>
      'Impossible de joindre le serveur Seerr. Vérifiez votre connexion réseau et l\'adresse du serveur.';

  @override
  String get errorSeerrServerTimeout =>
      'Le serveur Seerr met trop de temps à répondre. Réessayez dans un instant.';

  @override
  String get errorSeerrTlsCertificateError =>
      'La connexion sécurisée TLS a échoué. Vérifiez que votre serveur Seerr dispose d\'un certificat HTTPS valide.';

  @override
  String get errorSeerrUnexpectedResponse =>
      'Le serveur Seerr a renvoyé une réponse inattendue. Vérifiez l\'URL et la version du serveur.';

  @override
  String get errorSeerrConnectorNotConfigured =>
      'Le connecteur Seerr n\'est pas initialisé dans cette version de l\'application.';

  @override
  String get errorJellyfinServerNotInitialized =>
      'Ce serveur Jellyfin n\'a pas encore terminé sa configuration initiale. Terminez l\'installation côté serveur.';

  @override
  String get errorJellyfinInvalidCredentials =>
      'Nom d\'utilisateur ou mot de passe incorrect. Vérifiez vos identifiants Jellyfin et réessayez.';

  @override
  String get errorJellyfinMissingAccessToken =>
      'Jellyfin a accepté la connexion sans renvoyer de jeton d\'accès. Vérifiez la configuration de votre serveur et de votre proxy inverse.';

  @override
  String get errorJellyfinSessionExpired =>
      'Votre session Jellyfin a expiré. Reconnectez-vous pour restaurer l\'accès.';

  @override
  String get errorJellyfinInsufficientPermissions =>
      'Votre compte Jellyfin est désactivé ou ne dispose pas des permissions nécessaires pour cette action.';

  @override
  String get errorJellyfinServerUnreachable =>
      'Impossible de joindre le serveur Jellyfin. Vérifiez votre connexion réseau et l\'adresse du serveur.';

  @override
  String get errorJellyfinServerTimeout =>
      'Le serveur Jellyfin met trop de temps à répondre. Réessayez dans un instant.';

  @override
  String get errorJellyfinTlsCertificateError =>
      'La connexion sécurisée TLS a échoué. Vérifiez que votre serveur Jellyfin dispose d\'un certificat HTTPS valide.';

  @override
  String get errorJellyfinUnexpectedResponse =>
      'Le serveur Jellyfin a renvoyé une réponse inattendue. Vérifiez l\'URL et la version du serveur.';

  @override
  String get errorJellyfinConnectorNotConfigured =>
      'Le connecteur Jellyfin n\'est pas initialisé dans cette version de l\'application.';

  @override
  String get flagSettingsSectionComponentVariantsTitle =>
      'Personnalisation des composants UI';

  @override
  String get flagSettingsSectionComponentVariantsDescription =>
      'Active le changement en direct des variantes visuelles et l\'aperçu interactif dans Paramètres → Composants UI.';

  @override
  String get flagComponentCarouselSpotlightBackdropTitle =>
      'Carrousel Vedette (16:9)';

  @override
  String get flagComponentCarouselSpotlightBackdropDescription =>
      'Débloque la variante cinématique large 16:9 pour les carrousels multimédias.';

  @override
  String get componentSlotMediaCarouselTitle => 'Carrousel multimédia';

  @override
  String get componentSlotMediaCarouselDescription =>
      'Choisissez l\'affichage des rangées horizontales dans vos bibliothèques, découvertes et écrans d\'accueil.';

  @override
  String get componentVariantCarouselClassicPosterTitle =>
      'Rail d\'affiches classique';

  @override
  String get componentVariantCarouselClassicPosterDescription =>
      'Rangée horizontale dense d\'affiches verticales 2:3 avec bordures spéculaires fines et métadonnées compactes.';

  @override
  String get componentVariantCarouselClassicPosterRatioBadge => 'Affiche 2:3';

  @override
  String get componentVariantCarouselSpotlightBackdropTitle =>
      'Carrousel Vedette';

  @override
  String get componentVariantCarouselSpotlightBackdropDescription =>
      'Cartes cinématiques larges 16:9 avec voile de lisibilité calibré, titres mis en avant et mise au point progressive.';

  @override
  String get componentVariantCarouselSpotlightBackdropRatioBadge => 'Fond 16:9';

  @override
  String get componentVariantsSectionTitle => 'Composants UI';

  @override
  String get componentVariantsSectionSubtitle =>
      'Changez les mises en page visuelles en direct dans tout Openfin sans recharger les données ni perdre l\'état.';

  @override
  String get componentVariantActiveBadge => 'Actif';

  @override
  String get componentVariantDefaultBadge => 'Par défaut';

  @override
  String get componentVariantResetToDefaultButton => 'Rétablir par défaut';

  @override
  String get componentVariantErrorResetToDefaultButton =>
      'Rétablir la variante par défaut';

  @override
  String get componentsEmptyAction => 'Ouvrir Modules et drapeaux';

  @override
  String get componentPreviewTitle => 'Aperçu interactif en direct';

  @override
  String get componentPreviewSubtitle =>
      'Changez de variante ou d\'état pour vérifier la mise en page, les squelettes, l\'état vide et les interactions en direct.';

  @override
  String get componentPreviewModePopulated => 'Rempli';

  @override
  String get componentPreviewModeLoading => 'Chargement';

  @override
  String get componentPreviewModeEmpty => 'Vide';

  @override
  String get componentPreviewCarouselTitle => 'Bibliothèque à la une';

  @override
  String get componentPreviewCarouselSubtitle =>
      'Éléments d\'aperçu déterministes hors ligne';

  @override
  String get componentPreviewEmptyTitle => 'Aucun média pour le moment';

  @override
  String get componentPreviewEmptyMessage =>
      'Connectez un serveur Jellyfin ou Seerr ou ajoutez des éléments à cette collection pour remplir le carrousel.';

  @override
  String get componentPreviewSeeAllLabel => 'Tout voir';

  @override
  String get componentPreviewSeeAllTappedMessage =>
      'Action « Tout voir » déclenchée depuis la variante active du carrousel multimédia.';

  @override
  String componentPreviewItemTappedMessage(String itemTitle) {
    return '« $itemTitle » sélectionné via le contrat partagé du carrousel multimédia.';
  }

  @override
  String get componentPreviewSampleOneTitle => 'Horizon Solaris';

  @override
  String get componentPreviewSampleOneSubtitle => '2024 • Science-fiction';

  @override
  String get componentPreviewSampleOneBadge => 'Disponible';

  @override
  String get componentPreviewSampleTwoTitle => 'Port de Minuit';

  @override
  String get componentPreviewSampleTwoSubtitle => '2023 • Thriller';

  @override
  String get componentPreviewSampleTwoBadge => 'En cours';

  @override
  String get componentPreviewSampleThreeTitle => 'Observatoire de Verre';

  @override
  String get componentPreviewSampleThreeSubtitle => '2025 • Documentaire';

  @override
  String get componentPreviewSampleThreeBadge => 'Demandé';

  @override
  String get componentPreviewSampleFourTitle => 'Orbite de Velours';

  @override
  String get componentPreviewSampleFourSubtitle => '2022 • Drame';

  @override
  String get componentPreviewSampleFourBadge => '4K HDR';

  @override
  String get errorInvalidComponentSlotId =>
      'L\'identifiant d\'emplacement du composant UI sélectionné est invalide.';

  @override
  String get errorInvalidComponentVariantId =>
      'L\'identifiant de variante du composant UI sélectionné est invalide.';

  @override
  String get errorUnexpected =>
      'Une erreur inattendue s\'est produite. Les paramètres sûrs restent actifs.';

  @override
  String get flagSectionCatalogueFiltersTitle => 'Filtres du catalogue';

  @override
  String get flagSectionCatalogueFiltersDescription =>
      'Affiche le bouton Filtres et la fenêtre de tri/filtrage dans les onglets Films et Séries du Catalogue.';

  @override
  String get flagSectionCatalogueTrendingTitle =>
      'Catalogue Pour vous — Tendances';

  @override
  String get flagSectionCatalogueTrendingDescription =>
      'Affiche les tendances Seerr dans l\'espace Pour vous du Catalogue.';

  @override
  String get flagSectionLibraryFiltersTitle =>
      'Tri et filtres de la bibliothèque';

  @override
  String get flagSectionLibraryFiltersDescription =>
      'Affiche le bouton Filtres et la fenêtre unifiée de tri et filtrage dans la bibliothèque Jellyfin.';

  @override
  String get flagSectionDetailJellyfinCrossLinkTitle =>
      'Détail — Disponibilité et lien Jellyfin';

  @override
  String get flagSectionDetailJellyfinCrossLinkDescription =>
      'Associe les titres du Catalogue Seerr à votre bibliothèque Jellyfin pour afficher un badge de disponibilité et le bouton Ouvrir sur Jellyfin.';

  @override
  String get componentSlotMediaDetailTitle => 'Détail média';

  @override
  String get componentSlotMediaDetailDescription =>
      'Choisissez la mise en page des fiches Films et Séries dans la Bibliothèque et le Catalogue.';

  @override
  String get componentVariantDetailStandardPosterTitle =>
      'Fiche affiche standard';

  @override
  String get componentVariantDetailStandardPosterDescription =>
      'En-tête horizontal avec affiche 2:3, pastilles de métadonnées configurables, actions contextuelles et navigation par saisons et épisodes.';

  @override
  String get componentVariantDetailStandardPosterRatioBadge => '2:3 Standard';

  @override
  String get settingsComponentsTabGeneral => 'Général';

  @override
  String get settingsComponentsTabCatalogue => 'Catalogue';

  @override
  String get settingsComponentsTabLibrary => 'Bibliothèque';

  @override
  String get settingsComponentsTabMediaDetail => 'Fiche média';

  @override
  String get settingsAppearanceTabTheme => 'Thème';

  @override
  String get settingsAppearanceTabLanguage => 'Langue';

  @override
  String get settingsAppearanceTabAccessibility => 'Accessibilité';

  @override
  String get settingsModulesTabModules => 'Modules';

  @override
  String get settingsModulesTabSections => 'Sections';

  @override
  String get componentsCatalogueEmptyTitle =>
      'Aucun composant Catalogue pour le moment';

  @override
  String get componentsCatalogueEmptyMessage =>
      'Les variantes d\'affichage et options dédiées au Catalogue apparaîtront ici dès qu\'elles seront enregistrées.';

  @override
  String get componentsLibraryEmptyTitle =>
      'Aucun composant Bibliothèque pour le moment';

  @override
  String get componentsLibraryEmptyMessage =>
      'Les options de grille, d\'affiches et de collections dédiées à la Bibliothèque apparaîtront ici dès qu\'elles seront enregistrées.';

  @override
  String get mediaDetailPillsSectionTitle => 'Pastilles de métadonnées';

  @override
  String get mediaDetailPillsSectionSubtitle =>
      'Choisissez les pastilles de métadonnées et techniques affichées sur les fiches Films et Séries.';

  @override
  String get mediaDetailPillReleaseYearTitle => 'Année de sortie';

  @override
  String get mediaDetailPillReleaseYearSubtitle =>
      'Affiche l\'année de sortie des films ou la période de diffusion des séries.';

  @override
  String get mediaDetailPillRuntimeOrSeasonsTitle => 'Durée / Saisons';

  @override
  String get mediaDetailPillRuntimeOrSeasonsSubtitle =>
      'Affiche la durée des films ou le nombre de saisons et la durée moyenne des épisodes.';

  @override
  String get mediaDetailPillRatingTitle => 'Note';

  @override
  String get mediaDetailPillRatingSubtitle =>
      'Affiche la note communautaire ou TMDB.';

  @override
  String get mediaDetailPillContentRatingTitle => 'Classification';

  @override
  String get mediaDetailPillContentRatingSubtitle =>
      'Affiche le badge de classification d\'âge tel que PG-13 ou TV-MA.';

  @override
  String get mediaDetailPillStatusTitle => 'Statut';

  @override
  String get mediaDetailPillStatusSubtitle =>
      'Affiche le statut de diffusion, l\'état de visionnage ou la disponibilité Seerr.';

  @override
  String get mediaDetailPillGenresTitle => 'Genres';

  @override
  String get mediaDetailPillGenresSubtitle =>
      'Affiche la rangée de pastilles de genres sous l\'en-tête.';

  @override
  String get mediaDetailPillVideoQualityTitle => 'Qualité vidéo';

  @override
  String get mediaDetailPillVideoQualitySubtitle =>
      'Affiche la résolution, le HDR/Dolby Vision et le codec vidéo.';

  @override
  String get mediaDetailPillAudioQualityTitle => 'Qualité audio';

  @override
  String get mediaDetailPillAudioQualitySubtitle =>
      'Affiche le format audio et la disposition des canaux.';

  @override
  String get mediaDetailPillAudioLanguagesTitle => 'Langues audio';

  @override
  String get mediaDetailPillAudioLanguagesSubtitle =>
      'Affiche les langues des pistes audio indépendamment des sous-titres.';

  @override
  String get mediaDetailPillSubtitleLanguagesTitle => 'Langues des sous-titres';

  @override
  String get mediaDetailPillSubtitleLanguagesSubtitle =>
      'Affiche les langues de sous-titres indépendamment des pistes audio.';

  @override
  String get componentsGeneralResetButton =>
      'Réinitialiser les composants généraux';

  @override
  String get componentsGeneralResetDialogTitle =>
      'Réinitialiser les composants généraux ?';

  @override
  String get componentsGeneralResetDialogMessage =>
      'Cela rétablit la variante du Carrousel multimédia par défaut. Les pastilles Fiche média, le Thème, les Modules et les Intégrations restent intacts.';

  @override
  String get componentsMediaDetailResetButton => 'Réinitialiser la Fiche média';

  @override
  String get componentsMediaDetailResetDialogTitle =>
      'Réinitialiser la Fiche média ?';

  @override
  String get componentsMediaDetailResetDialogMessage =>
      'Cela réactive toutes les pastilles de métadonnées, les sections crédits et distribution, l\'aperçu bande-annonce en arrière-plan, et rétablit la variante de mise en page de la Fiche média par défaut. Les composants généraux, le Thème, les Modules et les Intégrations restent intacts.';

  @override
  String get componentsResetDialogConfirm => 'Réinitialiser';

  @override
  String get componentsResetDialogCancel => 'Annuler';

  @override
  String get flagCapabilityPlayerEnabledTitle => 'Lecteur vidéo intégré';

  @override
  String get flagCapabilityPlayerEnabledDescription =>
      'Active le lecteur vidéo plein écran Jellyfin ainsi que les actions Lire, Reprendre et Recommencer dans la Bibliothèque et la Fiche média.';

  @override
  String get flagPlayerFeatureSkipSegmentsTitle =>
      'Passer l\'intro, le générique et le récapitulatif';

  @override
  String get flagPlayerFeatureSkipSegmentsDescription =>
      'Interroge Jellyfin MediaSegments et affiche des pastilles flottantes Verre Liquide pour passer les intros, génériques et récapitulatifs.';

  @override
  String get flagPlayerFeatureAutoplayNextEpisodeTitle =>
      'Lecture automatique de l\'épisode suivant';

  @override
  String get flagPlayerFeatureAutoplayNextEpisodeDescription =>
      'Affiche la carte Épisode suivant pendant le générique et enchaîne automatiquement vers l\'épisode éligible suivant.';

  @override
  String get settingsComponentsTabPlayer => 'Lecteur';

  @override
  String get componentSlotVideoPlayerHudTitle => 'Interface du lecteur vidéo';

  @override
  String get componentSlotVideoPlayerHudDescription =>
      'Choisissez le style de superposition plein écran affiché pendant la lecture vidéo Jellyfin.';

  @override
  String get componentVariantPlayerHudLiquidGlassTitle =>
      'Interface Verre Liquide';

  @override
  String get componentVariantPlayerHudLiquidGlassDescription =>
      'Boutons ronds translucides, menus ancrés en bas à droite, jauges gestuelles verticales et masquage automatique sans flou.';

  @override
  String get componentVariantPlayerHudLiquidGlassRatioBadge => 'HUD';

  @override
  String get settingsPlayerSubtitleSectionTitle => 'Apparence des sous-titres';

  @override
  String get settingsPlayerSubtitleSectionSubtitle =>
      'Personnalisez le style des sous-titres texte avec un aperçu cinéma en direct.';

  @override
  String get settingsPlayerSubtitleBackgroundTitle =>
      'Arrière-plan des sous-titres';

  @override
  String get settingsPlayerSubtitleBackgroundSubtitle =>
      'Affiche un fond sombre translucide derrière les lignes de sous-titres pour améliorer le contraste.';

  @override
  String get settingsPlayerSubtitleOpacityTitle => 'Opacité de l\'arrière-plan';

  @override
  String get settingsPlayerSubtitleFontSizeTitle => 'Taille de la police';

  @override
  String get settingsPlayerSubtitleLivePreviewTitle => 'Aperçu en direct';

  @override
  String get settingsPlayerSubtitleLivePreviewSample =>
      'La vérité se cache sous le verre.';

  @override
  String get settingsPlayerSubtitleFormatNote =>
      'S\'applique aux sous-titres texte (SRT, VTT). Les sous-titres stylisés (ASS/SSA) et bitmap (PGS/VOBSUB) conservent leur rendu natif.';

  @override
  String get componentsPlayerResetButton =>
      'Réinitialiser les paramètres du Lecteur';

  @override
  String get componentsPlayerResetDialogTitle =>
      'Réinitialiser les paramètres du Lecteur ?';

  @override
  String get componentsPlayerResetDialogMessage =>
      'Cela rétablit l\'apparence des sous-titres et la variante d\'interface du lecteur vidéo par défaut. Les autres onglets, le Thème, les Modules et les Intégrations restent intacts.';

  @override
  String get flagSectionCatalogueRecommendationsTitle =>
      'Catalogue Pour vous — Recommandations';

  @override
  String get flagSectionCatalogueRecommendationsDescription =>
      'Affiche un carrousel de recommandations contextualisé à partir de votre historique Jellyfin ou de vos demandes Seerr.';

  @override
  String get flagSectionCatalogueWatchlistTitle =>
      'Catalogue Pour vous — Ma liste d\'envies';

  @override
  String get flagSectionCatalogueWatchlistDescription =>
      'Affiche votre liste d\'envies Seerr dans l\'espace Pour vous du Catalogue.';

  @override
  String get flagSectionCatalogueRecentRequestsTitle =>
      'Catalogue Pour vous — Mes demandes récentes';

  @override
  String get flagSectionCatalogueRecentRequestsDescription =>
      'Affiche vos demandes Seerr personnelles avec leur statut en direct dans l\'espace Pour vous.';

  @override
  String get flagSectionCataloguePopularMoviesTitle =>
      'Catalogue Pour vous — Films populaires';

  @override
  String get flagSectionCataloguePopularMoviesDescription =>
      'Affiche le carrousel des films populaires avec un raccourci Voir tout dans l\'espace Pour vous.';

  @override
  String get flagSectionCataloguePopularSeriesTitle =>
      'Catalogue Pour vous — Séries populaires';

  @override
  String get flagSectionCataloguePopularSeriesDescription =>
      'Affiche le carrousel des séries populaires avec un raccourci Voir tout dans l\'espace Pour vous.';

  @override
  String get flagSectionCatalogueUpcomingMoviesTitle =>
      'Catalogue Pour vous — Films à venir';

  @override
  String get flagSectionCatalogueUpcomingMoviesDescription =>
      'Affiche le carrousel des films à venir dans l\'espace Pour vous du Catalogue.';

  @override
  String get flagSectionCatalogueUpcomingSeriesTitle =>
      'Catalogue Pour vous — Séries à venir';

  @override
  String get flagSectionCatalogueUpcomingSeriesDescription =>
      'Affiche le carrousel des séries à venir dans l\'espace Pour vous du Catalogue.';

  @override
  String get flagPlayerFeatureCastTitle =>
      'Diffusion vidéo (Chromecast et AirPlay)';

  @override
  String get flagPlayerFeatureCastDescription =>
      'Active le bouton Cast en haut à droite du lecteur vidéo pour diffuser vos films et épisodes Jellyfin vers les récepteurs Chromecast et AirPlay.';

  @override
  String get flagCapabilityDetailTrailersTitle =>
      'Bandes-annonces dans les fiches médias';

  @override
  String get flagCapabilityDetailTrailersDescription =>
      'Active la découverte de bandes-annonces, les aperçus vidéo ambiants en en-tête et le bouton Voir la bande-annonce dans les fiches Films et Séries.';

  @override
  String get flagDetailBackgroundTrailerAutoplayTitle =>
      'Aperçu bande-annonce en arrière-plan';

  @override
  String get flagDetailBackgroundTrailerAutoplayDescription =>
      'Enchaîne automatiquement en fondu l\'arrière-plan de la fiche vers un aperçu vidéo muet en boucle après un court délai.';

  @override
  String get settingsMediaDetailTrailersSectionTitle =>
      'Bandes-annonces et aperçu ambiant';

  @override
  String get settingsMediaDetailTrailersSectionSubtitle =>
      'Contrôlez la lecture muette en boucle des bandes-annonces dans l\'en-tête des fiches Films et Séries.';

  @override
  String get settingsMediaDetailTrailersCapabilityDisabledHint =>
      'Activez « Bandes-annonces dans les fiches médias » dans Modules et fonctionnalités pour utiliser l\'aperçu en arrière-plan.';

  @override
  String get flagCapabilityVpnWireguardTitle => 'Transport VPN WireGuard isolé';

  @override
  String get flagCapabilityVpnWireguardDescription =>
      'Active le client WireGuard isolé en espace utilisateur, le routage VPN à sécurité fermée et les doubles URL Web/VPN.';

  @override
  String get flagSectionSettingsNetworkTransportTitle => 'Réseau & VPN';

  @override
  String get flagSectionSettingsNetworkTransportDescription =>
      'Affiche l\'onglet Réseau & VPN dans Paramètres → Intégrations.';

  @override
  String get networkTransportIntegrationTitle => 'Réseau & VPN';

  @override
  String get networkTransportIntegrationSubtitle =>
      'Acheminez Jellyfin et Seerr directement en HTTPS ou exclusivement via un tunnel WireGuard isolé intégré.';

  @override
  String get networkTransportModeLabel => 'Mode de transport actif';

  @override
  String get networkTransportModeWeb => 'Web (HTTPS direct)';

  @override
  String get networkTransportModeVpn => 'VPN (WireGuard)';

  @override
  String get networkTransportWebModeCardTitle => 'Mode Web HTTPS direct actif';

  @override
  String get networkTransportWebModeCardDescription =>
      'Openfin se connecte directement à vos serveurs Jellyfin et Seerr en HTTPS sans passer par un tunnel VPN.';

  @override
  String get integrationTransportBannerWebActive =>
      'Le transport HTTPS direct est actif. Les requêtes utilisent l\'URL du mode Web.';

  @override
  String integrationTransportBannerVpnConnected(String profileName) {
    return 'Tunnel WireGuard isolé connecté ($profileName). Tout le trafic serveur transite chiffré par le tunnel.';
  }

  @override
  String get integrationTransportBannerVpnConnecting =>
      'Vérification de la poignée de main WireGuard… Le trafic direct est bloqué jusqu\'à la connexion.';

  @override
  String get integrationTransportBannerVpnReconnecting =>
      'Reconnexion du tunnel WireGuard… Les requêtes sortantes restent suspendues en sécurité.';

  @override
  String get integrationTransportBannerVpnHandshakeFailed =>
      'Délai de poignée de main WireGuard dépassé. Tout le trafic est bloqué pour éviter toute fuite IP.';

  @override
  String get integrationTransportBannerVpnDisconnected =>
      'Le mode VPN est actif alors que le tunnel est déconnecté. Connectez WireGuard ou passez en mode Web.';

  @override
  String get integrationTransportBannerVpnSetupRequired =>
      'Le mode VPN est actif sans profil WireGuard. Configurez un tunnel avant de connecter vos serveurs.';

  @override
  String get integrationTransportBannerManageAction => 'Gérer Réseau & VPN';

  @override
  String get wireguardSetupTitle => 'Configurer le tunnel WireGuard';

  @override
  String get wireguardSetupSubtitle =>
      'Vos clés sont chiffrées exclusivement dans le trousseau de l\'appareil sans modifier le routage global du système.';

  @override
  String get wireguardSetupImportFileTitle => 'Importer un fichier .conf';

  @override
  String get wireguardSetupImportFileSubtitle =>
      'Chargez un fichier de configuration WireGuard standard directement en mémoire.';

  @override
  String get wireguardSetupPasteTitle => 'Coller une configuration .conf';

  @override
  String get wireguardSetupPasteSubtitle =>
      'Collez une configuration texte wg-quick depuis le presse-papiers.';

  @override
  String get wireguardSetupScanQrTitle => 'Scanner un code QR';

  @override
  String get wireguardSetupScanQrSubtitle =>
      'Scannez un code QR client WireGuard avec la caméra de l\'appareil.';

  @override
  String get wireguardSetupScanQrUnavailableSubtitle =>
      'Le scan QR par caméra n\'est pas disponible sur cet appareil. Importez ou collez une configuration .conf.';

  @override
  String get wireguardSetupManualTitle => 'Saisir manuellement';

  @override
  String get wireguardSetupManualSubtitle =>
      'Configurez les paramètres [Interface] et [Peer] champ par champ.';

  @override
  String get wireguardPasteDialogTitle => 'Coller une configuration WireGuard';

  @override
  String get wireguardPasteDialogCloseTooltip => 'Fermer la fenêtre';

  @override
  String get wireguardPasteDialogHint =>
      '[Interface]\nPrivateKey = ...\nAddress = 10.8.0.2/32\n\n[Peer]\nPublicKey = ...\nEndpoint = vpn.exemple.com:51820\nAllowedIPs = 10.8.0.0/24';

  @override
  String get wireguardPasteDialogHelper =>
      'Les commentaires et scripts wg-quick (PostUp/PostDown) sont ignorés. La mémoire temporaire est effacée à la fermeture.';

  @override
  String get wireguardPasteFromClipboardAction => 'Coller du presse-papiers';

  @override
  String get wireguardPasteImportAction => 'Enregistrer et connecter';

  @override
  String get wireguardPasteCancelAction => 'Annuler';

  @override
  String get wireguardFormCreateTitle => 'Nouveau profil WireGuard';

  @override
  String get wireguardFormEditTitle => 'Modifier le profil WireGuard';

  @override
  String get wireguardProfileNameLabel => 'Nom du profil';

  @override
  String get wireguardProfileNameHint => 'VPN Média Maison';

  @override
  String get wireguardInterfaceSectionTitle => 'Interface client';

  @override
  String get wireguardPrivateKeyLabel => 'Clé privée du client';

  @override
  String get wireguardPrivateKeyHint =>
      'Clé Curve25519 base64 de 44 caractères';

  @override
  String get wireguardPrivateKeyEditPlaceholder =>
      'Enregistrée dans le coffre sécurisé — laisser vide pour conserver';

  @override
  String get wireguardShowSecretTooltip => 'Afficher la clé';

  @override
  String get wireguardHideSecretTooltip => 'Masquer la clé';

  @override
  String get wireguardAddressLabel => 'Adresse du tunnel (CIDR)';

  @override
  String get wireguardAddressHint => '10.8.0.2/32, fd42:42:42::2/64';

  @override
  String get wireguardDnsLabel => 'Serveurs DNS du tunnel (Facultatif)';

  @override
  String get wireguardDnsHint => '10.8.0.1';

  @override
  String get wireguardMtuLabel => 'MTU (1280–1500)';

  @override
  String get wireguardMtuHint => '1280';

  @override
  String get wireguardPeerSectionTitle => 'Pair serveur';

  @override
  String get wireguardPublicKeyLabel => 'Clé publique du serveur';

  @override
  String get wireguardPublicKeyHint => 'Clé Curve25519 base64 de 44 caractères';

  @override
  String get wireguardPresharedKeyLabel => 'Clé pré-partagée (Facultatif)';

  @override
  String get wireguardPresharedKeyHint =>
      'Clé symétrique base64 facultative de 44 caractères';

  @override
  String get wireguardPresharedKeyEditPlaceholder =>
      'Enregistrée dans le coffre sécurisé — laisser vide pour conserver';

  @override
  String get wireguardEndpointLabel => 'Point de terminaison (hôte:port)';

  @override
  String get wireguardEndpointHint => 'vpn.exemple.com:51820';

  @override
  String get wireguardAllowedIpsLabel => 'IP autorisées (CIDR)';

  @override
  String get wireguardAllowedIpsHint => '10.8.0.0/24, 192.168.1.0/24';

  @override
  String get wireguardKeepaliveLabel =>
      'Maintien de connexion (Secondes, Facultatif)';

  @override
  String get wireguardKeepaliveHint => '25';

  @override
  String get wireguardSaveAndConnectAction => 'Enregistrer et connecter';

  @override
  String get wireguardConnectingVerifyingHandshakeLabel =>
      'Vérification de la poignée de main…';

  @override
  String get wireguardCancelEditAction => 'Annuler';

  @override
  String get wireguardStatusWebDirect => 'Web • HTTPS direct';

  @override
  String get wireguardStatusConnected => 'VPN • Connecté';

  @override
  String get wireguardStatusConnecting => 'VPN • Connexion…';

  @override
  String get wireguardStatusReconnecting => 'VPN • Reconnexion…';

  @override
  String get wireguardStatusHandshakeFailed => 'VPN • Échec de poignée de main';

  @override
  String get wireguardStatusDisconnected => 'VPN • Déconnecté';

  @override
  String get wireguardStatusSetupRequired => 'VPN • Configuration requise';

  @override
  String get wireguardStatusVaultError => 'VPN • Erreur du trousseau';

  @override
  String get wireguardSummaryProfileNameLabel => 'Profil';

  @override
  String get wireguardSummaryPeerEndpointLabel => 'Serveur pair';

  @override
  String get wireguardSummaryTunnelIpLabel => 'IP client du tunnel';

  @override
  String get wireguardSummaryLastHandshakeLabel => 'Dernière poignée de main';

  @override
  String wireguardSummaryHandshakeVerifiedValue(String timestamp) {
    return 'Vérifiée ($timestamp)';
  }

  @override
  String get wireguardSummaryHandshakePendingValue => 'Non vérifiée';

  @override
  String get wireguardSummaryTrafficLabel => 'Trafic du tunnel';

  @override
  String wireguardSummaryTrafficValue(String rxFormatted, String txFormatted) {
    return '↓ $rxFormatted • ↑ $txFormatted';
  }

  @override
  String get wireguardActionConnect => 'Connecter le tunnel';

  @override
  String get wireguardActionReconnect => 'Se reconnecter';

  @override
  String get wireguardActionTestTunnel => 'Tester le tunnel';

  @override
  String get wireguardActionEditProfile => 'Modifier le profil';

  @override
  String get wireguardActionDisconnect => 'Déconnecter le tunnel';

  @override
  String get wireguardActionDeleteProfile => 'Supprimer le profil';

  @override
  String get wireguardActionSwitchToWeb => 'Passer en mode Web';

  @override
  String get wireguardDeleteDialogTitle => 'Supprimer le profil WireGuard ?';

  @override
  String get wireguardDeleteDialogMessage =>
      'Cela supprime définitivement le profil WireGuard chiffré et ses clés de cet appareil. Vos identifiants Jellyfin et Seerr restent intacts.';

  @override
  String get wireguardDeleteDialogConfirm => 'Supprimer le profil';

  @override
  String get wireguardDeleteDialogCancel => 'Annuler';

  @override
  String get wireguardVaultErrorBannerTitle =>
      'Trousseau VPN chiffré indisponible';

  @override
  String get wireguardVaultErrorRetryButton => 'Réessayer le trousseau';

  @override
  String get wireguardHandshakeTimeoutBannerTitle =>
      'Échec de la poignée de main WireGuard';

  @override
  String get serverUrlUseSameForVpnTitle =>
      'Utiliser la même URL qu\'en mode Web';

  @override
  String get serverUrlUseSameForVpnSubtitle =>
      'Désactivez si votre serveur utilise une IP privée ou un nom d\'hôte différent dans votre tunnel WireGuard.';

  @override
  String get serverUrlWebModeLabel => 'URL du serveur en mode Web (HTTPS)';

  @override
  String get serverUrlWebModeOptionalLabel =>
      'URL en mode Web (HTTPS, facultative si VPN uniquement)';

  @override
  String get serverUrlWebModeHint =>
      'media.exemple.com ou https://media.exemple.com/jellyfin';

  @override
  String get serverUrlWebModeHelper =>
      'HTTPS est obligatoire en mode Web. Laissez vide uniquement pour un serveur accessible exclusivement via VPN.';

  @override
  String get serverUrlVpnModeLabel => 'URL du serveur en mode VPN';

  @override
  String get serverUrlVpnModeHint =>
      'https://media.interne ou http://10.8.0.10:8096';

  @override
  String get serverUrlVpnModeHelper =>
      'Accepte HTTPS ou HTTP privé dans le tunnel (RFC1918, CGNAT, IPv6 ULA, AllowedIPs ou DNS du tunnel).';

  @override
  String get serverSummaryActiveEndpointLabel => 'URL active';

  @override
  String get serverSummaryWebEndpointLabel => 'URL mode Web';

  @override
  String get serverSummaryVpnEndpointLabel => 'URL mode VPN';

  @override
  String get serverSummarySameAsWebValue => 'Identique au mode Web';

  @override
  String get serverSummaryNotConfiguredValue =>
      'Non configurée (VPN uniquement)';

  @override
  String get serverActionEditEndpoints => 'Modifier les URL du serveur';

  @override
  String get serverEditEndpointsDialogTitle => 'Modifier les URL du serveur';

  @override
  String get serverEditEndpointsCloseTooltip => 'Fermer la fenêtre';

  @override
  String get serverEditEndpointsSaveAction => 'Enregistrer les URL';

  @override
  String get serverEditEndpointsCancelAction => 'Annuler';

  @override
  String get serverMissingWebUrlBannerTitle => 'URL du mode Web requise';

  @override
  String get serverMissingWebUrlBannerMessage =>
      'Ce serveur est configuré pour un accès VPN uniquement. Ajoutez une URL HTTPS pour le mode Web ou repassez en mode VPN.';

  @override
  String get serverMissingVpnUrlBannerTitle => 'URL du mode VPN requise';

  @override
  String get serverMissingVpnUrlBannerMessage =>
      'Aucune URL de mode VPN n\'est configurée pour ce serveur. Définissez une URL VPN ou activez « Utiliser la même URL qu\'en mode Web ».';

  @override
  String get errorInvalidNetworkTransportMode =>
      'Le mode de transport réseau sélectionné est invalide.';

  @override
  String get errorWireguardInvalidConfigFormat =>
      'Configuration WireGuard invalide. Vérifiez que les sections [Interface] et [Peer] sont présentes.';

  @override
  String get errorWireguardInvalidPrivateKey =>
      'La clé privée client (PrivateKey) doit être une clé Curve25519 base64 valide de 44 caractères.';

  @override
  String get errorWireguardInvalidPublicKey =>
      'La clé publique serveur (PublicKey) doit être une clé Curve25519 base64 valide de 44 caractères.';

  @override
  String get errorWireguardDuplicateClientAndPeerKey =>
      'La clé publique du serveur ne peut pas être identique à la clé de votre client. Vérifiez vos clés [Interface] et [Peer].';

  @override
  String get errorWireguardInvalidPresharedKey =>
      'La clé pré-partagée (PresharedKey) doit être une clé base64 valide de 44 caractères.';

  @override
  String get errorWireguardInvalidAddressCidr =>
      'Saisissez au moins une adresse CIDR IPv4 ou IPv6 valide pour le tunnel (ex. 10.8.0.2/32).';

  @override
  String get errorWireguardInvalidDnsAddress =>
      'Les serveurs DNS du tunnel doivent être des adresses IPv4 ou IPv6 valides (ex. 10.8.0.1).';

  @override
  String get errorWireguardInvalidMtu =>
      'Le MTU doit être compris entre 1280 et 1500 octets.';

  @override
  String get errorWireguardInvalidEndpoint =>
      'Le point de terminaison (Endpoint) doit être au format hôte:port ou [ipv6]:port avec un port de 1 à 65535.';

  @override
  String get errorWireguardInvalidAllowedIps =>
      'AllowedIPs requiert au moins un bloc CIDR IPv4 ou IPv6 valide (ex. 10.8.0.0/24).';

  @override
  String get errorWireguardInvalidKeepalive =>
      'PersistentKeepalive doit être compris entre 0 et 65535 secondes.';

  @override
  String get errorWireguardProfileNotConfigured =>
      'Aucun profil WireGuard n\'est configuré. Configurez d\'abord un tunnel dans Réseau & VPN.';

  @override
  String get errorWireguardNotConnected =>
      'Le tunnel WireGuard n\'est pas connecté. Connectez le tunnel ou passez en mode Web.';

  @override
  String get errorWireguardHandshakeTimeout =>
      'Le pair WireGuard n\'a pas répondu à la poignée de main cryptographique à temps. Vérifiez l\'adresse, les clés et l\'accès UDP.';

  @override
  String get errorWireguardNativeEngineUnavailable =>
      'Le moteur natif WireGuard n\'est pas embarqué pour cette plateforme. Tout le trafic VPN reste bloqué.';

  @override
  String get errorWireguardTunnelConnectionFailed =>
      'Impossible d\'établir ou d\'acheminer le trafic via le tunnel WireGuard. Tout le trafic serveur reste bloqué en sécurité.';

  @override
  String get errorWireguardTunnelDnsResolutionFailed =>
      'Impossible de résoudre le nom d\'hôte du serveur dans le tunnel WireGuard. Configurez [Interface] DNS ou utilisez l\'IP privée du serveur.';

  @override
  String get errorWireguardUnsupportedOnWeb =>
      'Le tunnel WireGuard intégré n\'est pas disponible dans un navigateur Web.';

  @override
  String get errorWireguardImportCancelled =>
      'L\'importation de la configuration WireGuard a été annulée.';

  @override
  String get errorWireguardImportFailed =>
      'Impossible de lire la configuration WireGuard sélectionnée. Vérifiez qu\'il s\'agit d\'un fichier .conf UTF-8 ou d\'un code QR valide.';

  @override
  String get errorWireguardCameraPermissionDenied =>
      'L\'accès à la caméra a été refusé. Autorisez la caméra ou importez/collez une configuration .conf.';

  @override
  String get errorWireguardQrScannerUnavailable =>
      'Le scan QR par caméra n\'est pas disponible sur cet appareil. Importez ou collez une configuration .conf.';

  @override
  String get errorDisallowedVpnServerUrl =>
      'Saisissez une URL VPN valide (HTTPS, ou HTTP privé RFC1918, CGNAT, IPv6 ULA, AllowedIPs ou DNS du tunnel). Le HTTP public en clair est bloqué.';

  @override
  String get errorMissingWebModeServerUrl =>
      'Aucune URL HTTPS de mode Web n\'est configurée pour ce serveur. Modifiez les URL du serveur ou passez en mode VPN.';

  @override
  String get errorMissingVpnModeServerUrl =>
      'Aucune URL de mode VPN n\'est configurée pour ce serveur. Modifiez les URL du serveur pour en ajouter une.';

  @override
  String get flagPlayerFeatureCastVpnRelayTitle =>
      'Diffusion via VPN WireGuard';

  @override
  String get flagPlayerFeatureCastVpnRelayDescription =>
      'Relaie localement les flux Jellyfin vers les récepteurs Chromecast et AirPlay lorsque le mode VPN WireGuard est actif.';

  @override
  String get errorPlayerCastVpnRelayNoLocalNetwork =>
      'Connectez-vous au même réseau Wi-Fi que votre récepteur Cast pour diffuser via le VPN WireGuard.';

  @override
  String get errorPlayerCastVpnRelayUnavailable =>
      'Le relais Cast VPN n\'est pas disponible dans cette version native.';

  @override
  String get errorPlayerCastVpnRelayStartFailed =>
      'Impossible de démarrer ou de maintenir le relais Cast VPN local.';

  @override
  String get errorPlayerCastVpnRelayForegroundServiceFailed =>
      'Impossible de démarrer le service d\'arrière-plan Android pour la diffusion via VPN.';

  @override
  String get flagCapabilityDetailCreditsTitle =>
      'Crédits et distribution (détails média)';

  @override
  String get flagCapabilityDetailCreditsDescription =>
      'Affiche les réalisateurs, créateurs, scénaristes, studios ou chaînes ainsi que le rail horizontal de la distribution dans les vues de détail des films et séries.';

  @override
  String get mediaDetailCreditsSectionTitle => 'Crédits et distribution';

  @override
  String get mediaDetailCreditsSectionSubtitle =>
      'Choisissez les sections de crédits et de distribution affichées sous le synopsis dans les écrans de détail.';

  @override
  String get settingsMediaDetailCreditsCapabilityDisabledHint =>
      'Activez Crédits et distribution (détails média) dans Modules et fonctionnalités pour personnaliser ces sections.';

  @override
  String get mediaDetailCreditsCrewTitle =>
      'Réalisateurs, créateurs et scénaristes';

  @override
  String get mediaDetailCreditsCrewSubtitle =>
      'Afficher les réalisateurs de films, créateurs de séries et scénaristes.';

  @override
  String get mediaDetailCreditsStudiosTitle => 'Studios et chaînes';

  @override
  String get mediaDetailCreditsStudiosSubtitle =>
      'Afficher les studios de production et les chaînes de télévision.';

  @override
  String get mediaDetailCreditsCastTitle => 'Distribution';

  @override
  String get mediaDetailCreditsCastSubtitle =>
      'Afficher le rail horizontal de la distribution avec portraits et rôles.';

  @override
  String get flagTvOverscanSafeAreaTitle => 'Zone de sécurité TV (Overscan)';

  @override
  String get flagTvOverscanSafeAreaDescription =>
      'Ajoute une marge de sécurité de 5 % (48dp × 27dp) autour de l\'interface TV pour éviter le rognage sur les téléviseurs.';

  @override
  String get flagTvCollapsibleNavigationRailTitle =>
      'Barre de navigation TV rétractable';

  @override
  String get flagTvCollapsibleNavigationRailDescription =>
      'Réduit automatiquement la barre de navigation gauche en icônes compactes pendant la navigation et l\'affiche avec ses libellés au focus.';

  @override
  String get tvOverscanSectionTitle => 'Zone d\'affichage TV';

  @override
  String get tvOverscanSwitchTitle => 'Zone de sécurité TV (Overscan)';

  @override
  String get tvOverscanSwitchSubtitle =>
      'Conserve une marge de 5 % (48dp × 27dp) autour de l\'écran. Désactivez cette option pour les écrans et émulateurs sans overscan.';

  @override
  String get wireguardSetupSubtitleManualOnly =>
      'Collez une configuration WireGuard .conf ou saisissez les paramètres du tunnel manuellement.';

  @override
  String get errorFeatureFlagUnsupportedOnPlatform =>
      'Ce drapeau de fonctionnalité n\'est pas disponible sur cette plateforme.';

  @override
  String get flagCapabilityOnboardingPhoneCompanionTitle =>
      'Configuration depuis le téléphone (QR)';

  @override
  String get flagCapabilityOnboardingPhoneCompanionDescription =>
      'Héberge une page temporaire à usage unique sur votre Wi-Fi local, déverrouillée par QR code, pour envoyer vos paramètres WireGuard VPN, Jellyfin et Seerr depuis votre téléphone.';

  @override
  String get flagCapabilityJellyfinQuickConnectTitle =>
      'Jellyfin Quick Connect';

  @override
  String get flagCapabilityJellyfinQuickConnectDescription =>
      'Permet de vous connecter à Jellyfin sans mot de passe en validant un code à 6 chiffres depuis un autre appareil déjà connecté.';

  @override
  String get jellyfinQuickConnectButton => 'Se connecter avec Quick Connect';

  @override
  String get jellyfinQuickConnectDialogTitle => 'Jellyfin Quick Connect';

  @override
  String get jellyfinQuickConnectInitiatingStatus =>
      'Connexion au serveur Jellyfin...';

  @override
  String get jellyfinQuickConnectInstructions =>
      'Ouvrez Jellyfin sur votre téléphone, tablette ou navigateur, allez dans Paramètres → Quick Connect et saisissez ce code.';

  @override
  String jellyfinQuickConnectServerLabel(String serverName) {
    return 'Serveur : $serverName';
  }

  @override
  String get jellyfinQuickConnectWaitingStatus =>
      'En attente de validation sur votre autre appareil...';

  @override
  String get jellyfinQuickConnectAuthenticatingStatus =>
      'Validé ! Connexion sécurisée en cours...';

  @override
  String get jellyfinQuickConnectRetryingStatus =>
      'Coupure réseau temporaire — nouvelle tentative...';

  @override
  String jellyfinQuickConnectCountdownLabel(String timeRemaining) {
    return 'Expire dans $timeRemaining';
  }

  @override
  String get jellyfinQuickConnectExpiredTitle => 'Code Quick Connect expiré';

  @override
  String get jellyfinQuickConnectExpiredMessage =>
      'Ce code à 6 chiffres a expiré. Générez un nouveau code pour continuer la connexion.';

  @override
  String get jellyfinQuickConnectGenerateNewButton => 'Générer un nouveau code';

  @override
  String get jellyfinQuickConnectDisabledTitle => 'Quick Connect est désactivé';

  @override
  String get jellyfinQuickConnectDisabledMessage =>
      'Activez Quick Connect dans le tableau de bord Jellyfin (Général → Quick Connect), ou connectez-vous avec votre identifiant et mot de passe.';

  @override
  String get jellyfinQuickConnectUsePasswordButton =>
      'Connexion par mot de passe';

  @override
  String get jellyfinQuickConnectVpnRequiredTitle => 'Tunnel VPN non connecté';

  @override
  String get jellyfinQuickConnectVpnRequiredMessage =>
      'Le mode VPN est actif et votre tunnel WireGuard est déconnecté. Connectez d\'abord WireGuard afin qu\'aucun trafic ne sorte hors du tunnel.';

  @override
  String get jellyfinQuickConnectOpenNetworkButton => 'Ouvrir Réseau et VPN';

  @override
  String get jellyfinQuickConnectUrlRequiredHintTv =>
      'Saisissez d\'abord l\'URL de votre serveur Jellyfin, ou utilisez Configurer depuis le téléphone (QR) pour l\'envoyer facilement.';

  @override
  String get jellyfinQuickConnectCancelButton => 'Annuler';

  @override
  String get jellyfinQuickConnectRetryButton => 'Réessayer';

  @override
  String get companionOnboardingBannerTitle =>
      'Configurer depuis le téléphone (QR)';

  @override
  String get companionOnboardingBannerSubtitle =>
      'Scannez un QR code avec votre téléphone pour envoyer WireGuard VPN, Jellyfin et Seerr sur le Wi-Fi local — sans taper à la télécommande.';

  @override
  String get companionOnboardingActionLabel => 'Ouvrir la configuration QR';

  @override
  String get companionOnboardingWireguardTileTitle =>
      'Configurer depuis le téléphone (QR)';

  @override
  String get companionOnboardingWireguardTileSubtitle =>
      'Envoyez un fichier WireGuard .conf et vos URLs serveur depuis le navigateur de votre téléphone en Wi-Fi local.';

  @override
  String get companionOnboardingDialogTitle => 'Configurer depuis le téléphone';

  @override
  String get companionOnboardingStartingMessage =>
      'Démarrage du lien de configuration local...';

  @override
  String get companionOnboardingScanInstructions =>
      'Scannez ce QR code avec l\'appareil photo de votre téléphone (sur le même Wi-Fi ou réseau local) pour ouvrir la page de configuration.';

  @override
  String get companionOnboardingQrSemanticsLabel =>
      'QR code pour ouvrir la page locale de configuration Openfin sur téléphone';

  @override
  String get companionOnboardingFallbackUrlLabel =>
      'Ou ouvrez cette adresse locale sur votre téléphone :';

  @override
  String companionOnboardingCountdownLabel(String timeRemaining) {
    return 'Le lien expire dans $timeRemaining';
  }

  @override
  String get companionOnboardingPrivacyNotice =>
      'Réseau local uniquement • Protégé par un lien 256 bits à usage unique • Se ferme automatiquement après la configuration.';

  @override
  String get companionOnboardingLanHint =>
      'Vérifiez que votre téléphone et la TV sont sur le même Wi-Fi ou routeur domestique (un réseau invité isolé peut bloquer l\'appairage).';

  @override
  String get companionOnboardingRegenerateButton =>
      'Générer un nouveau QR code';

  @override
  String get companionOnboardingCancelButton => 'Annuler';

  @override
  String get companionOnboardingDoneButton => 'Terminé';

  @override
  String get companionOnboardingRetryButton => 'Réessayer l\'appairage';

  @override
  String get companionOnboardingContinueQuickConnectButton =>
      'Se connecter avec Quick Connect';

  @override
  String get companionOnboardingExpiredTitle => 'Lien d\'appairage expiré';

  @override
  String get companionOnboardingExpiredMessage =>
      'Le lien local temporaire a expiré et s\'est fermé automatiquement. Générez un nouveau QR code pour continuer.';

  @override
  String get companionOnboardingNetworkChangedTitle => 'Réseau local modifié';

  @override
  String get companionOnboardingNetworkChangedMessage =>
      'Le réseau local de votre TV a changé ; l\'ancien lien QR a été fermé par sécurité. Générez un nouveau QR code sur le réseau actif.';

  @override
  String get companionOnboardingApplyingTitle =>
      'Application de la configuration...';

  @override
  String get companionOnboardingCompletedTitle => 'Configuration appliquée';

  @override
  String get companionOnboardingPartialSuccessTitle =>
      'Terminé avec avertissements';

  @override
  String get companionOnboardingStepWireguardTitle => 'VPN WireGuard';

  @override
  String get companionOnboardingStepJellyfinTitle => 'Jellyfin';

  @override
  String get companionOnboardingStepSeerrTitle => 'Seerr';

  @override
  String get companionOnboardingStepPending => 'En attente';

  @override
  String get companionOnboardingStepInProgress => 'Connexion...';

  @override
  String get companionOnboardingStepConnected => 'Connecté';

  @override
  String get companionOnboardingStepUrlSaved => 'URL enregistrée';

  @override
  String get companionOnboardingStepStagedQuickConnect =>
      'URL enregistrée — Prêt pour Quick Connect';

  @override
  String get companionOnboardingStepStagedSignIn =>
      'URL enregistrée — Connexion requise';

  @override
  String get companionOnboardingStepSkipped => 'Ignoré';

  @override
  String get companionOnboardingStepSkippedVpn => 'Ignoré (VPN non connecté)';

  @override
  String get companionOnboardingStepFailed => 'Échec';

  @override
  String get errorJellyfinQuickConnectDisabled =>
      'Quick Connect est désactivé sur ce serveur Jellyfin. Activez-le dans le tableau de bord Jellyfin ou connectez-vous par mot de passe.';

  @override
  String get errorJellyfinQuickConnectExpired =>
      'Le code Jellyfin Quick Connect a expiré avant sa validation. Générez un nouveau code et réessayez.';

  @override
  String get errorJellyfinQuickConnectFailed =>
      'Impossible de finaliser la connexion Jellyfin Quick Connect. Essayez un nouveau code ou la connexion par mot de passe.';

  @override
  String get errorCompanionOnboardingUnsupported =>
      'La configuration par téléphone (QR) n\'est pas prise en charge sur cette plateforme.';

  @override
  String get errorCompanionOnboardingNoLocalNetwork =>
      'Connectez cet appareil à un réseau Wi-Fi ou Ethernet local (réseau privé) avant de lancer la configuration par téléphone.';

  @override
  String get errorCompanionOnboardingServerStartFailed =>
      'Impossible de démarrer le serveur local de configuration par téléphone. Vérifiez votre réseau local et réessayez.';

  @override
  String get errorCompanionOnboardingSessionExpired =>
      'Le lien d\'appairage par téléphone a expiré. Générez un nouveau QR code pour réessayer.';

  @override
  String get errorCompanionOnboardingNetworkChanged =>
      'Votre réseau local a changé pendant l\'appairage. Générez un nouveau QR code pour vous reconnecter.';

  @override
  String get errorCompanionOnboardingInvalidPayload =>
      'La configuration envoyée est vide ou invalide. Vérifiez les champs signalés sur votre téléphone.';
}
