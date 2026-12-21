import 'package:openfin_core/openfin_core.dart';

import '../domain/media_kit_engine_profile.dart';
import 'hybrid_trailer_player_engine.dart';
import 'youtube_embed_script_builder.dart';

/// Concrete [OpenfinPlayerEngineFactory] producing [HybridTrailerPlayerEngine]
/// instances for ambient and fullscreen trailer playback.
final class HybridTrailerPlayerEngineFactory
    implements OpenfinPlayerEngineFactory {
  /// Creates a [HybridTrailerPlayerEngineFactory] forwarding [mediaKitProfile],
  /// [emitYoutubeProgressEvents], and [youtubeRefererHeaderValue] to each
  /// created [HybridTrailerPlayerEngine].
  const HybridTrailerPlayerEngineFactory({
    this.mediaKitProfile = MediaKitEngineProfile.fullPlayback,
    this.emitYoutubeProgressEvents = true,
    this.youtubeRefererHeaderValue =
        YoutubeEmbedScriptBuilder.refererHeaderValue,
  });

  /// Buffer profile forwarded to native `libmpv` trailer delegates.
  final MediaKitEngineProfile mediaKitProfile;

  /// Whether YouTube trailer delegates emit `timeupdate` progress events over
  /// the WebView JS bridge.
  final bool emitYoutubeProgressEvents;

  /// HTTPS `Referer` header forwarded to created YouTube embed trailer
  /// delegates (`YoutubeEmbedScriptBuilder.refererHeaderValue` on mobile or
  /// `YoutubeEmbedScriptBuilder.tvRefererHeaderValue` on TV).
  final String youtubeRefererHeaderValue;

  @override
  OpenfinPlayerEngine createEngine() => HybridTrailerPlayerEngine(
    mediaKitProfile: mediaKitProfile,
    emitYoutubeProgressEvents: emitYoutubeProgressEvents,
    youtubeRefererHeaderValue: youtubeRefererHeaderValue,
  );
}
