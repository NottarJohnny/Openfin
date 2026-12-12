import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/youtube_iframe_player_engine.dart';

/// Flutter video surface rendering a [YoutubeIframePlayerEngine]'s official
/// YouTube IFrame WebView.
///
/// Always wrapped in [IgnorePointer] so touches and scroll gestures pass
/// cleanly to Openfin's scrollable Media Detail view (ambient header) or
/// `LiquidGlassPlayerHudWidget` (fullscreen `/trailer`).
final class YoutubeIframeVideoSurfaceWidget extends StatelessWidget {
  /// Creates a [YoutubeIframeVideoSurfaceWidget].
  const YoutubeIframeVideoSurfaceWidget({required this.engine, super.key});

  /// Active [YoutubeIframePlayerEngine] backing this video surface.
  final YoutubeIframePlayerEngine engine;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF000000),
      child: IgnorePointer(
        child: WebViewWidget(controller: engine.webViewController),
      ),
    );
  }
}
