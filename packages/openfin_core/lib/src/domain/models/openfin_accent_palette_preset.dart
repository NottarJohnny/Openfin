import 'package:meta/meta.dart';

import 'openfin_accent_palette.dart';

/// Immutable descriptor for a curated 3-role accent palette preset.
@immutable
final class OpenfinAccentPalettePreset {
  /// Creates a [OpenfinAccentPalettePreset].
  const OpenfinAccentPalettePreset({
    required this.presetId,
    required this.localizationKey,
    required this.palette,
  });

  /// Stable machine-readable identifier for this preset.
  final String presetId;

  /// Localization key resolved by UI layers into a translated preset name.
  final String localizationKey;

  /// Concrete 3-role accent palette applied when this preset is selected.
  final OpenfinAccentPalette palette;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OpenfinAccentPalettePreset &&
        other.presetId == presetId &&
        other.localizationKey == localizationKey &&
        other.palette == palette;
  }

  @override
  int get hashCode => Object.hash(presetId, localizationKey, palette);

  @override
  String toString() {
    return 'OpenfinAccentPalettePreset('
        'presetId: $presetId, '
        'localizationKey: $localizationKey, '
        'palette: $palette'
        ')';
  }
}
