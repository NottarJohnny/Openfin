import '../../../domain/services/player/openfin_player_engine.dart';
import '../../../domain/services/player/openfin_player_engine_factory.dart';
import 'unconfigured_openfin_player_engine.dart';

/// Default fallback [OpenfinPlayerEngineFactory] returning
/// [UnconfiguredOpenfinPlayerEngine] when no platform player adapter has been
/// overridden at the composition root.
final class UnconfiguredOpenfinPlayerEngineFactory
    implements OpenfinPlayerEngineFactory {
  /// Creates an [UnconfiguredOpenfinPlayerEngineFactory].
  const UnconfiguredOpenfinPlayerEngineFactory();

  @override
  OpenfinPlayerEngine createEngine() => const UnconfiguredOpenfinPlayerEngine();
}
