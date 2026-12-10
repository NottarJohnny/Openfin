/// Normalized broadcast run status of a Jellyfin TV series (`Status` field).
enum JellyfinSeriesStatus {
  /// Series is currently ongoing / returning for new episodes.
  continuing,

  /// Series has concluded its broadcast run.
  ended,

  /// Server did not report a recognized status value.
  unknown,
}
