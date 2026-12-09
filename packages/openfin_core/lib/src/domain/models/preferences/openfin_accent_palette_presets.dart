import 'openfin_accent_palette.dart';
import 'openfin_accent_palette_preset.dart';

/// Curated 3-role accent palette presets and individual opaque ARGB swatches
/// shared across all Openfin application shells.
abstract final class OpenfinAccentPalettePresets {
  /// Stable identifier for the default Openfin Crimson preset.
  static const String openfinCrimsonId = 'openfin_crimson';

  /// Stable identifier for the Openfin Aurora preset.
  static const String openfinAuroraId = 'openfin_aurora';

  /// Stable identifier for the Cinema Violet preset.
  static const String cinemaVioletId = 'cinema_violet';

  /// Stable identifier for the Emerald Studio preset.
  static const String emeraldStudioId = 'emerald_studio';

  /// Stable identifier for the Sunset Amber preset.
  static const String sunsetAmberId = 'sunset_amber';

  /// Localization key for the Openfin Crimson preset label.
  static const String openfinCrimsonLocalizationKey =
      'accentPresetOpenfinCrimson';

  /// Localization key for the Openfin Aurora preset label.
  static const String openfinAuroraLocalizationKey =
      'accentPresetOpenfinAurora';

  /// Localization key for the Cinema Violet preset label.
  static const String cinemaVioletLocalizationKey = 'accentPresetCinemaViolet';

  /// Localization key for the Emerald Studio preset label.
  static const String emeraldStudioLocalizationKey =
      'accentPresetEmeraldStudio';

  /// Localization key for the Sunset Amber preset label.
  static const String sunsetAmberLocalizationKey = 'accentPresetSunsetAmber';

  /// Curated swatch: Openfin Ruby Crimson (`#C81D25`).
  static const int rubyCrimsonSwatch = 0xFFC81D25;

  /// Curated swatch: Deep Wine (`#8C1D40`).
  static const int deepWineSwatch = 0xFF8C1D40;

  /// Curated swatch: Warm Coral Ember (`#E07A5F`).
  static const int coralEmberSwatch = 0xFFE07A5F;

  /// Curated swatch: Cobalt Blue (`#2563EB`).
  static const int cobaltBlueSwatch = 0xFF2563EB;

  /// Curated swatch: Deep Teal (`#0D9488`).
  static const int deepTealSwatch = 0xFF0D9488;

  /// Curated swatch: Royal Violet (`#7C3AED`).
  static const int royalVioletSwatch = 0xFF7C3AED;

  /// Curated swatch: Magenta Pulse (`#C026D3`).
  static const int magentaPulseSwatch = 0xFFC026D3;

  /// Curated swatch: Emerald (`#059669`).
  static const int emeraldSwatch = 0xFF059669;

  /// Curated swatch: Ocean Cyan (`#0284C7`).
  static const int oceanCyanSwatch = 0xFF0284C7;

  /// Curated swatch: Sunset Amber (`#D97706`).
  static const int sunsetAmberSwatch = 0xFFD97706;

  /// Curated swatch: Crimson Rose (`#E11D48`).
  static const int crimsonRoseSwatch = 0xFFE11D48;

  /// Default Openfin Crimson preset matching
  /// [OpenfinAccentPalette.defaultPalette], inspired by Openfin's ruby brand
  /// icon.
  static const OpenfinAccentPalettePreset openfinCrimson =
      OpenfinAccentPalettePreset(
        presetId: openfinCrimsonId,
        localizationKey: openfinCrimsonLocalizationKey,
        palette: OpenfinAccentPalette.defaultPalette,
      );

  /// Openfin Aurora curated preset pairing cobalt blue, deep teal, and royal
  /// violet.
  static const OpenfinAccentPalettePreset openfinAurora =
      OpenfinAccentPalettePreset(
        presetId: openfinAuroraId,
        localizationKey: openfinAuroraLocalizationKey,
        palette: OpenfinAccentPalette(
          primaryColorValue: cobaltBlueSwatch,
          secondaryColorValue: deepTealSwatch,
          tertiaryColorValue: royalVioletSwatch,
        ),
      );

  /// Cinema Violet curated preset inspired by dark home-theater lighting.
  static const OpenfinAccentPalettePreset cinemaViolet =
      OpenfinAccentPalettePreset(
        presetId: cinemaVioletId,
        localizationKey: cinemaVioletLocalizationKey,
        palette: OpenfinAccentPalette(
          primaryColorValue: royalVioletSwatch,
          secondaryColorValue: magentaPulseSwatch,
          tertiaryColorValue: cobaltBlueSwatch,
        ),
      );

  /// Emerald Studio curated preset pairing cool green and cyan with warm gold.
  static const OpenfinAccentPalettePreset emeraldStudio =
      OpenfinAccentPalettePreset(
        presetId: emeraldStudioId,
        localizationKey: emeraldStudioLocalizationKey,
        palette: OpenfinAccentPalette(
          primaryColorValue: emeraldSwatch,
          secondaryColorValue: oceanCyanSwatch,
          tertiaryColorValue: sunsetAmberSwatch,
        ),
      );

  /// Sunset Amber curated preset pairing warm amber and rose with twilight glow.
  static const OpenfinAccentPalettePreset sunsetAmber =
      OpenfinAccentPalettePreset(
        presetId: sunsetAmberId,
        localizationKey: sunsetAmberLocalizationKey,
        palette: OpenfinAccentPalette(
          primaryColorValue: sunsetAmberSwatch,
          secondaryColorValue: crimsonRoseSwatch,
          tertiaryColorValue: royalVioletSwatch,
        ),
      );

  /// Unmodifiable ordered list of all curated 3-role accent presets.
  static final List<OpenfinAccentPalettePreset> presets =
      List<OpenfinAccentPalettePreset>.unmodifiable(
        const <OpenfinAccentPalettePreset>[
          openfinCrimson,
          openfinAurora,
          cinemaViolet,
          emeraldStudio,
          sunsetAmber,
        ],
      );

  /// Unmodifiable ordered list of curated opaque ARGB swatches available for
  /// individual Primary, Secondary, and Tertiary role customization.
  static final List<int> swatches = List<int>.unmodifiable(const <int>[
    rubyCrimsonSwatch,
    deepWineSwatch,
    coralEmberSwatch,
    cobaltBlueSwatch,
    oceanCyanSwatch,
    deepTealSwatch,
    emeraldSwatch,
    royalVioletSwatch,
    magentaPulseSwatch,
    crimsonRoseSwatch,
    sunsetAmberSwatch,
  ]);
}
