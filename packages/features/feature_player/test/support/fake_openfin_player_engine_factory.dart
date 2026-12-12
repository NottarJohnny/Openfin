import 'package:openfin_core/openfin_core.dart';

import 'fake_openfin_player_engine.dart';

/// Deterministic [OpenfinPlayerEngineFactory] returning a preconfigured
/// [FakeOpenfinPlayerEngine].
final class FakeOpenfinPlayerEngineFactory
    implements OpenfinPlayerEngineFactory {
  /// Creates a [FakeOpenfinPlayerEngineFactory] yielding [engine].
  const FakeOpenfinPlayerEngineFactory(this.engine);

  /// Preconfigured fake engine returned by [createEngine].
  final FakeOpenfinPlayerEngine engine;

  @override
  OpenfinPlayerEngine createEngine() => engine;
}
