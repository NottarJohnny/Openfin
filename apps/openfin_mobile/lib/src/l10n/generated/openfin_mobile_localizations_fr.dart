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
  String get integrationNameJellyfin => 'Jellyfin';

  @override
  String get integrationNameSeerr => 'Seerr';

  @override
  String unconfiguredServerTitle(String integrationName) {
    return 'Serveur $integrationName non configuré';
  }

  @override
  String unconfiguredServerMessage(String moduleName, String integrationName) {
    return '$moduleName nécessite un serveur $integrationName connecté. Configurez votre connexion dans les Paramètres pour activer ce module.';
  }

  @override
  String get unconfiguredServerActionButton => 'Configurer dans les Paramètres';

  @override
  String get moduleErrorFallbackTitle => 'Module indisponible';

  @override
  String get moduleErrorFallbackMessage =>
      'Ce module a rencontré une erreur inattendue et a été isolé du reste d\'Openfin.';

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
  String get errorUnexpected =>
      'Une erreur inattendue s\'est produite. Les paramètres sûrs restent actifs.';
}
