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
  String bootstrapGreetingHeadline(String applicationName) {
    return 'Bonjour, $applicationName !';
  }

  @override
  String bootstrapGreetingSubtitle(String corePackage) {
    return 'Connecté localement à $corePackage. Personnalisez le thème et les trois rôles d\'accent en temps réel.';
  }

  @override
  String bootstrapGreetingLocaleBadge(String localeCode) {
    return 'Langue : $localeCode';
  }

  @override
  String get bootstrapGreetingFallbackNotice =>
      'La langue de votre appareil n\'est pas encore prise en charge. Affichage en anglais par défaut.';

  @override
  String get bootstrapGreetingLoadingLabel =>
      'Chargement du message de bienvenue Openfin';

  @override
  String get themeModeSectionTitle => 'Mode de thème';

  @override
  String get themeModeSystem => 'Système';

  @override
  String get themeModeLight => 'Clair';

  @override
  String get themeModeDark => 'Sombre';

  @override
  String get accentPaletteSectionTitle => 'Palette d\'accents';

  @override
  String get accentPalettePresetsLabel => 'Préréglages sélectionnés';

  @override
  String get accentPresetOpenfinCrimson => 'Openfin Carmin';

  @override
  String get accentPresetOpenfinAurora => 'Openfin Aurora';

  @override
  String get accentPresetCinemaViolet => 'Cinéma Violet';

  @override
  String get accentPresetEmeraldStudio => 'Studio Émeraude';

  @override
  String get accentPresetSunsetAmber => 'Ambre Crépuscule';

  @override
  String get accentRolePrimary => 'Principal';

  @override
  String get accentRoleSecondary => 'Secondaire';

  @override
  String get accentRoleTertiary => 'Tertiaire';

  @override
  String accentSwatchSemantics(String roleLabel, String hexCode) {
    return 'Couleur $roleLabel $hexCode';
  }

  @override
  String get accentPaletteResetButton => 'Réinitialiser par défaut';

  @override
  String get errorBannerTitle => 'Action impossible';

  @override
  String get errorBannerDismissButton => 'Fermer';

  @override
  String get errorInvalidLocaleCode =>
      'L\'identifiant de langue demandé est invalide.';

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
