/// Pure-Dart HTML builder producing the minimal YouTube IFrame Player API
/// host document loaded by `YoutubeIframePlayerEngine`.
///
/// ### Anti-Error-153 & Chrome-Free Ambient Invariants
/// - Includes `<meta name="referrer" content="strict-origin-when-cross-origin">`
///   and an explicit HTTPS `origin` matching `WebViewController.loadHtmlString`
///   `baseUrl` (`https://com.openfin.openfin_mobile`) so Android/iOS WebViews
///   send a trusted HTTPS `Referer` header and never trigger YouTube Error 153.
/// - Disables native YouTube controls (`controls: 0`, `fs: 0`, `iv_load_policy: 3`,
///   `disablekb: 1`, `rel: 0`) so Openfin's ambient header renders chrome-free
///   video and Openfin's fullscreen `/trailer` page drives playback through
///   `LiquidGlassPlayerHudWidget`.
abstract final class YoutubeIframeHtmlBuilder {
  /// Canonical HTTPS origin/baseUrl passed to both `loadHtmlString(baseUrl:)`
  /// and `YT.Player` `playerVars.origin`.
  static const String embedOrigin = 'https://com.openfin.openfin_mobile';

  /// JavaScript channel name registered on `WebViewController`.
  static const String bridgeChannelName = 'OpenfinYoutubeBridge';

  /// Strict YouTube video ID pattern guarding HTML/JS interpolation.
  static final RegExp _videoIdPattern = RegExp(r'^[a-zA-Z0-9_-]{6,20}$');

  /// Extracts and validates the YouTube video ID from an embed URL
  /// (`https://www.youtube.com/embed/<videoId>`), returning `null` when
  /// invalid.
  static String? extractVideoIdFromEmbedUrl(String streamUrl) {
    final Uri? parsedUri = Uri.tryParse(streamUrl.trim());
    if (parsedUri == null || parsedUri.scheme.toLowerCase() != 'https') {
      return null;
    }
    final String host = parsedUri.host.toLowerCase();
    if (host != 'www.youtube.com' &&
        host != 'youtube.com' &&
        host != 'www.youtube-nocookie.com' &&
        host != 'youtube-nocookie.com') {
      return null;
    }
    final List<String> segments = parsedUri.pathSegments;
    if (segments.length < 2 || segments.first != 'embed') {
      return null;
    }
    final String candidateId = segments[1].trim();
    return _videoIdPattern.hasMatch(candidateId) ? candidateId : null;
  }

  /// Builds the self-contained HTML host page for [videoId].
  static String buildHtml({
    required String videoId,
    required bool autoPlay,
    required bool initialMuted,
    required bool loop,
    required bool coverMode,
  }) {
    if (!_videoIdPattern.hasMatch(videoId)) {
      throw ArgumentError.value(videoId, 'videoId', 'Invalid YouTube video ID');
    }

    final int autoPlayInt = autoPlay ? 1 : 0;
    final int muteInt = initialMuted ? 1 : 0;
    final int loopInt = loop ? 1 : 0;

    // WHY: Even with `controls: 0`, YouTube renders a top title/Share bar
    // (~60 px) and a bottom "Watch on YouTube" / "More videos" bar (~60-110 px)
    // inside the iframe bounds. Wrapping `#player` inside a clipped `#stage`
    // and extending `#player`'s height by +260 px (centered vertically) causes
    // YouTube's internal 16:9 fitter to place 100% of the uncropped video dead-
    // center inside `#stage` while pushing all top/bottom YouTube chrome
    // outside the clipped viewport.
    final String stageCss = coverMode
        ? '''
      position: relative;
      width: 100vw;
      height: 100vh;
      overflow: hidden;
'''
        : '''
      position: relative;
      width: min(100vw, 177.78vh);
      height: min(100vh, 56.25vw);
      overflow: hidden;
''';

    final String iframeCss = coverMode
        ? '''
      position: absolute;
      top: 50%;
      left: 50%;
      width: max(100vw, 177.78vh);
      height: calc(max(100vh, 56.25vw) + 320px);
      transform: translate(-50%, -50%);
      border: 0;
      pointer-events: none;
'''
        : '''
      position: absolute;
      top: -160px;
      left: 0;
      width: 100%;
      height: calc(100% + 320px);
      border: 0;
      pointer-events: none;
''';

    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <meta name="referrer" content="strict-origin-when-cross-origin">
  <style>
    html, body {
      margin: 0;
      padding: 0;
      width: 100%;
      height: 100%;
      overflow: hidden;
      background-color: #000000;
      display: flex;
      align-items: center;
      justify-content: center;
    }
    #stage {
$stageCss
    }
    #player {
$iframeCss
    }
  </style>
</head>
<body>
  <div id="stage">
    <div id="player"></div>
  </div>
  <script>
    var openfinPlayer = null;
    var openfinProgressTimer = null;
    var openfinLoop = ${loop ? 'true' : 'false'};
    var openfinAutoPlay = ${autoPlay ? 'true' : 'false'};
    var openfinInitialMuted = ${initialMuted ? 'true' : 'false'};

    function openfinPost(payload) {
      try {
        if (window.$bridgeChannelName && window.$bridgeChannelName.postMessage) {
          window.$bridgeChannelName.postMessage(JSON.stringify(payload));
        }
      } catch (_) {}
    }

    function openfinStartProgressPolling() {
      if (openfinProgressTimer !== null) return;
      openfinProgressTimer = setInterval(function() {
        if (!openfinPlayer || typeof openfinPlayer.getCurrentTime !== 'function') return;
        try {
          openfinPost({
            type: 'progress',
            position: openfinPlayer.getCurrentTime() || 0,
            duration: openfinPlayer.getDuration() || 0,
            bufferedFraction: openfinPlayer.getVideoLoadedFraction() || 0
          });
        } catch (_) {}
      }, 450);
    }

    function openfinStopProgressPolling() {
      if (openfinProgressTimer !== null) {
        clearInterval(openfinProgressTimer);
        openfinProgressTimer = null;
      }
    }

    function onYouTubeIframeAPIReady() {
      openfinPlayer = new YT.Player('player', {
        videoId: '$videoId',
        host: 'https://www.youtube.com',
        playerVars: {
          autoplay: $autoPlayInt,
          mute: $muteInt,
          controls: 0,
          disablekb: 1,
          fs: 0,
          iv_load_policy: 3,
          modestbranding: 1,
          playsinline: 1,
          rel: 0,
          loop: $loopInt,
          ${loop ? "playlist: '$videoId'," : ''}
          origin: '$embedOrigin'
        },
        events: {
          onReady: function(event) {
            try {
              if (openfinInitialMuted) {
                event.target.mute();
                event.target.setVolume(0);
              } else {
                event.target.unMute();
                event.target.setVolume(100);
              }
              openfinPost({
                type: 'ready',
                duration: event.target.getDuration() || 0
              });
              if (openfinAutoPlay) {
                event.target.playVideo();
              }
            } catch (_) {}
          },
          onStateChange: function(event) {
            var state = event.data;
            if (state === 1) {
              openfinStartProgressPolling();
            } else {
              openfinStopProgressPolling();
            }
            if (openfinLoop && state === 0) {
              try {
                event.target.seekTo(0, true);
                event.target.playVideo();
                return;
              } catch (_) {}
            }
            var currentTime = 0;
            var duration = 0;
            try {
              currentTime = event.target.getCurrentTime() || 0;
              duration = event.target.getDuration() || 0;
            } catch (_) {}
            openfinPost({
              type: 'state',
              state: state,
              position: currentTime,
              duration: duration
            });
          },
          onError: function(event) {
            openfinStopProgressPolling();
            openfinPost({
              type: 'error',
              code: event.data
            });
          }
        }
      });
    }

    window.openfinPlay = function() {
      try { if (openfinPlayer) openfinPlayer.playVideo(); } catch (_) {}
    };
    window.openfinPause = function() {
      try { if (openfinPlayer) openfinPlayer.pauseVideo(); } catch (_) {}
    };
    window.openfinSeek = function(seconds) {
      try { if (openfinPlayer) openfinPlayer.seekTo(seconds, true); } catch (_) {}
    };
    window.openfinSetVolume = function(vol) {
      try {
        if (!openfinPlayer) return;
        if (vol <= 0) {
          openfinPlayer.mute();
          openfinPlayer.setVolume(0);
        } else {
          openfinPlayer.unMute();
          openfinPlayer.setVolume(Math.min(100, Math.max(0, Math.round(vol))));
        }
      } catch (_) {}
    };
    window.openfinSetRate = function(rate) {
      try { if (openfinPlayer) openfinPlayer.setPlaybackRate(rate); } catch (_) {}
    };
    window.openfinStop = function() {
      openfinStopProgressPolling();
      try { if (openfinPlayer) openfinPlayer.stopVideo(); } catch (_) {}
    };

    var tag = document.createElement('script');
    tag.src = 'https://www.youtube.com/iframe_api';
    tag.onerror = function() {
      openfinPost({ type: 'error', code: -1 });
    };
    document.head.appendChild(tag);
  </script>
</body>
</html>
''';
  }
}
