import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider bridging reactive
/// [MediaDetailDisplayPreferences] into `feature_library` without introducing
/// a horizontal import on `feature_settings`.
///
/// Defaults to [MediaDetailDisplayPreferences.defaults] (all 10 pill families
/// enabled) and is overridden by the app shell to watch
/// `mediaDetailPreferencesProvider`.
final Provider<MediaDetailDisplayPreferences>
libraryMediaDetailPreferencesProvider = Provider<MediaDetailDisplayPreferences>(
  (Ref ref) {
    return MediaDetailDisplayPreferences.defaults;
  },
);
