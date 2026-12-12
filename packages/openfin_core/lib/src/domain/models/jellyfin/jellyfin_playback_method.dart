/// Stream delivery method negotiated with the Jellyfin server for a playback
/// session.
enum JellyfinPlaybackMethod {
  /// Original container and codecs are streamed unmodified directly from the
  /// Jellyfin server.
  directPlay('DirectPlay'),

  /// Original video/audio streams are remuxed into a compatible container
  /// without re-encoding.
  directStream('DirectStream'),

  /// Server transcodes video, audio, or burned-in subtitles into an adaptive
  /// HLS stream.
  transcode('Transcode');

  /// Creates a [JellyfinPlaybackMethod] paired with its Jellyfin API wire
  /// value ([apiValue]).
  const JellyfinPlaybackMethod(this.apiValue);

  /// Exact wire string sent in Jellyfin `Sessions/Playing` payloads.
  final String apiValue;
}
