/// Pure-Dart URL and same-origin DOM-injection script builder for
/// `YoutubeIframePlayerEngine`.
///
/// ### Why Direct Top-Level Embed + DOM Isolation Instead of Cross-Origin IFrame
/// Loading `https://www.youtube.com/embed/<videoId>` directly as the top-level
/// WebView document (with an HTTPS `Referer` header preventing Error 153) keeps
/// YouTube's official BotGuard, PO-Token, and adaptive HD MediaSource stream
/// intact while granting `WebViewController.runJavaScript` same-origin access
/// to the YouTube DOM.
///
/// The injected stylesheet marks `<video>` and its direct ancestor chain with
/// `data-openfin-keep="1"`, hides every other DOM element
/// (`display: none !important; opacity: 0 !important; visibility: hidden !important`),
/// and pins `<video>` full-viewport (`object-fit: cover` for ambient headers,
/// `object-fit: contain` for fullscreen), eliminating 100% of YouTube's mobile
/// and desktop controls, title bars, pause icons, spinners, and watermarks.
abstract final class YoutubeEmbedScriptBuilder {
  /// Canonical HTTPS Referer header preventing YouTube Error 153 on Android and
  /// iOS mobile WebViews.
  static const String refererHeaderValue =
      'https://com.openfin.openfin_mobile/';

  /// Canonical HTTPS Referer header preventing YouTube Error 153 on Android TV,
  /// Google TV, and Fire TV WebViews (`apps/openfin_tv`).
  static const String tvRefererHeaderValue = 'https://com.openfin.openfin_tv/';

  /// JavaScript channel name registered on `WebViewController`.
  static const String bridgeChannelName = 'OpenfinYoutubeBridge';

  /// Strict YouTube video ID pattern guarding URL and JS construction.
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

  /// Builds the direct `https://www.youtube.com/embed/<videoId>` URI loaded by
  /// `WebViewController.loadRequest`.
  static Uri buildEmbedUri({
    required String videoId,
    required bool autoPlay,
    required bool initialMuted,
    required bool loop,
  }) {
    if (!_videoIdPattern.hasMatch(videoId)) {
      throw ArgumentError.value(videoId, 'videoId', 'Invalid YouTube video ID');
    }

    final Map<String, String> queryParameters = <String, String>{
      'autoplay': autoPlay ? '1' : '0',
      'mute': initialMuted ? '1' : '0',
      'controls': '0',
      'playsinline': '1',
      'rel': '0',
      'iv_load_policy': '3',
      'fs': '0',
      'disablekb': '1',
      'modestbranding': '1',
      'enablejsapi': '1',
      'loop': loop ? '1' : '0',
      if (loop) 'playlist': videoId,
    };

    return Uri.https('www.youtube.com', '/embed/$videoId', queryParameters);
  }

  /// Builds an idempotent JavaScript snippet injected into the loaded
  /// `www.youtube.com/embed/<videoId>` document to:
  /// 1. Detect YouTube embed restriction errors (`.ytp-error`) and report them
  ///    over [bridgeChannelName].
  /// 2. Isolate the raw HTML5 `<video>` element (`data-openfin-keep="1"`) and
  ///    hide 100% of YouTube's UI DOM nodes via `!important` CSS.
  /// 3. Bridge HTML5 `<video>` playback events (`playing`, `pause`, `waiting`,
  ///    `ended`, `error`, and optionally `timeupdate` when
  ///    [emitProgressEvents] is `true`) and playback commands (`openfinPlay`,
  ///    `openfinPause`, `openfinSeek`, `openfinSetVolume`, `openfinSetRate`,
  ///    `openfinStop`) back to Dart.
  ///
  /// Setting [emitProgressEvents] to `false` (ambient detail trailers) omits
  /// the 4 Hz `timeupdate` JS-to-Dart IPC posts while preserving playback
  /// state, first-frame reveal, error, and ended notifications.
  static String buildInjectionScript({
    required bool coverMode,
    required bool loop,
    required bool autoPlay,
    required bool initialMuted,
    bool emitProgressEvents = true,
  }) {
    final String objectFit = coverMode ? 'cover' : 'contain';
    final String timeupdateListenerSnippet = emitProgressEvents
        ? '''
    v.addEventListener('timeupdate', function() {
      openfinPost({
        type: 'progress',
        position: v.currentTime || 0,
        duration: isFinite(v.duration) ? v.duration : 0,
        bufferedFraction: openfinBufferedFraction(v)
      });
    });'''
        : '';

    return '''
(function() {
  if (window.__openfinDomIsolated) {
    if (typeof window.__openfinSyncVideo === 'function') {
      window.__openfinSyncVideo();
    }
    return;
  }
  window.__openfinDomIsolated = true;

  var openfinLoop = ${loop ? 'true' : 'false'};
  var openfinAutoPlay = ${autoPlay ? 'true' : 'false'};
  var openfinInitialMuted = ${initialMuted ? 'true' : 'false'};
  var openfinBoundVideo = null;
  var openfinReportedError = false;
  var openfinAppliedInitialAudio = false;
  var openfinCssInstalled = false;
  var observer = null;

  function openfinDisconnectObserver() {
    if (observer) {
      try {
        observer.disconnect();
      } catch (_) {}
      observer = null;
    }
  }

  function openfinPost(payload) {
    try {
      if (window.$bridgeChannelName && window.$bridgeChannelName.postMessage) {
        window.$bridgeChannelName.postMessage(JSON.stringify(payload));
      }
    } catch (_) {}
  }

  function openfinMoviePlayer() {
    return document.getElementById('movie_player');
  }

  function openfinCheckYouTubeError() {
    if (openfinReportedError) return true;
    var errEl = document.querySelector('.ytp-error, .ytp-error-content-wrap-reason');
    if (errEl) {
      var style = window.getComputedStyle(errEl);
      var text = (errEl.textContent || '').trim();
      if (style && style.display !== 'none' && text.length > 0) {
        openfinReportedError = true;
        openfinDisconnectObserver();
        openfinPost({ type: 'error', code: 150 });
        return true;
      }
    }
    return false;
  }

  function openfinInstallCss() {
    if (openfinCssInstalled && document.getElementById('openfin-clean-video')) {
      return;
    }
    var style = document.getElementById('openfin-clean-video');
    if (!style) {
      style = document.createElement('style');
      style.id = 'openfin-clean-video';
      (document.head || document.documentElement).appendChild(style);
    }
    style.textContent =
      'html, body {' +
      '  margin: 0 !important; padding: 0 !important;' +
      '  width: 100vw !important; height: 100vh !important;' +
      '  overflow: hidden !important; background: #000 !important;' +
      '}' +
      'body *:not([data-openfin-keep="1"]) {' +
      '  display: none !important; opacity: 0 !important;' +
      '  visibility: hidden !important; pointer-events: none !important;' +
      '}' +
      '[data-openfin-keep="1"] {' +
      '  position: fixed !important; inset: 0 !important;' +
      '  left: 0 !important; top: 0 !important;' +
      '  width: 100vw !important; height: 100vh !important;' +
      '  max-width: none !important; max-height: none !important;' +
      '  margin: 0 !important; padding: 0 !important;' +
      '  transform: none !important; background: #000 !important;' +
      '  pointer-events: none !important;' +
      '}' +
      'video[data-openfin-keep="1"] {' +
      '  object-fit: $objectFit !important;' +
      '  z-index: 2147483647 !important;' +
      '}';
    openfinCssInstalled = true;
  }

  function openfinMarkAncestors(videoEl) {
    var node = videoEl;
    while (node && node !== document.body && node !== document.documentElement) {
      node.setAttribute('data-openfin-keep', '1');
      node = node.parentElement;
    }
  }

  function openfinBufferedFraction(v) {
    try {
      if (!v || !v.duration || !isFinite(v.duration) || v.duration <= 0) return 0;
      if (v.buffered && v.buffered.length > 0) {
        return Math.min(1, Math.max(0, v.buffered.end(v.buffered.length - 1) / v.duration));
      }
    } catch (_) {}
    return 0;
  }

  function openfinBindVideo(v) {
    if (!v || v === openfinBoundVideo) return;
    openfinBoundVideo = v;
    openfinDisconnectObserver();
    v.controls = false;
    v.playsInline = true;
    v.loop = openfinLoop;

    if (!openfinAppliedInitialAudio) {
      openfinAppliedInitialAudio = true;
      var mp = openfinMoviePlayer();
      try {
        if (openfinInitialMuted) {
          v.muted = true;
          v.volume = 0;
          if (mp && typeof mp.mute === 'function') mp.mute();
        } else {
          v.muted = false;
          v.volume = 1;
          if (mp && typeof mp.unMute === 'function') mp.unMute();
          if (mp && typeof mp.setVolume === 'function') mp.setVolume(100);
        }
      } catch (_) {}
    }

    v.addEventListener('loadedmetadata', function() {
      openfinPost({ type: 'ready', duration: isFinite(v.duration) ? v.duration : 0 });
    });
    v.addEventListener('playing', function() {
      openfinMarkAncestors(v);
      openfinInstallCss();
      openfinPost({
        type: 'state',
        state: 1,
        position: v.currentTime || 0,
        duration: isFinite(v.duration) ? v.duration : 0
      });
    });
    v.addEventListener('pause', function() {
      if (v.ended) return;
      openfinPost({
        type: 'state',
        state: 2,
        position: v.currentTime || 0,
        duration: isFinite(v.duration) ? v.duration : 0
      });
    });
    v.addEventListener('waiting', function() {
      openfinPost({
        type: 'state',
        state: 3,
        position: v.currentTime || 0,
        duration: isFinite(v.duration) ? v.duration : 0
      });
    });
    v.addEventListener('ended', function() {
      if (openfinLoop) {
        try {
          v.currentTime = 0;
          v.play();
          return;
        } catch (_) {}
      }
      openfinPost({
        type: 'state',
        state: 0,
        position: isFinite(v.duration) ? v.duration : (v.currentTime || 0),
        duration: isFinite(v.duration) ? v.duration : 0
      });
    });
    v.addEventListener('error', function() {
      openfinDisconnectObserver();
      openfinPost({ type: 'error', code: 5 });
    });
$timeupdateListenerSnippet

    if (openfinAutoPlay && v.paused) {
      try {
        var mpPlay = openfinMoviePlayer();
        if (mpPlay && typeof mpPlay.playVideo === 'function') {
          mpPlay.playVideo();
        } else {
          v.play();
        }
      } catch (_) {}
    } else if (!v.paused && v.readyState >= 2) {
      openfinPost({
        type: 'state',
        state: 1,
        position: v.currentTime || 0,
        duration: isFinite(v.duration) ? v.duration : 0
      });
    }
  }

  window.__openfinSyncVideo = function() {
    if (openfinCheckYouTubeError()) return;
    var v = document.querySelector('video');
    if (v) {
      openfinMarkAncestors(v);
      openfinInstallCss();
      openfinBindVideo(v);
    }
  };

  window.openfinPlay = function() {
    try {
      var mp = openfinMoviePlayer();
      if (mp && typeof mp.playVideo === 'function') {
        mp.playVideo();
      } else if (openfinBoundVideo) {
        openfinBoundVideo.play();
      }
    } catch (_) {}
  };

  window.openfinPause = function() {
    try {
      var mp = openfinMoviePlayer();
      if (mp && typeof mp.pauseVideo === 'function') {
        mp.pauseVideo();
      } else if (openfinBoundVideo) {
        openfinBoundVideo.pause();
      }
    } catch (_) {}
  };

  window.openfinSeek = function(seconds) {
    try {
      var mp = openfinMoviePlayer();
      if (mp && typeof mp.seekTo === 'function') {
        mp.seekTo(seconds, true);
      } else if (openfinBoundVideo) {
        openfinBoundVideo.currentTime = seconds;
      }
    } catch (_) {}
  };

  window.openfinSetVolume = function(vol) {
    try {
      var clamped = Math.min(100, Math.max(0, vol));
      var mp = openfinMoviePlayer();
      if (clamped <= 0) {
        if (mp && typeof mp.mute === 'function') mp.mute();
        if (openfinBoundVideo) {
          openfinBoundVideo.muted = true;
          openfinBoundVideo.volume = 0;
        }
      } else {
        if (mp && typeof mp.unMute === 'function') mp.unMute();
        if (mp && typeof mp.setVolume === 'function') mp.setVolume(Math.round(clamped));
        if (openfinBoundVideo) {
          openfinBoundVideo.muted = false;
          openfinBoundVideo.volume = clamped / 100.0;
        }
      }
    } catch (_) {}
  };

  window.openfinSetRate = function(rate) {
    try {
      var mp = openfinMoviePlayer();
      if (mp && typeof mp.setPlaybackRate === 'function') mp.setPlaybackRate(rate);
      if (openfinBoundVideo) openfinBoundVideo.playbackRate = rate;
    } catch (_) {}
  };

  window.openfinStop = function() {
    openfinDisconnectObserver();
    try {
      var mp = openfinMoviePlayer();
      if (mp && typeof mp.stopVideo === 'function') mp.stopVideo();
      if (openfinBoundVideo) openfinBoundVideo.pause();
    } catch (_) {}
  };

  window.__openfinSyncVideo();
  if (!openfinBoundVideo && !openfinReportedError) {
    observer = new MutationObserver(function() {
      window.__openfinSyncVideo();
    });
    observer.observe(document.documentElement, { childList: true, subtree: true });
  }

  var pollCount = 0;
  var bootPoll = setInterval(function() {
    pollCount += 1;
    window.__openfinSyncVideo();
    if (openfinBoundVideo || openfinReportedError || pollCount > 40) {
      clearInterval(bootPoll);
      openfinDisconnectObserver();
    }
  }, 150);
})();
''';
  }
}
