import 'package:meta/meta.dart';

import '../credentials/seerr_session_credentials.dart';
import 'seerr_server_status.dart';
import 'seerr_user_profile.dart';

/// Immutable payload returned when Seerr user authentication succeeds.
///
/// Contains passwordless [credentials] ready to persist in
/// `ServerCredentialsVaultService`, paired with fresh [serverStatus] and
/// [userProfile] metadata.
@immutable
final class SeerrAuthenticationResult {
  /// Creates an immutable [SeerrAuthenticationResult].
  const SeerrAuthenticationResult({
    required this.credentials,
    required this.serverStatus,
    required this.userProfile,
  });

  /// Passwordless Seerr session credentials containing the extracted
  /// `connect.sid` cookie.
  final SeerrSessionCredentials credentials;

  /// Server status metadata captured during pre-flight probing.
  final SeerrServerStatus serverStatus;

  /// Authenticated Seerr user profile returned by the auth endpoint.
  final SeerrUserProfile userProfile;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrAuthenticationResult &&
        other.credentials == credentials &&
        other.serverStatus == serverStatus &&
        other.userProfile == userProfile;
  }

  @override
  int get hashCode => Object.hash(credentials, serverStatus, userProfile);

  @override
  String toString() {
    return 'SeerrAuthenticationResult('
        'credentials: $credentials, '
        'serverStatus: $serverStatus, '
        'userProfile: $userProfile'
        ')';
  }
}
