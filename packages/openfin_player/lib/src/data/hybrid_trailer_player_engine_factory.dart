import 'package:openfin_core/openfin_core.dart';

import '../domain/media_kit_engine_profile.dart';
import 'hybrid_trailer_player_engine.dart';

/// Concrete [OpenfinPlayerEngineFactory] producing [HybridTrailerPlayerEngine]
/// instances for ambient and fullscreen trailer playback.
final class HybridTrailerPlayerEngineFactory
    implements OpenfinPlayerEngineFactory {
  /// Creates a [HybridTrailerPlayerEngineFactory] forwarding [mediaKitProfile]
  /// and [emitYoutubeProgressEvents] to each created
  /// [HybridTrailerPlayerEngine].
  const HybridTrailerPlayerEngineFactory({
    this.mediaKitProfile = MediaKitEngineProfile.fullPlayback,
    this.emitYoutubeProgressEvents = true,
  });

  /// Buffer profile forwarded to native `libmpv` trailer delegates.
  final MediaKitEngineProfile mediaKitProfile;

  /// Whether YouTube trailer delegates emit `timeupdate` progress events over
  /// the WebView JS bridge.
  final bool emitYoutubeProgressEvents;

  @override
  OpenfinPlayerEngine createEngine() => HybridTrailerPlayerEngine(
    mediaKitProfile: mediaKitProfile,
    emitYoutubeProgressEvents: emitYoutubeProgressEvents,
  );
}
