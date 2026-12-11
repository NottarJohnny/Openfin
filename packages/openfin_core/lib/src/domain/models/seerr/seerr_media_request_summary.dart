import 'package:meta/meta.dart';

/// Immutable summary of a pending or active Seerr media request attached to a
/// movie or TV series (`mediaInfo.requests[]`).
@immutable
final class SeerrMediaRequestSummary {
  /// Creates an immutable [SeerrMediaRequestSummary].
  SeerrMediaRequestSummary({
    required this.requestId,
    required this.status,
    this.is4k = false,
    this.requestedByUserId,
    Iterable<int> seasonNumbers = const <int>[],
  }) : seasonNumbers = List<int>.unmodifiable(seasonNumbers);

  /// Seerr request status code indicating a pending request awaiting approval.
  static const int statusPending = 1;

  /// Seerr request status code indicating an approved request.
  static const int statusApproved = 2;

  /// Seerr request status code indicating a declined request.
  static const int statusDeclined = 3;

  /// Unique numeric Seerr request identifier (`DELETE /api/v1/request/{id}`).
  final int requestId;

  /// Numeric Seerr request status (`1` = pending, `2` = approved,
  /// `3` = declined).
  final int status;

  /// Whether this request targets a 4K profile/server.
  final bool is4k;

  /// Optional stringified Seerr user identifier of the requester.
  final String? requestedByUserId;

  /// Unmodifiable list of requested TV season numbers (empty for movies).
  final List<int> seasonNumbers;

  /// Returns `true` when this request is currently pending approval.
  bool get isPending => status == statusPending;

  /// Returns `true` when this request can be cancelled by a user with
  /// [currentUserId] and [canManageRequests] capability.
  bool isCancellableBy({
    required String? currentUserId,
    required bool canManageRequests,
  }) {
    if (!isPending) {
      return false;
    }
    if (canManageRequests) {
      return true;
    }
    return currentUserId != null &&
        requestedByUserId != null &&
        currentUserId == requestedByUserId;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! SeerrMediaRequestSummary ||
        other.requestId != requestId ||
        other.status != status ||
        other.is4k != is4k ||
        other.requestedByUserId != requestedByUserId ||
        other.seasonNumbers.length != seasonNumbers.length) {
      return false;
    }
    for (
      int seasonIndex = 0;
      seasonIndex < seasonNumbers.length;
      seasonIndex += 1
    ) {
      if (other.seasonNumbers[seasonIndex] != seasonNumbers[seasonIndex]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    requestId,
    status,
    is4k,
    requestedByUserId,
    Object.hashAll(seasonNumbers),
  );

  @override
  String toString() {
    return 'SeerrMediaRequestSummary('
        'requestId: $requestId, '
        'status: $status, '
        'is4k: $is4k, '
        'requestedByUserId: $requestedByUserId, '
        'seasonNumbers: $seasonNumbers'
        ')';
  }
}
