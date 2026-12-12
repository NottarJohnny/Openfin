import 'package:openfin_core/openfin_core.dart';

import 'hybrid_trailer_player_engine.dart';

/// Concrete [OpenfinPlayerEngineFactory] producing [HybridTrailerPlayerEngine]
/// instances for ambient and fullscreen trailer playback.
final class HybridTrailerPlayerEngineFactory
    implements OpenfinPlayerEngineFactory {
  /// Creates a [HybridTrailerPlayerEngineFactory].
  const HybridTrailerPlayerEngineFactory();

  @override
  OpenfinPlayerEngine createEngine() => HybridTrailerPlayerEngine();
}
