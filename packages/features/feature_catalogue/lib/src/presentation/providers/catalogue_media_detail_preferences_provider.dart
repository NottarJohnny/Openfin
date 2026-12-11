import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider bridging reactive
/// [MediaDetailDisplayPreferences] into `feature_catalogue` without introducing
/// a horizontal import on `feature_settings`.
final Provider<MediaDetailDisplayPreferences>
catalogueMediaDetailPreferencesProvider =
    Provider<MediaDetailDisplayPreferences>((Ref ref) {
      return MediaDetailDisplayPreferences.defaults;
    });
