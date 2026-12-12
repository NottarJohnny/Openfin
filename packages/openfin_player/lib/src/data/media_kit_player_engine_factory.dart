import 'package:openfin_core/openfin_core.dart';

import 'media_kit_player_engine.dart';

/// Concrete [OpenfinPlayerEngineFactory] creating per-session
/// [MediaKitPlayerEngine] instances wired at the application composition root.
final class MediaKitPlayerEngineFactory implements OpenfinPlayerEngineFactory {
  /// Creates a [MediaKitPlayerEngineFactory].
  const MediaKitPlayerEngineFactory();

  @override
  OpenfinPlayerEngine createEngine() => MediaKitPlayerEngine();
}
