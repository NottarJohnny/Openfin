/// Availability lifecycle reported by Seerr (`mediaInfo.status`) for a
/// catalogue item.
enum SeerrMediaAvailabilityStatus {
  /// Item has no active request or library availability record in Seerr.
  unknown,

  /// Request has been submitted and is awaiting administrator approval.
  pending,

  /// Request has been approved and is queued or downloading (`PROCESSING`).
  requested,

  /// Some seasons or episodes are available in the connected media server.
  partiallyAvailable,

  /// Media item is completely available in the connected media server.
  available,
}
