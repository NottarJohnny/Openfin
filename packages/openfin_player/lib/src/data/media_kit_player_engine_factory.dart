import 'package:openfin_core/openfin_core.dart';

import '../domain/media_kit_engine_profile.dart';
import 'media_kit_player_engine.dart';

/// Concrete [OpenfinPlayerEngineFactory] creating per-session
/// [MediaKitPlayerEngine] instances wired at the application composition root.
final class MediaKitPlayerEngineFactory implements OpenfinPlayerEngineFactory {
  /// Creates a [MediaKitPlayerEngineFactory] applying [profile] to each
  /// created `MediaKitPlayerEngine`.
  const MediaKitPlayerEngineFactory({
    this.profile = MediaKitEngineProfile.fullPlayback,
  });

  /// Buffer and demuxer profile passed to created engines.
  final MediaKitEngineProfile profile;

  @override
  OpenfinPlayerEngine createEngine() => MediaKitPlayerEngine(profile: profile);
}
