import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Mutable Riverpod notifier allowing widget tests to toggle
/// [MediaDetailDisplayPreferences] live at runtime.
final class TestMediaDetailPreferencesNotifier
    extends Notifier<MediaDetailDisplayPreferences> {
  @override
  MediaDetailDisplayPreferences build() =>
      MediaDetailDisplayPreferences.defaults;

  /// Replaces the active [MediaDetailDisplayPreferences] and notifies listeners.
  void setPreferences(MediaDetailDisplayPreferences nextPreferences) {
    state = nextPreferences;
  }
}
