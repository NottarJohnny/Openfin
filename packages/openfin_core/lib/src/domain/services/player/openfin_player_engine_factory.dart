import 'openfin_player_engine.dart';

/// Factory interface creating fresh per-session [OpenfinPlayerEngine]
/// instances.
///
/// Overridden in the composition root (`apps/openfin_mobile`) with
/// `MediaKitPlayerEngineFactory`, and replaceable with fake engines in unit and
/// widget tests.
abstract interface class OpenfinPlayerEngineFactory {
  /// Creates and returns a new [OpenfinPlayerEngine] instance owned by the
  /// caller until `disposeEngine` is invoked.
  OpenfinPlayerEngine createEngine();
}
