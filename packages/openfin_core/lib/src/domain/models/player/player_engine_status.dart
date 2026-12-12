/// Lifecycle state reported by an [OpenfinPlayerEngine] implementation.
enum PlayerEngineStatus {
  /// No media has been opened yet or playback was stopped cleanly.
  idle,

  /// Engine is opening and initializing the target media stream.
  loading,

  /// Stream is actively buffering additional data before resuming output.
  buffering,

  /// Video and audio are actively playing.
  playing,

  /// Playback is paused at the current position.
  paused,

  /// Stream reached the end of media playback naturally.
  completed,

  /// Engine encountered a fatal stream or decoder error.
  error,
}
