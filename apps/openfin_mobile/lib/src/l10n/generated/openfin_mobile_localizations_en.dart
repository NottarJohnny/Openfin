// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'openfin_mobile_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class OpenfinMobileLocalizationsEn extends OpenfinMobileLocalizations {
  OpenfinMobileLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Openfin';

  @override
  String bootstrapGreetingHeadline(String applicationName) {
    return 'Hello, $applicationName!';
  }

  @override
  String bootstrapGreetingSubtitle(String corePackage) {
    return 'Connected locally to $corePackage. Customize theme mode and all three accent roles in real time.';
  }

  @override
  String bootstrapGreetingLocaleBadge(String localeCode) {
    return 'Locale: $localeCode';
  }

  @override
  String get bootstrapGreetingFallbackNotice =>
      'Your device language is not supported yet. Displaying English fallback.';

  @override
  String get bootstrapGreetingLoadingLabel => 'Loading Openfin greeting';

  @override
  String get themeModeSectionTitle => 'Theme Mode';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get accentPaletteSectionTitle => 'Accent Palette';

  @override
  String get accentPalettePresetsLabel => 'Curated Presets';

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
  String get accentRolePrimary => 'Primary';

  @override
  String get accentRoleSecondary => 'Secondary';

  @override
  String get accentRoleTertiary => 'Tertiary';

  @override
  String accentSwatchSemantics(String roleLabel, String hexCode) {
    return '$roleLabel accent swatch $hexCode';
  }

  @override
  String get accentPaletteResetButton => 'Reset to default';

  @override
  String get errorBannerTitle => 'Unable to complete action';

  @override
  String get errorBannerDismissButton => 'Dismiss';

  @override
  String get errorInvalidLocaleCode => 'The requested language tag is invalid.';

  @override
  String get errorEmptyThemePreferencesUpdate =>
      'No appearance changes were provided.';

  @override
  String get errorInvalidAccentColor =>
      'Selected accent color is invalid. Previous appearance was preserved.';

  @override
  String get errorUnexpected =>
      'An unexpected error occurred. Default appearance remains active.';
}
