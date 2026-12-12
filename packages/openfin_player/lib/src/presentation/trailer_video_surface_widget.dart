import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:openfin_core/openfin_core.dart';

import '../data/hybrid_trailer_player_engine.dart';
import '../data/media_kit_player_engine.dart';
import '../data/youtube_iframe_player_engine.dart';
import 'media_kit_video_surface_widget.dart';
import 'youtube_iframe_video_surface_widget.dart';

/// Adaptive trailer video surface subscribing to [HybridTrailerPlayerEngine]'s
/// active delegate and mounting either [YoutubeIframeVideoSurfaceWidget]
/// (YouTube trailers) or [MediaKitVideoSurfaceWidget] (Jellyfin Local
/// Trailers).
final class TrailerVideoSurfaceWidget extends StatefulWidget {
  /// Creates a [TrailerVideoSurfaceWidget].
  const TrailerVideoSurfaceWidget({
    required this.engine,
    required this.videoFit,
    required this.subtitlePreferences,
    super.key,
  });

  /// Composite trailer engine dynamically selecting YouTube IFrame vs libmpv.
  final HybridTrailerPlayerEngine engine;

  /// Desired video aspect fit (`cover` for ambient headers, `contain` for
  /// fullscreen trailers).
  final PlayerVideoFitMode videoFit;

  /// Subtitle styling forwarded when rendering a Jellyfin Local Trailer via
  /// `MediaKitVideoSurfaceWidget`.
  final SubtitleAppearancePreferences subtitlePreferences;

  @override
  State<TrailerVideoSurfaceWidget> createState() =>
      _TrailerVideoSurfaceWidgetState();
}

final class _TrailerVideoSurfaceWidgetState
    extends State<TrailerVideoSurfaceWidget> {
  StreamSubscription<OpenfinPlayerEngine?>? _delegateSubscription;
  OpenfinPlayerEngine? _activeDelegate;

  @override
  void initState() {
    super.initState();
    _attachEngine(widget.engine);
  }

  @override
  void didUpdateWidget(covariant TrailerVideoSurfaceWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine) {
      unawaited(_delegateSubscription?.cancel());
      _attachEngine(widget.engine);
    }
  }

  void _attachEngine(HybridTrailerPlayerEngine engine) {
    _activeDelegate = engine.activeDelegate;
    _delegateSubscription = engine.delegateChanges.listen((
      OpenfinPlayerEngine? nextDelegate,
    ) {
      if (!mounted) {
        return;
      }
      setState(() {
        _activeDelegate = nextDelegate;
      });
    });
  }

  @override
  void dispose() {
    unawaited(_delegateSubscription?.cancel());
    _delegateSubscription = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final OpenfinPlayerEngine? delegate = _activeDelegate;
    if (delegate is YoutubeIframePlayerEngine) {
      return YoutubeIframeVideoSurfaceWidget(engine: delegate);
    }
    if (delegate is MediaKitPlayerEngine) {
      return MediaKitVideoSurfaceWidget(
        engine: delegate,
        videoFit: widget.videoFit,
        subtitlePreferences: widget.subtitlePreferences,
      );
    }
    return const ColoredBox(color: Color(0xFF000000));
  }
}
