import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider bridging live persisted
/// [SubtitleAppearancePreferences] into `feature_player` without importing
/// `feature_settings`.
final Provider<SubtitleAppearancePreferences>
playerSubtitlePreferencesProvider = Provider<SubtitleAppearancePreferences>(
  (Ref ref) => SubtitleAppearancePreferences.defaults,
);
