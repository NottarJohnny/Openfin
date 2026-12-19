/// Typed buffer and demuxer profile controlling `media_kit` (`libmpv`) memory
/// footprint and readahead behavior per playback context.
///
/// Separates full-length movie/episode streaming from short muted ambient
/// trailer previews so detail-screen previews never allocate full playback RAM
/// budgets.
enum MediaKitEngineProfile {
  /// Fullscreen movie and TV episode playback profile (`24 MiB` forward buffer,
  /// `6 MiB` back-buffer, `30 s` demuxer readahead) calibrated for resilient
  /// WireGuard and mobile-network streaming without excessive RAM overhead.
  fullPlayback(
    forwardBufferBytes: 24 * 1024 * 1024,
    backBufferBytes: 6 * 1024 * 1024,
    readaheadSeconds: 30,
  ),

  /// Lightweight ambient detail-header trailer profile (`6 MiB` forward buffer,
  /// `1 MiB` back-buffer, `10 s` demuxer readahead) minimizing memory pressure
  /// and network pre-fetching on browse detail screens.
  ambientTrailer(
    forwardBufferBytes: 6 * 1024 * 1024,
    backBufferBytes: 1 * 1024 * 1024,
    readaheadSeconds: 10,
  );

  /// Creates a [MediaKitEngineProfile] with explicit demuxer buffer limits.
  const MediaKitEngineProfile({
    required this.forwardBufferBytes,
    required this.backBufferBytes,
    required this.readaheadSeconds,
  });

  /// Maximum forward demuxer buffer in bytes (`demuxer-max-bytes` and
  /// `PlayerConfiguration.bufferSize`).
  final int forwardBufferBytes;

  /// Maximum backward seek buffer in bytes (`demuxer-max-back-bytes`).
  final int backBufferBytes;

  /// Maximum demuxer readahead duration in seconds (`demuxer-readahead-secs`).
  final int readaheadSeconds;
}
