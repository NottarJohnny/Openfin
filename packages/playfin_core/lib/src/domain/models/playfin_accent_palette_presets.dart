import 'playfin_accent_palette.dart';
import 'playfin_accent_palette_preset.dart';

/// Curated 3-role accent palette presets and individual opaque ARGB swatches
/// shared across all Playfin application shells.
abstract final class PlayfinAccentPalettePresets {
  /// Stable identifier for the default Playfin Crimson preset.
  static const String playfinCrimsonId = 'playfin_crimson';

  /// Stable identifier for the Playfin Aurora preset.
  static const String playfinAuroraId = 'playfin_aurora';

  /// Stable identifier for the Cinema Violet preset.
  static const String cinemaVioletId = 'cinema_violet';

  /// Stable identifier for the Emerald Studio preset.
  static const String emeraldStudioId = 'emerald_studio';

  /// Stable identifier for the Sunset Amber preset.
  static const String sunsetAmberId = 'sunset_amber';

  /// Localization key for the Playfin Crimson preset label.
  static const String playfinCrimsonLocalizationKey =
      'accentPresetPlayfinCrimson';

  /// Localization key for the Playfin Aurora preset label.
  static const String playfinAuroraLocalizationKey =
      'accentPresetPlayfinAurora';

  /// Localization key for the Cinema Violet preset label.
  static const String cinemaVioletLocalizationKey = 'accentPresetCinemaViolet';

  /// Localization key for the Emerald Studio preset label.
  static const String emeraldStudioLocalizationKey =
      'accentPresetEmeraldStudio';

  /// Localization key for the Sunset Amber preset label.
  static const String sunsetAmberLocalizationKey = 'accentPresetSunsetAmber';

  /// Curated swatch: Playfin Ruby Crimson (`#C81D25`).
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

  /// Default Playfin Crimson preset matching
  /// [PlayfinAccentPalette.defaultPalette], inspired by Playfin's ruby brand
  /// icon.
  static const PlayfinAccentPalettePreset playfinCrimson =
      PlayfinAccentPalettePreset(
        presetId: playfinCrimsonId,
        localizationKey: playfinCrimsonLocalizationKey,
        palette: PlayfinAccentPalette.defaultPalette,
      );

  /// Playfin Aurora curated preset pairing cobalt blue, deep teal, and royal
  /// violet.
  static const PlayfinAccentPalettePreset playfinAurora =
      PlayfinAccentPalettePreset(
        presetId: playfinAuroraId,
        localizationKey: playfinAuroraLocalizationKey,
        palette: PlayfinAccentPalette(
          primaryColorValue: cobaltBlueSwatch,
          secondaryColorValue: deepTealSwatch,
          tertiaryColorValue: royalVioletSwatch,
        ),
      );

  /// Cinema Violet curated preset inspired by dark home-theater lighting.
  static const PlayfinAccentPalettePreset cinemaViolet =
      PlayfinAccentPalettePreset(
        presetId: cinemaVioletId,
        localizationKey: cinemaVioletLocalizationKey,
        palette: PlayfinAccentPalette(
          primaryColorValue: royalVioletSwatch,
          secondaryColorValue: magentaPulseSwatch,
          tertiaryColorValue: cobaltBlueSwatch,
        ),
      );

  /// Emerald Studio curated preset pairing cool green and cyan with warm gold.
  static const PlayfinAccentPalettePreset emeraldStudio =
      PlayfinAccentPalettePreset(
        presetId: emeraldStudioId,
        localizationKey: emeraldStudioLocalizationKey,
        palette: PlayfinAccentPalette(
          primaryColorValue: emeraldSwatch,
          secondaryColorValue: oceanCyanSwatch,
          tertiaryColorValue: sunsetAmberSwatch,
        ),
      );

  /// Sunset Amber curated preset pairing warm amber and rose with twilight glow.
  static const PlayfinAccentPalettePreset sunsetAmber =
      PlayfinAccentPalettePreset(
        presetId: sunsetAmberId,
        localizationKey: sunsetAmberLocalizationKey,
        palette: PlayfinAccentPalette(
          primaryColorValue: sunsetAmberSwatch,
          secondaryColorValue: crimsonRoseSwatch,
          tertiaryColorValue: royalVioletSwatch,
        ),
      );

  /// Unmodifiable ordered list of all curated 3-role accent presets.
  static final List<PlayfinAccentPalettePreset> presets =
      List<PlayfinAccentPalettePreset>.unmodifiable(
        const <PlayfinAccentPalettePreset>[
          playfinCrimson,
          playfinAurora,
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
