import 'package:meta/meta.dart';

import 'seerr_server_status.dart';
import 'seerr_user_profile.dart';

/// Immutable payload returned when a persisted Seerr session is validated
/// against `GET /api/v1/auth/me` and `GET /api/v1/status`.
@immutable
final class SeerrSessionValidationResult {
  /// Creates an immutable [SeerrSessionValidationResult].
  const SeerrSessionValidationResult({
    required this.serverStatus,
    required this.userProfile,
  });

  /// Fresh Seerr server version and update metadata.
  final SeerrServerStatus serverStatus;

  /// Verified Seerr user profile associated with the active session cookie.
  final SeerrUserProfile userProfile;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrSessionValidationResult &&
        other.serverStatus == serverStatus &&
        other.userProfile == userProfile;
  }

  @override
  int get hashCode => Object.hash(serverStatus, userProfile);

  @override
  String toString() {
    return 'SeerrSessionValidationResult('
        'serverStatus: $serverStatus, '
        'userProfile: $userProfile'
        ')';
  }
}
